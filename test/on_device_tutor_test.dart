import 'package:flutter_test/flutter_test.dart';
import 'package:pypath/on_device_tutor.dart';

class _FakeTutorModel implements TutorModel {
  _FakeTutorModel({
    required this.tokens,
    this.loaded = true,
    this.shouldThrow = false,
  });

  final List<String> tokens;
  bool loaded;
  final bool shouldThrow;

  @override
  Future<bool> isLoaded() async => loaded;

  @override
  Future<DeviceMemoryInfo?> detectMemory() async => (
    freeRamBytes: 2 * 1024 * 1024 * 1024,
    totalRamBytes: 6 * 1024 * 1024 * 1024,
  );

  @override
  Future<void> load(String modelPath) async {
    loaded = true;
  }

  @override
  Stream<String> generate({
    required String systemPrompt,
    required String userPrompt,
    required int maxTokens,
    required double temperature,
  }) async* {
    if (shouldThrow) throw StateError('Native LLM error');
    for (final t in tokens) {
      yield t;
    }
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> unload() async {
    loaded = false;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('streams plain Markdown and strips <think> blocks from GGUF LLM', () async {
    final fake = _FakeTutorModel(
      tokens: [
        '<think>',
        'reasoning about print',
        '</think>\n',
        'Use `print("Hi")` ',
        'with parentheses `()` and quotes.',
      ],
    );
    final tutor = OnDeviceTutor(model: fake);

    final out = await tutor
        .ask(
          question: 'How does print() work in Python?',
          level: 1,
          module: 'Output & Printing',
          unlockedConcepts: const ['print()'],
          customInstructions: '',
        )
        .join();

    expect(tutor.lastAnswerSource, 'On-Device LLM');
    expect(out, isNot(contains('<think>')));
    expect(out, isNot(contains('reasoning about print')));
    expect(out, contains('Use `print("Hi")` with parentheses `()` and quotes.'));
  });

  test('extracts JSON or fenced JSON message responses cleanly from LLM', () async {
    final fake = _FakeTutorModel(
      tokens: [
        '```json\n{"message": ',
        '"Try `print(42)` without quotes for numbers.", ',
        '"hint": null}\n```',
      ],
    );
    final tutor = OnDeviceTutor(model: fake);

    final out = await tutor
        .ask(
          question: 'How do I print a number in Python?',
          level: 1,
          module: 'Output & Printing',
          unlockedConcepts: const ['print()'],
          customInstructions: '',
        )
        .join();

    expect(tutor.lastAnswerSource, 'On-Device LLM');
    expect(out, 'Try `print(42)` without quotes for numbers.');
  });

  test('falls back cleanly to Local Python Engine when LLM throws', () async {
    final fake = _FakeTutorModel(
      tokens: const [],
      loaded: false,
      shouldThrow: true,
    );
    final tutor = OnDeviceTutor(model: fake);

    final out = await tutor
        .ask(
          question: 'Explain Python loops with range',
          level: 1,
          module: 'Loops',
          unlockedConcepts: const ['for', 'range'],
          customInstructions: '',
        )
        .join();

    expect(tutor.lastAnswerSource, 'Local Python Engine');
    expect(out.trim(), isNotEmpty);
    expect(out, contains('range'));
  });
}
