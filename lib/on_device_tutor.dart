import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:llama_flutter_android/llama_flutter_android.dart';

import 'content_pack.dart';
import 'lesson_content.dart';
import 'model_manager.dart';
import 'prompt_templates.dart';
import 'python_teaching_mode.dart';

typedef DeviceMemoryInfo = ({int freeRamBytes, int totalRamBytes});

abstract interface class TutorModel {
  Future<bool> isLoaded();
  Future<DeviceMemoryInfo?> detectMemory();
  Future<void> load(String modelPath);
  Stream<String> generate({
    required String systemPrompt,
    required String userPrompt,
    required int maxTokens,
    required double temperature,
  });
  Future<void> stop();
  Future<void> unload();
}

/// Manages the single native llama.cpp controller safely so Pigeon FlutterApi
/// callbacks are never overwritten by temporary probe controllers or torn down
/// while another tutor view still uses the loaded model.
class LlamaCppTutorModel implements TutorModel {
  LlamaCppTutorModel({LlamaController? controller})
    : _injectedController = controller;

  static LlamaController? _sharedController;
  static String? _loadedPath;

  final LlamaController? _injectedController;

  LlamaController get _controller =>
      _injectedController ?? (_sharedController ??= LlamaController());

  @override
  Future<bool> isLoaded() async {
    try {
      return await _controller.isModelLoaded();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<DeviceMemoryInfo?> detectMemory() async {
    try {
      final info = await _controller.detectGpu();
      return (
        freeRamBytes: info.freeRamBytes,
        totalRamBytes: info.deviceLocalMemoryBytes,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> load(String modelPath) async {
    if (await _controller.isModelLoaded()) {
      if (_loadedPath == modelPath) return;
      await _controller.dispose();
      if (_injectedController == null) {
        _sharedController = LlamaController();
      }
      _loadedPath = null;
    }

    try {
      await _controller.loadModel(
        modelPath: modelPath,
        threads: 4,
        contextSize: 2048,
        gpuLayers: 0,
      );
    } catch (_) {
      // Retry with conservative context/threads for tighter mobile memory budgets.
      await _controller.loadModel(
        modelPath: modelPath,
        threads: 2,
        contextSize: 1024,
        gpuLayers: 0,
      );
    }
    _loadedPath = modelPath;
  }

  @override
  Stream<String> generate({
    required String systemPrompt,
    required String userPrompt,
    required int maxTokens,
    required double temperature,
  }) => _controller.generateChat(
    messages: [
      ChatMessage(role: 'system', content: systemPrompt),
      ChatMessage(role: 'user', content: userPrompt),
    ],
    template: 'chatml',
    maxTokens: maxTokens,
    temperature: temperature,
    topP: .85,
    topK: 30,
    repeatPenalty: 1.12,
  );

  @override
  Future<void> stop() async {
    try {
      await _controller.stop();
    } catch (_) {}
  }

  @override
  Future<void> unload() async {
    _loadedPath = null;
    try {
      await _controller.dispose();
    } catch (_) {}
    if (_injectedController == null) {
      _sharedController = LlamaController();
    }
  }
}

/// 100% Local AI Python Tutor backed by the on-device GGUF LLM (llama_flutter_android)
/// when available and our built-in local Python knowledge & debugging engine.
/// Zero external API keys or third-party AI APIs required — works identically online and offline.
class OnDeviceTutor {
  OnDeviceTutor({
    TutorModel? model,
    ModelManager? manager,
    PythonTeachingMode? teachingMode,
  }) : _model = model ?? LlamaCppTutorModel(),
       _manager = manager ?? ModelManager(),
       _teachingMode = teachingMode ?? const PythonTeachingMode();

  final TutorModel _model;
  final ModelManager _manager;
  final PythonTeachingMode _teachingMode;
  bool _ready = false;
  ModelSpec? selectedModel;

  String lastAnswerSource = 'Local Python Engine';
  String? lastModelError;

  bool get isReady => _ready;

  String get activeModeLabel {
    if (_ready) return 'On-Device AI Model';
    return 'Local Python Engine';
  }

  /// Automatically activates an already-loaded native LLM or loads a verified
  /// local GGUF file from disk without touching the network.
  Future<bool> tryAutoLoadLocalModel() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      if (await _model.isLoaded()) {
        _ready = true;
        return true;
      }
      final cached = await _manager.findCachedModel();
      if (cached == null) return false;
      selectedModel = cached.$1;
      await _model.load(cached.$2.path);
      _ready = true;
      lastModelError = null;
      return true;
    } catch (error) {
      lastModelError = error.toString();
      return false;
    }
  }

  Future<void> prepare({
    required String customInstructions,
    required void Function(double progress) onProgress,
  }) async {
    if (kIsWeb || !Platform.isAndroid) {
      throw UnsupportedError(
        'The downloaded on-device tutor is available on Android.',
      );
    }
    try {
      // Probe RAM on the SAME controller (never dispose a throwaway controller!).
      final memory = await _model.detectMemory();
      final freeRam = memory?.freeRamBytes ?? 0;
      if (freeRam > 0 && freeRam < 450 * 1024 * 1024) {
        throw StateError(
          'This phone has too little free memory (${(freeRam / (1024 * 1024)).round()} MB) for on-device inference.',
        );
      }
      final totalRam = (memory?.totalRamBytes ?? 0) > 0
          ? memory!.totalRamBytes
          : (freeRam > 0 ? freeRam : 4 * 1024 * 1024 * 1024);
      selectedModel = totalRam < 4 * 1024 * 1024 * 1024
          ? ModelCatalog.lowMemory
          : ModelCatalog.standard;

      final file = await _manager.download(
        selectedModel!,
        onProgress: onProgress,
      );
      await _model.load(file.path);
      _ready = true;
      lastModelError = null;
    } catch (error) {
      lastModelError = error.toString();
      throw StateError(
        'Could not prepare the on-device Python buddy. Connect once to download '
        'the model, check available storage and memory, then retry. $error',
      );
    }
  }

  Stream<String> ask({
    required String question,
    required int level,
    required String module,
    required List<String> unlockedConcepts,
    required String customInstructions,
    int attempt = 1,
    String preparedExample = '',
    String retrievedLessonContext = '',
    List<String> recentConversation = const [],
    String learnerName = 'friend',
    String buddyName = 'Pixel',
    String language = 'English',
    ContentPack? contentPack,
    Map<String, LessonGuide>? guides,
    String? skillLevel,
    String? editorCode,
    String? terminalOutput,
  }) async* {
    // Keep answers focused strictly on Python programming
    if (!_teachingMode.isPythonRelated(question) &&
        (editorCode == null || editorCode.trim().isEmpty)) {
      lastAnswerSource = 'Python Scope Guard';
      yield* _teachingMode.streamChat(
        prompt: question,
        userName: learnerName,
        currentTopic: module,
        skillLevel: skillLevel,
      );
      return;
    }

    // 1. Check/activate On-Device GGUF LLM if already loaded or cached on disk
    if (!_ready) {
      if (await _model.isLoaded()) {
        _ready = true;
      } else if (!kIsWeb && Platform.isAndroid) {
        await tryAutoLoadLocalModel();
      }
    }

    if (_ready) {
      final concepts = unlockedConcepts.isEmpty
          ? 'None yet; use only the Introduction task.'
          : unlockedConcepts.take(8).join(', ');
      final preference = customInstructions.trim().isEmpty
          ? 'Warm, concise, beginner-friendly.'
          : customInstructions.trim();
      final clippedContext = retrievedLessonContext.length > 1000
          ? retrievedLessonContext.substring(0, 1000)
          : retrievedLessonContext;
      final clippedHistory = recentConversation.length > 4
          ? recentConversation.sublist(recentConversation.length - 4)
          : recentConversation;
      final codeContext = (editorCode ?? '').trim().isNotEmpty
          ? '\nActive editor code:\n```python\n${editorCode!.trim()}\n```'
          : '';
      final outputContext = (terminalOutput ?? '').trim().isNotEmpty
          ? '\nLatest output:\n${terminalOutput!.trim()}'
          : '';
      // Append /no_think for Qwen3 small GGUF models so tokens stream immediately.
      final noThinkSuffix = selectedModel?.id == ModelCatalog.lowMemory.id
          ? '\n/no_think'
          : '';
      final prompt =
          '''Module: $module (Level $level)
Unlocked: $concepts
Learner: $learnerName | Attempt: $attempt
Example: $preparedExample
Lesson context: $clippedContext$codeContext$outputContext
Recent chat: ${clippedHistory.join('\n')}
Preference: $preference
Question: $question$noThinkSuffix''';

      final raw = StringBuffer();
      var yieldedLength = 0;
      try {
        await for (final token
            in _model
                .generate(
                  systemPrompt: await PromptTemplates().tutorSystem(
                    learnerName: learnerName,
                    buddyName: buddyName,
                    language: language,
                    learnerPreference: preference,
                  ),
                  userPrompt: prompt,
                  maxTokens: 320,
                  temperature: .4,
                )
                .timeout(const Duration(seconds: 45))) {
          raw.write(token);
          final readable = _extractStreamableText(raw.toString());
          if (readable.length > yieldedLength) {
            lastAnswerSource = 'On-Device LLM';
            yield readable.substring(yieldedLength);
            yieldedLength = readable.length;
          }
        }
        final finalClean = _finalizeLlmOutput(raw.toString());
        if (finalClean.isNotEmpty) {
          lastAnswerSource = 'On-Device LLM';
          if (yieldedLength == 0) {
            yield finalClean;
          } else if (finalClean.length > yieldedLength) {
            yield finalClean.substring(yieldedLength);
          }
          return;
        }
      } catch (error) {
        lastModelError = error.toString();
        if (yieldedLength > 0) return;
      }
    }

    // 2. Built-in Local Python Engine (topics + debugger + error analyzer)
    final localReply = _teachingMode.generateResponse(
      prompt: question,
      userName: learnerName,
      currentTopic: module,
      editorCode: editorCode,
      terminalOutput: terminalOutput,
      conversationHistory: recentConversation,
      contentPack: contentPack,
      guides: guides,
      skillLevel: skillLevel,
    );

    lastAnswerSource = 'Local Python Engine';
    yield* _streamText(localReply);
  }

  /// Streams clean human-readable output progressively whether the local GGUF
  /// replies in plain Markdown or JSON (`{"message": ...}`), while hiding
  /// incomplete `<think>...</think>` blocks.
  String _extractStreamableText(String rawValue) {
    final stripped = _stripThinkBlocks(rawValue);
    final trimmed = stripped.trimLeft();
    if (trimmed.isEmpty) return '';
    // Hold briefly while model might be emitting a `<think>` opening tag or JSON prefix
    if (trimmed.startsWith('<') && !trimmed.contains('>')) return '';
    if (trimmed.startsWith('{') || trimmed.startsWith('```json')) {
      return _messagePrefix(trimmed);
    }
    return stripped;
  }

  String _finalizeLlmOutput(String rawValue) {
    final stripped = _stripThinkBlocks(rawValue).trim();
    if (stripped.isEmpty) return '';
    final jsonCandidate = stripped
        .replaceFirst(RegExp(r'^```json\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^```\s*'), '')
        .replaceFirst(RegExp(r'\s*```$'), '')
        .trim();
    if (jsonCandidate.startsWith('{')) {
      try {
        final decoded = jsonDecode(jsonCandidate);
        if (decoded is Map<String, dynamic> && decoded['message'] is String) {
          return (decoded['message'] as String).trim();
        }
      } catch (_) {
        final partial = _messagePrefix(jsonCandidate).trim();
        if (partial.isNotEmpty) return partial;
      }
    }
    return stripped;
  }

  String _stripThinkBlocks(String input) {
    var out = input.replaceAll(
      RegExp(r'<think>[\s\S]*?</think>\s*', caseSensitive: false),
      '',
    );
    final openIdx = out.toLowerCase().indexOf('<think>');
    if (openIdx != -1) {
      out = out.substring(0, openIdx);
    }
    return out;
  }

  Stream<String> _streamText(String text) async* {
    final words = text.split(' ');
    for (var i = 0; i < words.length; i++) {
      yield i == words.length - 1 ? words[i] : '${words[i]} ';
      if (i % 5 == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    }
  }

  /// Stops active generation without destroying the shared native model so
  /// switching between Tutor and IDE AI keeps the GGUF model loaded.
  Future<void> close() async {
    await _model.stop();
    _manager.close();
  }

  Future<void> unload() async {
    _ready = false;
    await _model.unload();
  }

  String _messagePrefix(String value) {
    final marker = RegExp(r'"message"\s*:\s*"').firstMatch(value);
    if (marker == null) return '';
    final output = StringBuffer();
    var escaped = false;
    for (var i = marker.end; i < value.length; i++) {
      final char = value[i];
      if (escaped) {
        output.write(switch (char) {
          'n' => '\n',
          'r' => '\r',
          't' => '\t',
          _ => char,
        });
        escaped = false;
      } else if (char == r'\') {
        escaped = true;
      } else if (char == '"') {
        break;
      } else {
        output.write(char);
      }
    }
    return output.toString();
  }
}

class PreparedHintFallback {
  static String forQuestion(
    String question, {
    int attempt = 1,
    String preparedExample = '',
  }) {
    if (attempt == 3 && preparedExample.isNotEmpty) {
      return 'Here is a small worked example from this task:\n$preparedExample';
    }
    if (attempt >= 4 && preparedExample.isNotEmpty) {
      return 'Let’s walk through this task with a worked example:\n$preparedExample';
    }
    final lower = question.toLowerCase();
    if (lower.contains('quote') || lower.contains('parenth')) {
      return attempt < 2
          ? 'Quick hint: look for a pair of symbols that should match.'
          : 'Check that each opening quote and parenthesis has a matching closing one.';
    }
    if (lower.contains('indent') || lower.contains('syntax')) {
      return 'Quick hint: compare the line with the example and check the exact line named by the error.';
    }
    if (lower.contains('variable') || lower.contains('name')) {
      return 'Quick hint: give the value a clear name, then use that name where you need the value.';
    }
    if (lower.contains('list') || lower.contains('fruit')) {
      return 'Quick hint: a list keeps several values together. Check the current task for the syntax it has unlocked.';
    }
    return 'Quick hint: break the problem into one small step, then compare your code with the current lesson example.';
  }
}
