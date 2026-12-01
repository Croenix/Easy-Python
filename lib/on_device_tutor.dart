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

abstract interface class TutorModel {
  Future<void> load(String modelPath);
  Stream<String> generate({
    required String systemPrompt,
    required String userPrompt,
    required int maxTokens,
    required double temperature,
  });
  Future<void> unload();
}

class LlamaCppTutorModel implements TutorModel {
  LlamaCppTutorModel({LlamaController? controller})
    : _controller = controller ?? LlamaController();

  LlamaController _controller;

  @override
  Future<void> load(String modelPath) async {
    await _controller.loadModel(
      modelPath: modelPath,
      threads: 4,
      contextSize: 2048,
      gpuLayers: 0,
    );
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
  Future<void> unload() async {
    await _controller.dispose();
    _controller = LlamaController();
  }
}

/// Hybrid online + offline Python tutor runtime.
/// Uses online AI (Gemini / OpenAI / Groq or live Python Q&A lookup) when
/// connected, and falls back smoothly to the on-device LLM or offline Python
/// knowledge engine.
class OnDeviceTutor {
  OnDeviceTutor({
    TutorModel? model,
    ModelManager? manager,
    PythonTeachingMode? teachingMode,
    this.onlineEnabled = true,
    this.onlineProvider = 'gemini',
    this.onlineApiKey = '',
  }) : _model = model ?? LlamaCppTutorModel(),
       _manager = manager ?? ModelManager(),
       _teachingMode = teachingMode ?? const PythonTeachingMode();

  final TutorModel _model;
  final ModelManager _manager;
  final PythonTeachingMode _teachingMode;
  bool _ready = false;
  ModelSpec? selectedModel;

  bool onlineEnabled;
  String onlineProvider;
  String onlineApiKey;
  String lastAnswerSource = 'Offline Engine';

  bool get isReady => _ready;

  String get activeModeLabel {
    if (onlineEnabled && onlineApiKey.trim().isNotEmpty) {
      return '${onlineProvider.toUpperCase()} Online + Offline';
    }
    if (_ready && onlineEnabled) return 'Online + On-Device LLM';
    if (_ready) return 'On-Device AI Model';
    if (onlineEnabled) return 'Hybrid · Online + Offline';
    return 'Offline Python Engine';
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
      final probe = LlamaController();
      final device = await probe.detectGpu();
      await probe.dispose();
      if (device.freeRamBytes > 0 && device.freeRamBytes < 600 * 1024 * 1024) {
        throw StateError(
          'This phone has too little free memory (${(device.freeRamBytes / (1024 * 1024)).round()} MB) for on-device inference.',
        );
      }
      final totalRam = device.deviceLocalMemoryBytes > 0
          ? device.deviceLocalMemoryBytes
          : (device.freeRamBytes > 0
                ? device.freeRamBytes
                : 4 * 1024 * 1024 * 1024);
      selectedModel = totalRam < 4 * 1024 * 1024 * 1024
          ? ModelCatalog.lowMemory
          : ModelCatalog.standard;
      final file = await _manager.download(
        selectedModel!,
        onProgress: onProgress,
      );
      await _model.load(file.path);
      _ready = true;
    } catch (error) {
      throw StateError(
        'Could not prepare the on-device Python buddy. Connect once to download '
        'the selected model, check available storage and memory, then retry. $error',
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

    // 1. Try Online AI (configured Gemini / OpenAI / Groq key)
    if (onlineEnabled && !kIsWeb && onlineApiKey.trim().isNotEmpty) {
      final onlineReply = await _askOnlineAiProvider(
        question: question,
        level: level,
        module: module,
        customInstructions: customInstructions,
        retrievedContext: retrievedLessonContext,
        recentConversation: recentConversation,
        learnerName: learnerName,
        buddyName: buddyName,
        language: language,
        skillLevel: skillLevel,
      );
      if (onlineReply != null && onlineReply.trim().isNotEmpty) {
        lastAnswerSource = 'Online AI';
        yield* _streamText(onlineReply);
        return;
      }
    }

    // 2. Try On-Device LLM if downloaded & active
    if (_ready) {
      final concepts = unlockedConcepts.isEmpty
          ? 'None yet; use only the Introduction task.'
          : unlockedConcepts.join(', ');
      final preference = customInstructions.trim().isEmpty
          ? 'Warm, concise, beginner-friendly.'
          : customInstructions.trim();
      final prompt =
          '''Current User Progress: Level $level, Module $module.
Unlocked Concepts: $concepts.
Learner: $learnerName. Buddy: $buddyName.
Attempt: $attempt. Prepared lesson example: $preparedExample.
Retrieved lesson chunks: $retrievedLessonContext
Recent conversation: ${recentConversation.join('\n')}
Learner Preference: $preference.
User Submission/Question: $question''';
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
                  maxTokens: 260,
                  temperature: .4,
                )
                .timeout(const Duration(seconds: 12))) {
          raw.write(token);
          final partial = _messagePrefix(raw.toString());
          if (partial.length > yieldedLength) {
            lastAnswerSource = 'On-Device LLM';
            yield partial.substring(yieldedLength);
            yieldedLength = partial.length;
          }
        }
        final decoded = jsonDecode(raw.toString()) as Map<String, dynamic>;
        final message = decoded['message'];
        if (message is String && message.trim().isNotEmpty) {
          lastAnswerSource = 'On-Device LLM';
          if (yieldedLength == 0) yield message;
          return;
        }
      } catch (_) {
        if (yieldedLength > 0) return;
      }
    }

    // 3. Evaluate upgraded Offline Python Engine (216 sub-topics + error analyzer)
    final offlineReply = _teachingMode.generateResponse(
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

    final isGenericOffline = offlineReply.contains('toggle **Online Lookup**');

    // 4. If online without API key and query is broader/not directly matched offline,
    // fetch live Python Q&A from StackOverflow Python API cleanly!
    if (onlineEnabled && !kIsWeb && isGenericOffline) {
      final onlineQa = await _lookupOnlinePythonQa(question, learnerName);
      if (onlineQa != null && onlineQa.trim().isNotEmpty) {
        lastAnswerSource = 'Online Python Q&A';
        yield* _streamText(onlineQa);
        return;
      }
    }

    lastAnswerSource = 'Offline Knowledge';
    yield* _streamText(offlineReply);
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

  Future<String?> _askOnlineAiProvider({
    required String question,
    required int level,
    required String module,
    required String customInstructions,
    required String retrievedContext,
    required List<String> recentConversation,
    required String learnerName,
    required String buddyName,
    required String language,
    String? skillLevel,
  }) async {
    final key = onlineApiKey.trim();
    if (key.isEmpty) return null;

    final systemMsg =
        'You are $buddyName, a concise, friendly Python programming tutor for $learnerName '
        '(Skill level: ${skillLevel ?? 'Level $level'}, Current module: $module). '
        'Only answer questions related to Python programming, debugging, libraries, algorithms, or software engineering. '
        'If the user asks something completely unrelated to programming, politely steer back to Python. '
        'Reply in $language. Keep explanations clear, concise, and include a short Python code example when helpful. '
        '${customInstructions.trim()}';

    final userMsg = [
      if (retrievedContext.trim().isNotEmpty)
        'Course context:\n$retrievedContext',
      if (recentConversation.isNotEmpty)
        'Recent chat:\n${recentConversation.join('\n')}',
      'Question:\n$question',
    ].join('\n\n');

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      if (onlineProvider == 'gemini') {
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$key',
        );
        final req = await client.postUrl(uri);
        req.headers.contentType = ContentType.json;
        req.write(
          jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': systemMsg},
              ],
            },
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': userMsg},
                ],
              },
            ],
            'generationConfig': {'temperature': 0.35, 'maxOutputTokens': 650},
          }),
        );
        final res = await req.close().timeout(const Duration(seconds: 12));
        final body = await res.transform(utf8.decoder).join();
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final json = jsonDecode(body) as Map<String, dynamic>;
          final candidates = json['candidates'] as List?;
          if (candidates != null && candidates.isNotEmpty) {
            final parts =
                (candidates.first['content']?['parts'] as List?) ?? const [];
            if (parts.isNotEmpty) {
              return parts.first['text'] as String?;
            }
          }
        }
      } else {
        final isGroq = onlineProvider == 'groq';
        final endpoint = isGroq
            ? 'https://api.groq.com/openai/v1/chat/completions'
            : 'https://api.openai.com/v1/chat/completions';
        final model = isGroq ? 'llama-3.3-70b-versatile' : 'gpt-4o-mini';
        final req = await client.postUrl(Uri.parse(endpoint));
        req.headers.contentType = ContentType.json;
        req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $key');
        req.write(
          jsonEncode({
            'model': model,
            'messages': [
              {'role': 'system', 'content': systemMsg},
              {'role': 'user', 'content': userMsg},
            ],
            'temperature': 0.35,
            'max_tokens': 650,
          }),
        );
        final res = await req.close().timeout(const Duration(seconds: 12));
        final body = await res.transform(utf8.decoder).join();
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final json = jsonDecode(body) as Map<String, dynamic>;
          final choices = json['choices'] as List?;
          if (choices != null && choices.isNotEmpty) {
            return choices.first['message']?['content'] as String?;
          }
        }
      }
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
    return null;
  }

  Future<String?> _lookupOnlinePythonQa(String question, String learnerName) async {
    final cleanQ = question
        .replaceAll(RegExp(r'[^\w\s\.\-\+\*]'), ' ')
        .trim();
    if (cleanQ.isEmpty) return null;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final searchUri = Uri.https('api.stackexchange.com', '/2.3/search/advanced', {
        'order': 'desc',
        'sort': 'relevance',
        'q': cleanQ,
        'tagged': 'python',
        'accepted': 'True',
        'site': 'stackoverflow',
        'pagesize': '2',
      });
      final req = await client.getUrl(searchUri);
      req.headers.set(HttpHeaders.userAgentHeader, 'EasyPython/1.0');
      final res = await req.close().timeout(const Duration(seconds: 7));
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode != 200) return null;

      final data = jsonDecode(body) as Map<String, dynamic>;
      final items = data['items'] as List?;
      if (items == null || items.isEmpty) return null;

      final topQ = items.first as Map<String, dynamic>;
      final qId = topQ['question_id'];
      final qTitle = _unescapeHtml(topQ['title'] as String? ?? '');
      if (qId == null) return null;

      final ansUri = Uri.https(
        'api.stackexchange.com',
        '/2.3/questions/$qId/answers',
        {
          'order': 'desc',
          'sort': 'votes',
          'site': 'stackoverflow',
          'filter': 'withbody',
          'pagesize': '1',
        },
      );
      final ansReq = await client.getUrl(ansUri);
      ansReq.headers.set(HttpHeaders.userAgentHeader, 'EasyPython/1.0');
      final ansRes = await ansReq.close().timeout(const Duration(seconds: 7));
      final ansBody = await ansRes.transform(utf8.decoder).join();
      if (ansRes.statusCode != 200) return null;

      final ansData = jsonDecode(ansBody) as Map<String, dynamic>;
      final ansItems = ansData['items'] as List?;
      if (ansItems == null || ansItems.isEmpty) return null;

      final htmlBody = ansItems.first['body'] as String? ?? '';
      final formatted = _stripHtmlToMarkdown(htmlBody);
      if (formatted.trim().isEmpty) return null;

      final truncated = formatted.length > 900
          ? '${formatted.substring(0, 900).trim()}...'
          : formatted.trim();
      return 'Hey $learnerName! From **Online Python Q&A** (*$qTitle*):\n\n$truncated';
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  String _stripHtmlToMarkdown(String html) {
    var s = html
        .replaceAll(RegExp(r'<pre[^>]*><code[^>]*>'), '\n```python\n')
        .replaceAll('</code></pre>', '\n```\n')
        .replaceAll(RegExp(r'<code[^>]*>'), '`')
        .replaceAll('</code>', '`')
        .replaceAll(RegExp(r'<li[^>]*>'), '\n• ')
        .replaceAll(RegExp(r'<br\s*/?>|</p>|</h\d>'), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '');
    s = _unescapeHtml(s);
    return s.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  String _unescapeHtml(String input) => input
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');

  Future<void> close() async {
    if (Platform.isAndroid && !_ready) {
      await _model.unload();
    } else {
      await unload();
    }
    _manager.close();
  }

  Future<void> unload() async {
    if (!_ready) return;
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
