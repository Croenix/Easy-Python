import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pypath/content_pack.dart';
import 'package:pypath/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('customizes stages cleanly from onboarding Python knowledge', () async {
    final pack = await ContentPackLoader().load(
      'assets/content/en/python-v1.json',
    );
    activeContentPack = pack;
    final learner = LearnerState();

    // Beginner starts at Stage 1 with all 4 stages
    learner.applyKnowledgeSeed('Beginner');
    expect(learner.personalizedStartStageNumber, 1);
    expect(learner.customizedStages(pack.stages).map((s) => s.stageNumber), [
      1,
      2,
      3,
      4,
    ]);
    expect(learner.selectedLesson, 0);

    // Intermediate starts directly at Stage 2, skipping Stage 1 foundations
    learner.applyKnowledgeSeed('Intermediate');
    expect(learner.personalizedStartStageNumber, 2);
    expect(learner.customizedStages(pack.stages).map((s) => s.stageNumber), [
      2,
      3,
      4,
    ]);
    expect(learner.selectedLesson, 8);

    // Advanced starts directly at Stage 3 + Stage 4
    learner.applyKnowledgeSeed('Advanced');
    expect(learner.personalizedStartStageNumber, 3);
    expect(learner.customizedStages(pack.stages).map((s) => s.stageNumber), [
      3,
      4,
    ]);
    expect(learner.selectedLesson, 13);

    // Switching back down to Beginner clears seeded quick-review completions
    learner.applyKnowledgeSeed('Beginner');
    expect(learner.completed, isEmpty);
    expect(learner.completedProjects, isEmpty);
    expect(learner.selectedLesson, 0);
  });

  testWidgets(
    'PathScreen follows Introduction -> Printing Learn -> Build Project -> Next Topic',
    (tester) async {
      final pack = await tester.runAsync(
        () => ContentPackLoader().load('assets/content/en/python-v1.json'),
      );
      activeContentPack = pack;
      final learner = LearnerState()..applyKnowledgeSeed('Beginner');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListenableBuilder(
              listenable: learner,
              builder: (_, __) => PathScreen(
                learner: learner,
                onOpenLesson: (_) {},
                onChanged: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Your Course Outline'), findsOneWidget);
      expect(find.text('NEXT STEP · LEARN TOPIC'), findsOneWidget);
      expect(find.text('Introduction'), findsWidgets);

      // Finish Introduction -> next sequential step is Output & Printing (print)
      await tester.runAsync(() => learner.completeTopicChapter(pack!.tasks[0]));
      await tester.pump();

      expect(find.text('NEXT STEP · LEARN TOPIC'), findsOneWidget);
      expect(find.text('Output & Printing (print)'), findsWidgets);

      // Finish Output & Printing -> unlocks its Personal Terminal Greeter project!
      await tester.runAsync(() => learner.completeTopicChapter(pack!.tasks[1]));
      await tester.pump();

      expect(find.text('NEXT STEP · BUILD PROJECT'), findsOneWidget);
      expect(find.text('BUILD PROJECT · UNLOCKED'), findsOneWidget);
      expect(find.text('Personal Terminal Greeter'), findsWidgets);

      // Complete project -> unlocks Topic 3 (Variables, Data Types, Input/Output)!
      await tester.runAsync(
        () => learner.completeProject(pack!.tasks[1].id, task: pack.tasks[1]),
      );
      await tester.pump();

      expect(find.text('PROJECT BUILT ✓'), findsOneWidget);
      expect(find.text('NEXT STEP · LEARN TOPIC'), findsOneWidget);
      expect(find.text('Variables, Data Types, Input/Output'), findsWidgets);
    },
  );
}
