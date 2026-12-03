import 'package:flutter_test/flutter_test.dart';
import 'package:pypath/content_pack.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads the 4-stage Python mastery roadmap content pack', () async {
    final pack = await ContentPackLoader().load(
      'assets/content/en/python-v1.json',
    );

    expect(pack.id, 'python-core-en');
    expect(pack.version, 1);
    expect(pack.stages.length, 4);
    expect(pack.stages[0].title, contains('Foundations'));
    expect(pack.stages[1].title, contains('Intermediate'));
    expect(pack.stages[2].title, contains('Advanced'));
    expect(pack.stages[3].title, contains('Mastery'));

    // Stage 1 has 8 topics and 2 projects
    expect(pack.stages[0].tasks.length, 8);
    expect(pack.stages[0].projects.length, 2);
    expect(pack.stages[0].tasks.first.title, 'Introduction');
    expect(pack.stages[0].tasks.first.examples, isEmpty);
    expect(pack.stages[0].tasks.first.hasQna, isFalse);
    expect(pack.stages[0].tasks[1].title, contains('Printing'));
    expect(pack.stages[0].tasks[2].title, contains('Variables'));
    expect(pack.stages[0].tasks[3].title, contains('Operators'));
    expect(pack.stages[0].tasks[4].title, contains('Loops'));
    expect(pack.stages[0].tasks[5].title, 'Strings');
    expect(pack.stages[0].tasks[6].title, contains('Lists'));
    expect(pack.stages[0].tasks[7].title, 'Functions');

    // Stage 4 has tracks
    expect(pack.stages[3].tracks.length, 5);
    expect(pack.stages[3].tracks.map((t) => t.id).toList(), [
      'web',
      'data',
      'automation',
      'ai_ml',
      'security',
    ]);

    expect(pack.tasks[1].practicals.first.type, 'multipleChoice');
    expect(pack.tasks[1].project['steps'], isA<List>());
    expect(pack.guides['L1-01']?.friendProblem, contains('{name}'));

    // Every subject has at least 10 sub-topics with concept, workings, demo, and training
    for (final task in pack.tasks) {
      expect(
        task.subTopics.length,
        greaterThanOrEqualTo(10),
        reason: '${task.id} should have at least 10 sub-topics',
      );
      for (final sub in task.subTopics) {
        expect(sub.concept.trim(), isNotEmpty);
        expect(sub.workings.trim(), isNotEmpty);
        expect(sub.demoCode.trim(), isNotEmpty);
        expect(sub.demoOutput.trim(), isNotEmpty);
        expect(sub.trainingQuestion?.trim(), isNotEmpty);
        expect(sub.trainingOptions.length, greaterThanOrEqualTo(2));
        expect(sub.trainingAnswer?.trim(), isNotEmpty);
      }
    }
  });

  test('rejects unsupported content pack schemas', () {
    expect(
      () => ContentPack.fromJson({'schemaVersion': 99}),
      throwsFormatException,
    );
  });
}
