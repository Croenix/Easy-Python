import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pypath/content_pack.dart';
import 'package:pypath/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets(
    'Q&A stays locked until the full topic chapter is finished',
    (tester) async {
      final pack = await tester.runAsync(
        () => ContentPackLoader().load('assets/content/en/python-v1.json'),
      );
      activeContentPack = pack;
      final printTask = pack!.tasks[1]; // L1-02 Output & Printing
      final learner = LearnerState();

      expect(learner.isTopicFinished(printTask), isFalse);

      await tester.pumpWidget(
        MaterialApp(
          home: QuestionPracticeScreen(
            learner: learner,
            task: printTask,
            onChanged: () {},
            onAskTutor: (_) {},
          ),
        ),
      );

      expect(find.text('Finish this topic first'), findsOneWidget);
      expect(find.text('Back to Topic'), findsOneWidget);

      await learner.completeTopicChapter(printTask);
      expect(learner.isTopicFinished(printTask), isTrue);
    },
  );

  testWidgets(
    'Introduction omits Try it Yourself and Q&A; Printing teaches brackets before Try it Yourself & Q&A',
    (tester) async {
      final pack = await tester.runAsync(
        () => ContentPackLoader().load('assets/content/en/python-v1.json'),
      );
      activeContentPack = pack;
      final learner = LearnerState();

      // 1. Introduction (index 0) is pure conceptual intro without Try it Yourself or Q&A
      await tester.pumpWidget(
        MaterialApp(
          home: LessonScreen(
            learner: learner,
            index: 0,
            onChanged: () {},
            onAskTutor: (_) {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('What is Python?'), findsWidgets);
      expect(find.text('What can Python do?'), findsWidgets);
      expect(find.textContaining('Try it Yourself'), findsNothing);
      expect(find.text('Q&A'), findsNothing);
      expect(find.text('Mark Topic Complete'), findsOneWidget);

      // 2. Output & Printing (index 1) teaches parentheses/quotes before Try it Yourself & Q&A
      await tester.pumpWidget(
        MaterialApp(
          home: LessonScreen(
            learner: learner,
            index: 1,
            onChanged: () {},
            onAskTutor: (_) {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('What is print()? (Python Output)'), findsWidgets);
      final chapterScrollable = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(
        find.text('Importance of Parentheses ()'),
        250,
        scrollable: chapterScrollable,
      );
      expect(find.text('Importance of Parentheses ()'), findsWidgets);

      await tester.scrollUntilVisible(
        find.textContaining('Try it Yourself'),
        250,
        scrollable: chapterScrollable,
      );
      expect(find.textContaining('Try it Yourself'), findsOneWidget);
      expect(find.text('Mark Topic Complete & Unlock Q&A'), findsOneWidget);

      await tester.tap(find.text('Mark Topic Complete & Unlock Q&A'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();

      expect(find.text('Start Output & Printing (print) Q&A →'), findsOneWidget);
    },
  );
}
