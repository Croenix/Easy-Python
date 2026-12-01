import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pypath/content_pack.dart';
import 'package:pypath/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Q&A stays locked until all sub-topics in the topic are finished',
    (tester) async {
      final pack = await tester.runAsync(
        () => ContentPackLoader().load('assets/content/en/python-v1.json'),
      );
      final task = pack!.tasks.first;
      final learner = LearnerState();

      expect(learner.isTopicFinished(task), isFalse);

      await tester.pumpWidget(
        MaterialApp(
          home: QuestionPracticeScreen(
            learner: learner,
            task: task,
            onChanged: () {},
            onAskTutor: (_) {},
          ),
        ),
      );

      expect(find.text('Finish this topic first'), findsOneWidget);
      expect(find.text('Back to Topic'), findsOneWidget);

      // Complete all but one sub-topic -> still locked
      for (var i = 0; i < task.subTopics.length - 1; i++) {
        learner.completedSubTopics.add(task.subTopics[i].id);
      }
      expect(learner.isTopicFinished(task), isFalse);

      // Complete the final sub-topic -> topic finished and Q&A unlocked
      learner.completedSubTopics.add(task.subTopics.last.id);
      expect(learner.isTopicFinished(task), isTrue);
    },
  );

  testWidgets(
    'LessonScreen omits Live Demo on concept sub-topics',
    (tester) async {
      final pack = await tester.runAsync(
        () => ContentPackLoader().load('assets/content/en/python-v1.json'),
      );
      activeContentPack = pack;
      final learner = LearnerState();

      await tester.pumpWidget(
        MaterialApp(
          home: LessonScreen(
            learner: learner,
            index: 0,
            initialSubTopicIndex: 0,
            onChanged: () {},
            onAskTutor: (_) {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('What is Python?'), findsOneWidget);
      expect(find.text('Concept'), findsOneWidget);
      expect(find.text('How it works'), findsOneWidget);
      expect(find.text('Live Demo'), findsNothing);
    },
  );
}
