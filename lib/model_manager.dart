import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

class ModelSpec {
  const ModelSpec({
    required this.id,
    required this.repository,
    required this.fileName,
    required this.sizeLabel,
    this.sha256,
  });

  final String id;
  final String repository;
  final String fileName;
  final String sizeLabel;
  final String? sha256;

  Uri get downloadUri => Uri.https(
    'huggingface.co',
    '/$repository/resolve/main/$fileName',
    {'download': 'true'},
  );

  Uri get metadataUri => Uri.https(
    'huggingface.co',
    '/api/models/$repository/tree/main',
    {'recursive': 'false', 'expand': 'true'},
  );
}

class ModelCatalog {
  static const standard = ModelSpec(
    id: 'qwen2.5-coder-1.5b-q4',
    repository: 'Qwen/Qwen2.5-Coder-1.5B-Instruct-GGUF',
    fileName: 'qwen2.5-coder-1.5b-instruct-q4_k_m.gguf',
    sizeLabel: 'about 1.1 GB',
    sha256: 'cc324af070c2ecbfd324a30884d2f951a7ff756aba85cb811a6ec436933bb046',
  );
  static const lowMemory = ModelSpec(
    id: 'qwen3-0.6b-q4',
    repository: 'second-state/Qwen3-0.6B-GGUF',
    fileName: 'Qwen3-0.6B-Q4_K_M.gguf',
    sizeLabel: 'about 450 MB',
    sha256: 'c1652ac60e30b953cddd45ca3d5744f28d6839de72908f33a97fc75314389d99',
  );
}

/// Resumable model download with SHA-256 taken from the repository's LFS record.
class ModelManager {
  ModelManager({HttpClient? client}) : _client = client ?? HttpClient();
  final HttpClient _client;

  Future<File> modelFile(ModelSpec spec) async {
    final root = await getApplicationSupportDirectory();
    final directory = Directory('${root.path}${Platform.pathSeparator}models');
    await directory.create(recursive: true);
    return File('${directory.path}${Platform.pathSeparator}${spec.fileName}');
  }

  /// Checks disk for a verified downloaded model without hitting the network,
  /// so an already-cached GGUF loads offline automatically on startup.
  Future<(ModelSpec, File)?> findCachedModel() async {
    for (final spec in const [ModelCatalog.standard, ModelCatalog.lowMemory]) {
      final file = await modelFile(spec);
      if (!await file.exists()) continue;
      final digestFile = File('${file.path}.sha256');
      final expected = (await digestFile.exists()
              ? (await digestFile.readAsString()).trim()
              : (spec.sha256 ?? ''))
          .toLowerCase();
      if (expected.isEmpty) {
        return (spec, file);
      }
      final actual = await _sha256(file);
      if (actual == expected) {
        return (spec, file);
      }
    }
    return null;
  }

  Future<File> download(
    ModelSpec spec, {
    required void Function(double progress) onProgress,
  }) async {
    final file = await modelFile(spec);
    final digestFile = File('${file.path}.sha256');
    if (await file.exists()) {
      final cachedDigest = await digestFile.exists()
          ? (await digestFile.readAsString()).trim()
          : '';
      final expected = cachedDigest.isEmpty
          ? await _remoteSha256(spec)
          : cachedDigest;
      if (await _sha256(file) == expected) {
        if (cachedDigest.isEmpty) await digestFile.writeAsString(expected);
        onProgress(1);
        return file;
      }
      await file.delete();
    }

    final partial = File('${file.path}.part');
    final expectedHash = await _remoteSha256(spec);
    var offset = await partial.exists() ? await partial.length() : 0;
    var request = await _client.getUrl(spec.downloadUri);
    request.headers.set(HttpHeaders.userAgentHeader, 'EasyPython/1.0');
    request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
    if (offset > 0) {
      request.headers.set(HttpHeaders.rangeHeader, 'bytes=$offset-');
    }
    var response = await request.close();
    if (response.statusCode == HttpStatus.requestedRangeNotSatisfiable) {
      if (await partial.exists()) await partial.delete();
      offset = 0;
      request = await _client.getUrl(spec.downloadUri);
      request.headers.set(HttpHeaders.userAgentHeader, 'EasyPython/1.0');
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      response = await request.close();
    }
    if (response.statusCode != HttpStatus.ok &&
        response.statusCode != HttpStatus.partialContent) {
      throw HttpException(
        'Model download returned HTTP ${response.statusCode}.',
      );
    }
    final append =
        offset > 0 && response.statusCode == HttpStatus.partialContent;
    final sink = partial.openWrite(
      mode: append ? FileMode.append : FileMode.write,
    );
    final fullLength = append && response.contentLength >= 0
        ? offset + response.contentLength
        : response.contentLength;
    var received = append ? offset : 0;
    try {
      await for (final chunk in response) {
        sink.add(chunk);
        received += chunk.length;
        if (fullLength > 0) {
          onProgress((received / fullLength).clamp(0, 1).toDouble());
        }
      }
    } finally {
      await sink.flush();
      await sink.close();
    }

    final actualHash = await _sha256(partial);
    if (actualHash != expectedHash) {
      await partial.delete();
      throw const FormatException(
        'Downloaded model failed SHA-256 verification.',
      );
    }
    if (await file.exists()) await file.delete();
    final verified = await partial.rename(file.path);
    await digestFile.writeAsString(expectedHash);
    return verified;
  }

  Future<String> _remoteSha256(ModelSpec spec) async {
    try {
      final request = await _client.getUrl(spec.metadataUri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close();
      if (response.statusCode == HttpStatus.ok) {
        final decoded =
            jsonDecode(await response.transform(utf8.decoder).join());
        if (decoded is List) {
          for (final row in decoded) {
            if (row is Map &&
                (row['path'] == spec.fileName ||
                    row['name'] == spec.fileName)) {
              final lfs = row['lfs'];
              if (lfs is Map) {
                final hash = (lfs['oid'] ?? lfs['sha256']) as String?;
                if (hash != null && hash.isNotEmpty) {
                  return hash.toLowerCase();
                }
              }
            }
          }
        }
      }
    } catch (_) {
      // Fallback to pinned spec.sha256 if remote request fails
    }
    if (spec.sha256 != null && spec.sha256!.isNotEmpty) {
      return spec.sha256!.toLowerCase();
    }
    throw const FormatException(
      'The model repository did not provide a SHA-256 digest.',
    );
  }

  Future<String> _sha256(File file) async =>
      (await sha256.bind(file.openRead()).first).toString().toLowerCase();

  void close() => _client.close(force: true);
}
