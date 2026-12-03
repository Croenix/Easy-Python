import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'answer_evaluator.dart';
import 'design_system.dart';
import 'content_pack.dart';
import 'lesson_content.dart';
import 'lesson_retriever.dart';
import 'on_device_tutor.dart';
import 'personalization.dart';
import 'pyodide_runner.dart';
import 'python_ide_screen.dart';
import 'python_teaching_mode.dart';

const ink = AppColors.ink;
const primary = AppColors.blue;
const accent = AppColors.orange;
const coral = AppColors.coral;
const success = AppColors.green;
const error = AppColors.danger;
const streakColor = AppColors.orange;
const surface = AppColors.lightBackground;
const codeColor = AppColors.code;
ContentPack? activeContentPack;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PyPathApp());
}

class PyPathApp extends StatefulWidget {
  const PyPathApp({super.key});

  @override
  State<PyPathApp> createState() => _PyPathAppState();
}

class _PyPathAppState extends State<PyPathApp> {
  final learner = LearnerState();
  bool ready = false;

  @override
  void initState() {
    super.initState();
    Future.wait([learner.load(), _loadContentPack()]).then((_) {
      if (mounted) setState(() => ready = true);
    });
  }

  Future<void> _loadContentPack() async {
    try {
      activeContentPack = await ContentPackLoader().load(
        'assets/content/en/python-v1.json',
      );
      lessonGuides.addAll(activeContentPack!.guides);
    } catch (_) {
      // Keep the bundled legacy lessons usable if a local pack is damaged.
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Easy Python',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: learner.themeMode,
      home: !ready
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : learner.onboarded
          ? MainShell(learner: learner, onChanged: () => setState(() {}))
          : WelcomeScreen(learner: learner, onDone: () => setState(() {})),
    );
  }
}

class Lesson {
  const Lesson(
    this.id,
    this.title,
    this.module,
    this.minutes,
    this.summary,
    this.example, {
    this.completed = false,
  });
  final String id;
  final String title;
  final String module;
  final int minutes;
  final String summary;
  final String example;
  final bool completed;
}

const lessons = <Lesson>[
  Lesson(
    'L1-01',
    'Introduction',
    'Getting started',
    5,
    'Python is a language for giving clear instructions to a computer. You can use it to automate small tasks, explore data, or build apps.',
    'print("Hello, Python!")',
  ),
  Lesson(
    'L1-02',
    'Get Started',
    'Getting started',
    5,
    'A program is a set of instructions. Python reads your code and runs each instruction in order.',
    'print("Good morning, Asha!")',
  ),
  Lesson(
    'L1-03',
    'Syntax',
    'Getting started',
    6,
    'A comment is a note for people reading your code. Start it with #. Python skips that line when it runs your program.',
    '# Welcome message\nprint("You can do this!")',
  ),
  Lesson(
    'L1-04',
    'Save a value in a variable',
    'Variables and data',
    7,
    'A variable gives a value a useful name. Choose names that tell you what the value represents.',
    'name = "Asha"\nprint(name)',
  ),
  Lesson(
    'L1-05',
    'Work with numbers',
    'Variables and data',
    7,
    'Python can add, subtract, multiply, and divide numbers. Use ** for powers and // for whole-number division.',
    'minutes = 25\nprint(minutes + 5)',
  ),
  Lesson(
    'L1-06',
    'Join text with f-strings',
    'Variables and data',
    7,
    'An f-string places variable values inside a sentence. Put f before the quote and wrap each variable in braces.',
    'name = "Asha"\nprint(f"Welcome, {name}!")',
  ),
  Lesson(
    'L1-07',
    'Choose the right data type',
    'Variables and data',
    7,
    'Text is a str, whole numbers are int, decimal numbers are float, and True or False values are bool.',
    'age = 21\nprint(type(age).__name__)',
  ),
  Lesson(
    'L1-08',
    'Compare values',
    'Decisions',
    7,
    'Comparisons answer a yes-or-no question. They produce True or False. Use == to compare and = to assign.',
    'temperature = 18\nprint(temperature < 20)',
  ),
  Lesson(
    'L1-09',
    'Make a decision with if',
    'Decisions',
    8,
    'An if statement runs an indented block only when its condition is true. Indentation shows which lines belong together.',
    'rainy = True\nif rainy:\n    print("Take an umbrella")',
  ),
  Lesson(
    'L1-10',
    'Add another choice',
    'Decisions',
    8,
    'Use elif for another condition and else for the fallback. Python stops at the first matching branch.',
    'score = 82\nif score >= 80:\n    print("Great work!")\nelse:\n    print("Keep practicing")',
  ),
  Lesson(
    'L1-11',
    'Combine conditions',
    'Decisions',
    8,
    'Use and when both conditions must be true, or when either can be true, and not to reverse a condition.',
    'age = 19\nhas_ticket = True\nprint(age >= 18 and has_ticket)',
  ),
  Lesson(
    'L1-12',
    'Repeat with for',
    'Loops',
    8,
    'A for loop repeats its indented block for each item in a sequence. It is a good fit when you know what to loop over.',
    'for day in ["Mon", "Tue", "Wed"]:\n    print(day)',
  ),
  Lesson(
    'L1-13',
    'Count with range',
    'Loops',
    8,
    'range(stop) counts from zero up to, but not including, stop. Add a start value when counting from somewhere else.',
    'for number in range(1, 4):\n    print(number)',
  ),
  Lesson(
    'L1-14',
    'Repeat with while',
    'Loops',
    9,
    'A while loop repeats while its condition is true. Update the condition inside the loop so it can eventually stop.',
    'tries = 0\nwhile tries < 3:\n    print("Try again")\n    tries += 1',
  ),
  Lesson(
    'L1-15',
    'Control a loop',
    'Loops',
    8,
    'Use break to stop a loop early and continue to skip to the next turn. Keep loop control easy to follow.',
    'for number in range(1, 6):\n    if number == 4:\n        break\n    print(number)',
  ),
  Lesson(
    'L1-16',
    'Plan a guessing game',
    'Loops',
    10,
    'A guessing game combines input, decisions, and repetition. First make a clear plan: choose a secret number, ask, compare, and repeat.',
    'secret = 7\nguess = 5\nif guess < secret:\n    print("Try a higher number")',
  ),
];

enum TaskStatus { locked, current, completed, quickReview }

class LearnerState extends ChangeNotifier {
  static const storageKey = 'pypath.mobile.v1';
  bool onboarded = false;
  String username = 'friend';
  String get name => username;
  ThemeMode themeMode = ThemeMode.system;
  String goal = 'Just curious';
  String dailyTime = '30 min';
  String experience = 'New';
  String ageRange = '18–24';
  String qualification = 'Undergraduate';
  String referralSource = 'Search';
  String hasCodedBefore = 'No';
  String pythonLevel = 'Beginner';
  String learningStyle = 'Hands-on';
  String language = 'English';
  String buddyName = 'Python Coach';
  String tutorInstructions = '';
  String selectedStage4Track = 'web';
  final Set<String> quickReviewTasks = {};
  final adaptation = PersonalizationState();
  int xp = 0;
  int streak = 0;
  int selectedLesson = 0;
  String? lastActivityDay;
  String? streakFreezeWeek;
  final Set<String> completed = {};
  final Set<String> completedSubTopics = {};
  final Set<String> readLessons = {};
  final Set<String> attemptedPracticals = {};
  final Set<String> answeredPracticalQuestions = {};
  final Set<String> passedPracticalQuestions = {};
  final Set<String> completedExercises = {};
  final Set<String> completedProjects = {};
  final Set<String> seenReviews = {};
  final Map<String, int> failures = {};

  bool get isBeginnerProfile =>
      pythonLevel == 'New to Python' || pythonLevel == 'Beginner';

  int get personalizedStartStageNumber =>
      PersonalizationEngine.startStageForLevel(pythonLevel);

  /// Filters the syllabus to match the learner's onboarding Python knowledge
  /// unless [includeEarlier] is explicitly enabled.
  List<CourseStage> customizedStages(
    List<CourseStage> allStages, {
    bool includeEarlier = false,
  }) {
    if (includeEarlier) return allStages;
    final minStage = personalizedStartStageNumber;
    final filtered =
        allStages.where((s) => s.stageNumber >= minStage).toList();
    return filtered.isNotEmpty ? filtered : allStages;
  }

  String get recommendedStageId {
    final stageNum = PersonalizationEngine.startStageForLevel(pythonLevel);
    return 'stage-$stageNum';
  }

  int completedSubTopicsCount(ContentTask task) {
    if (task.subTopics.isEmpty) return completed.contains(task.id) ? 1 : 0;
    if (completed.contains(task.id)) return task.subTopics.length;
    return task.subTopics
        .where((s) => completedSubTopics.contains(s.id))
        .length;
  }

  bool isTopicFinished(ContentTask task) {
    if (completed.contains(task.id) || readLessons.contains(task.id)) return true;
    if (task.subTopics.isEmpty) return false;
    return task.subTopics.every((s) => completedSubTopics.contains(s.id));
  }

  bool isTopicFinishedByIndex(int index) {
    final tasks = activeContentPack?.tasks ?? const <ContentTask>[];
    if (tasks.isNotEmpty && index >= 0 && index < tasks.length) {
      return isTopicFinished(tasks[index]);
    }
    final id = (index >= 0 && index < lessons.length) ? lessons[index].id : '';
    return id.isNotEmpty &&
        (completed.contains(id) || readLessons.contains(id));
  }

  double subTopicProgress(ContentTask task) {
    if (task.subTopics.isEmpty) return completed.contains(task.id) ? 1.0 : 0.0;
    return (completedSubTopicsCount(task) / task.subTopics.length).clamp(0.0, 1.0);
  }

  int get totalSubTopicsCount {
    final tasks = activeContentPack?.tasks ?? const <ContentTask>[];
    return tasks.fold<int>(0, (sum, t) => sum + t.subTopics.length);
  }

  int get completedSubTopicsTotal {
    final tasks = activeContentPack?.tasks ?? const <ContentTask>[];
    return tasks.fold<int>(0, (sum, t) => sum + completedSubTopicsCount(t));
  }

  String get rank => xp >= 8000
      ? 'Master'
      : xp >= 4000
      ? 'Engineer'
      : xp >= 1500
      ? 'Developer'
      : xp >= 500
      ? 'Coder'
      : 'Newbie';
  double masteryFor(String topicId) => adaptation.mastery(topicId);
  int get lessonsPerDay => PersonalizationEngine.lessonsPerDay(dailyTime);
  DateTime get estimatedFinishDate {
    final total = activeContentPack?.tasks.length ?? lessons.length;
    final remaining = (total - completed.length).clamp(1, 100);
    return PersonalizationEngine.estimatedFinishDate(
      from: DateTime.now(),
      remainingLessons: remaining,
      dailyTime: dailyTime,
    );
  }

  int get nextRankXp => xp < 500
      ? 500
      : xp < 1500
      ? 1500
      : xp < 4000
      ? 4000
      : xp < 8000
      ? 8000
      : 10000;
  int get rankStart => xp < 500
      ? 0
      : xp < 1500
      ? 500
      : xp < 4000
      ? 1500
      : xp < 8000
      ? 4000
      : 8000;
  int get dueReviews => completed.length > seenReviews.length
      ? completed.length - seenReviews.length
      : 0;

  double get overallRoadmapProgress {
    final tasks = activeContentPack?.tasks ?? const <ContentTask>[];
    if (tasks.isEmpty) return (completed.length / 16).clamp(0.0, 1.0);
    final done = tasks.where((t) => completed.contains(t.id)).length;
    return (done / tasks.length).clamp(0.0, 1.0);
  }

  int get currentActiveRoadmapIndex {
    final tasks = activeContentPack?.tasks ?? const <ContentTask>[];
    if (tasks.isEmpty) return selectedLesson.clamp(0, lessons.length - 1);
    final idx = tasks.indexWhere((t) => !completed.contains(t.id));
    return idx != -1 ? idx : tasks.length - 1;
  }

  TaskStatus taskStatus(
    String taskId,
    int globalIndex,
    List<ContentTask> allTasks,
  ) {
    if (completed.contains(taskId)) {
      if (quickReviewTasks.contains(taskId)) return TaskStatus.quickReview;
      return TaskStatus.completed;
    }
    final firstUncompleted = allTasks.indexWhere(
      (t) => !completed.contains(t.id),
    );
    if (firstUncompleted == -1 ||
        globalIndex == firstUncompleted ||
        globalIndex <= selectedLesson) {
      return TaskStatus.current;
    }
    if (globalIndex == 0 ||
        (globalIndex > 0 && completed.contains(allTasks[globalIndex - 1].id))) {
      return TaskStatus.current;
    }
    return TaskStatus.locked;
  }

  double stageProgress(CourseStage stage) {
    if (stage.tasks.isEmpty) return 0.0;
    final done = stage.tasks.where((t) => completed.contains(t.id)).length;
    return (done / stage.tasks.length).clamp(0.0, 1.0);
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      onboarded = data['onboarded'] == true;
      username = data['username'] as String? ?? username;
      final savedTheme = data['themeMode'] as String?;
      if (savedTheme != null) {
        themeMode = ThemeMode.values.firstWhere(
          (mode) => mode.name == savedTheme,
          orElse: () => ThemeMode.system,
        );
      }
      goal = data['goal'] as String? ?? goal;
      dailyTime = data['dailyTime'] as String? ?? dailyTime;
      experience = data['experience'] as String? ?? experience;
      ageRange = data['ageRange'] as String? ?? ageRange;
      qualification = data['qualification'] as String? ?? qualification;
      referralSource = data['referralSource'] as String? ?? referralSource;
      hasCodedBefore = data['hasCodedBefore'] as String? ?? hasCodedBefore;
      pythonLevel = data['pythonLevel'] as String? ?? pythonLevel;
      learningStyle = data['learningStyle'] as String? ?? learningStyle;
      language = data['language'] as String? ?? language;
      final savedBuddy = data['buddyName'] as String?;
      buddyName =
          (savedBuddy == null ||
              savedBuddy == 'Pixel' ||
              savedBuddy == 'Supernova AI' ||
              savedBuddy == 'Supernova')
          ? 'Python Coach'
          : savedBuddy;
      tutorInstructions = data['tutorInstructions'] as String? ?? '';
      selectedStage4Track = data['selectedStage4Track'] as String? ?? 'web';
      quickReviewTasks.addAll(
        (data['quickReviewTasks'] as List? ?? []).cast<String>(),
      );
      adaptation.difficulty =
          data['difficulty'] as int? ?? adaptation.difficulty;
      adaptation.correctStreak = data['correctStreak'] as int? ?? 0;
      adaptation.wrongStreak = data['wrongStreak'] as int? ?? 0;
      final rawAttempts = data['topicAttempts'] as Map? ?? {};
      adaptation.topicAttempts.addAll(
        rawAttempts.map(
          (key, value) => MapEntry(key.toString(), (value as List).cast<int>()),
        ),
      );
      adaptation.revisionQueue.addAll(
        (data['revisionQueue'] as List? ?? []).cast<String>(),
      );
      xp = data['xp'] as int? ?? 0;
      streak = data['streak'] as int? ?? 0;
      selectedLesson = data['selectedLesson'] as int? ?? 0;
      lastActivityDay = data['lastActivityDay'] as String?;
      streakFreezeWeek = data['streakFreezeWeek'] as String?;
      completed.addAll((data['completed'] as List? ?? []).cast<String>());
      completedSubTopics.addAll(
        (data['completedSubTopics'] as List? ?? []).cast<String>(),
      );
      readLessons.addAll((data['readLessons'] as List? ?? []).cast<String>());
      attemptedPracticals.addAll(
        (data['attemptedPracticals'] as List? ?? []).cast<String>(),
      );
      answeredPracticalQuestions.addAll(
        (data['answeredPracticalQuestions'] as List? ?? []).cast<String>(),
      );
      passedPracticalQuestions.addAll(
        (data['passedPracticalQuestions'] as List? ?? []).cast<String>(),
      );
      completedExercises.addAll(
        (data['completedExercises'] as List? ?? []).cast<String>(),
      );
      completedProjects.addAll(
        (data['completedProjects'] as List? ?? []).cast<String>(),
      );
      seenReviews.addAll((data['seenReviews'] as List? ?? []).cast<String>());
      final rawFailures = data['failures'] as Map? ?? {};
      failures.addAll(
        rawFailures.map((key, value) => MapEntry(key.toString(), value as int)),
      );
    } catch (_) {
      // A damaged local save starts fresh rather than blocking the learner.
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      jsonEncode({
        'onboarded': onboarded,
        'username': username,
        'themeMode': themeMode.name,
        'goal': goal,
        'dailyTime': dailyTime,
        'experience': experience,
        'ageRange': ageRange,
        'qualification': qualification,
        'referralSource': referralSource,
        'hasCodedBefore': hasCodedBefore,
        'pythonLevel': pythonLevel,
        'learningStyle': learningStyle,
        'language': language,
        'buddyName': buddyName,
        'tutorInstructions': tutorInstructions,
        'selectedStage4Track': selectedStage4Track,
        'quickReviewTasks': quickReviewTasks.toList(),
        'difficulty': adaptation.difficulty,
        'correctStreak': adaptation.correctStreak,
        'wrongStreak': adaptation.wrongStreak,
        'topicAttempts': adaptation.topicAttempts,
        'revisionQueue': adaptation.revisionQueue.toList(),
        'xp': xp,
        'streak': streak,
        'selectedLesson': selectedLesson,
        'lastActivityDay': lastActivityDay,
        'streakFreezeWeek': streakFreezeWeek,
        'completed': completed.toList(),
        'completedSubTopics': completedSubTopics.toList(),
        'readLessons': readLessons.toList(),
        'attemptedPracticals': attemptedPracticals.toList(),
        'answeredPracticalQuestions': answeredPracticalQuestions.toList(),
        'passedPracticalQuestions': passedPracticalQuestions.toList(),
        'completedExercises': completedExercises.toList(),
        'completedProjects': completedProjects.toList(),
        'seenReviews': seenReviews.toList(),
        'failures': failures,
      }),
    );
  }

  Future<void> finishOnboarding() async {
    onboarded = true;
    await save();
  }

  void _recordLearningDay() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayKey =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    if (lastActivityDay == todayKey) return;
    if (lastActivityDay != null) {
      final previous = DateTime.tryParse(lastActivityDay!);
      if (previous != null) {
        final gap = today.difference(previous).inDays;
        if (gap == 1) {
          streak++;
        } else if (gap == 2 && streakFreezeWeek != _weekKey(today)) {
          // Spend the weekly freeze automatically to cover one missed day.
          streakFreezeWeek = _weekKey(today);
        } else {
          streak = 1;
        }
      } else {
        streak = 1;
      }
    } else {
      streak = 1;
    }
    lastActivityDay = todayKey;
  }

  String _weekKey(DateTime day) {
    final monday = day.subtract(Duration(days: day.weekday - 1));
    return '${monday.year}-${monday.month}-${monday.day}';
  }

  Future<void> completeLesson(int index) async {
    final allT = activeContentPack?.tasks ?? const <ContentTask>[];
    final id = (allT.isNotEmpty && index >= 0 && index < allT.length)
        ? allT[index].id
        : (index >= 0 && index < lessons.length ? lessons[index].id : 'L1-01');
    readLessons.add(id);
    _syncTaskCompletion(id);
    _recordLearningDay();
    await save();
  }

  Future<bool> completeSubTopic(String subTopicId) async {
    final newlyDone = completedSubTopics.add(subTopicId);
    if (newlyDone) {
      xp += 2;
      _recordLearningDay();
      await save();
      notifyListeners();
    }
    return newlyDone;
  }

  /// Marks the entire W3Schools chapter complete, unlocking post-topic Q&A
  /// (or completing the task outright when [task.hasQna] is false).
  Future<void> completeTopicChapter(ContentTask task) async {
    final newlyRead = readLessons.add(task.id);
    for (final sub in task.subTopics) {
      completedSubTopics.add(sub.id);
    }
    if (!task.hasQna && completed.add(task.id)) {
      final allT = activeContentPack?.tasks ?? const <ContentTask>[];
      final idx = allT.indexWhere((t) => t.id == task.id);
      if (idx >= selectedLesson && idx >= 0 && idx < allT.length - 1) {
        selectedLesson = idx + 1;
      }
      xp += 20;
    } else if (newlyRead) {
      xp += 15;
    }
    _syncTaskCompletion(task.id);
    _recordLearningDay();
    await save();
    notifyListeners();
  }

  static const _stage1Ids = [
    'L1-01', 'L1-02', 'L1-03', 'L1-04', 'L1-05', 'L1-06', 'L1-07', 'L1-08',
  ];
  static const _stage2Ids = [
    'L2-01', 'L2-02', 'L2-03', 'L2-04', 'L2-05',
  ];

  /// Configures skipped prior modules and starting topic from Python knowledge.
  void applyKnowledgeSeed(String level) {
    pythonLevel = level;
    adaptation.difficulty = PersonalizationEngine.startingDifficulty(level);

    // Clear previously auto-seeded review items if switching levels down.
    for (final prev in quickReviewTasks) {
      completed.remove(prev);
      completedProjects.remove(prev);
    }
    quickReviewTasks.clear();

    if (level == 'Advanced') {
      final reviewIds = [..._stage1Ids, ..._stage2Ids];
      quickReviewTasks.addAll(reviewIds);
      completed.addAll(reviewIds);
      completedProjects.addAll(reviewIds);
      selectedLesson = 13; // Stage 3 Topic 14
    } else if (level == 'Intermediate') {
      quickReviewTasks.addAll(_stage1Ids);
      completed.addAll(_stage1Ids);
      completedProjects.addAll(_stage1Ids);
      selectedLesson = 8; // Stage 2 Topic 9
    } else {
      selectedLesson = 0;
    }
  }

  Future<void> completeProject(String projectId, {ContentTask? task}) async {
    final newlyDone = completedProjects.add(projectId);
    if (newlyDone) {
      xp += 25;
    }
    if (task != null) {
      readLessons.add(task.id);
      for (final sub in task.subTopics) {
        completedSubTopics.add(sub.id);
      }
      if (!task.hasQna && completed.add(task.id)) {
        xp += 15;
      }
      final allT = activeContentPack?.tasks ?? const <ContentTask>[];
      final idx = allT.indexWhere((t) => t.id == task.id);
      if (idx >= selectedLesson && idx >= 0 && idx < allT.length - 1) {
        selectedLesson = idx + 1;
      }
    }
    _recordLearningDay();
    await save();
    notifyListeners();
  }

  Future<void> applySkillProfile({
    String? newLevel,
    String? newLearningStyle,
    String? newGoal,
    String? newHasCodedBefore,
  }) async {
    if (newLevel != null) {
      applyKnowledgeSeed(newLevel);
    }
    if (newLearningStyle != null) {
      learningStyle = newLearningStyle;
    }
    if (newGoal != null) {
      goal = newGoal;
      selectedStage4Track =
          PersonalizationEngine.defaultStage4TrackForGoal(newGoal);
    }
    if (newHasCodedBefore != null) {
      hasCodedBefore = newHasCodedBefore;
    }
    await save();
    notifyListeners();
  }

  void _syncTaskCompletion(String id) {
    final allT = activeContentPack?.tasks ?? const <ContentTask>[];
    final index = allT.isNotEmpty
        ? allT.indexWhere((task) => task.id == id)
        : lessons.indexWhere((lesson) => lesson.id == id);
    if (index < 0) return;
    final canComplete = PersonalizationEngine.taskComplete(
      lessonRead: readLessons.contains(id),
      practicalsAttempted: attemptedPracticals.contains(id),
      topicMastery: masteryFor(id),
    );
    if (canComplete && completed.add(id)) {
      xp += 20;
      final maxLen = allT.isNotEmpty ? allT.length : lessons.length;
      if (index >= selectedLesson && index < maxLen - 1) {
        selectedLesson = index + 1;
      }
    }
  }

  Future<void> recordFailure(String id) async {
    failures[id] = (failures[id] ?? 0) + 1;
    final topicId = id.replaceAll('-EX', '');
    attemptedPracticals.add(topicId);
    PersonalizationEngine.recordAnswer(
      adaptation,
      topicId: topicId,
      correct: false,
    );
    _syncTaskCompletion(topicId);
    await save();
  }

  Future<void> recordPracticalResult({
    required String taskId,
    required String questionId,
    required List<String> taskQuestionIds,
    required bool correct,
  }) async {
    answeredPracticalQuestions.add(questionId);
    if (correct && passedPracticalQuestions.add(questionId)) xp += 4;
    PersonalizationEngine.recordAnswer(
      adaptation,
      topicId: taskId,
      correct: correct,
    );
    if (taskQuestionIds.every(answeredPracticalQuestions.contains)) {
      attemptedPracticals.add(taskId);
    }
    // When all questions in the practical are passed, unlock the next task
    if (taskQuestionIds.isNotEmpty &&
        taskQuestionIds.every(passedPracticalQuestions.contains)) {
      readLessons.add(taskId);
      if (completed.add(taskId)) {
        xp += 20;
        final allT = activeContentPack?.tasks ?? const <ContentTask>[];
        final curIdx = allT.indexWhere((t) => t.id == taskId);
        if (curIdx >= 0 && curIdx < allT.length - 1) {
          selectedLesson = curIdx + 1;
        }
      }
    }
    _syncTaskCompletion(taskId);
    _recordLearningDay();
    await save();
  }

  Future<void> awardExercise(String id, {int hintCount = 0}) async {
    if (completedExercises.add(id)) {
      xp += (6 * (1 - .25 * hintCount.clamp(0, 3))).round().clamp(2, 6);
      final topicId = id.replaceAll('-EX', '');
      attemptedPracticals.add(topicId);
      PersonalizationEngine.recordAnswer(
        adaptation,
        topicId: topicId,
        correct: true,
      );
      _syncTaskCompletion(topicId);
    }
    _recordLearningDay();
    await save();
  }

  Future<void> completeReview(String id) async {
    if (seenReviews.add(id)) xp += 5;
    _recordLearningDay();
    await save();
  }
}

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, required this.learner, required this.onDone});
  final LearnerState learner;
  final VoidCallback onDone;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  int step = 0;
  late final TextEditingController nameController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(
      text: widget.learner.username == 'friend' ? '' : widget.learner.username,
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        decoration: BoxDecoration(
          gradient: step == 0
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF8AAEFF),
                    Color(0xFF6D83F4),
                    Color(0xFF7773E9),
                  ],
                )
              : LinearGradient(
                  colors: context.isDarkMode
                      ? const [Color(0xFF13152C), Color(0xFF1A1D36)]
                      : const [Color(0xFFF7F8FE), Color(0xFFEEF1FC)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
        ),
        child: SafeArea(child: step == 0 ? _welcome() : _setupPage()),
      ),
    );
  }

  Widget _welcome() => Padding(
    padding: const EdgeInsets.fromLTRB(24, 20, 24, 18),
    child: Column(
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: context.appSurface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Image.asset(
                'assets/branding/easy-python-wordmark.png',
                width: 148,
                height: 42,
                fit: BoxFit.contain,
                semanticLabel: 'Easy Python',
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .17),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.wifi_off_rounded, color: Colors.white, size: 14),
                  SizedBox(width: 5),
                  Text(
                    'Learn anywhere',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Spacer(flex: 2),
        const _LearningIllustration(),
        const Spacer(flex: 2),
        const Text(
          'Learn Python,\none small win at a time',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 30,
            height: 1.12,
            fontWeight: FontWeight.w900,
            letterSpacing: -.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Short lessons, hands-on practice, and a path that grows with you.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: .88),
            fontSize: 15,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: coral,
              foregroundColor: Colors.white,
              elevation: 5,
              shadowColor: coral.withValues(alpha: .4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            onPressed: () => setState(() => step = 1),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Start learning',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 19),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'No account needed  ·  Your progress stays on this device',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: .78),
            fontSize: 11,
          ),
        ),
      ],
    ),
  );

  Widget _setupPage() {
    final learner = widget.learner;
    final pageTitle = switch (step) {
      1 => 'About you',
      2 => 'Your Python background',
      3 => 'Build your routine',
      _ => 'Your learning plan',
    };
    final pageHint = switch (step) {
      1 =>
        'A few details help your Python coach tailor the learning experience.',
      2 => 'We will start at a level that feels right for you.',
      3 => 'Choose a pace and style that fit your day.',
      _ => 'A simple path shaped around your time and experience.',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton.filledTonal(
                onPressed: () => setState(() => step = step - 1),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const Spacer(),
              Text('$step/3', style: TextStyle(color: context.appMuted)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            pageTitle,
            style: TextStyle(
              fontSize: 29,
              fontWeight: FontWeight.w900,
              color: context.appText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            pageHint,
            style: TextStyle(
              color: context.appMuted,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView(
              children: [
                if (step == 1) ...[
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 24,
                    decoration: InputDecoration(
                      labelText: 'What should we call you?',
                      hintText: 'Your first name or nickname',
                      prefixIcon: const Icon(Icons.waving_hand_rounded),
                      filled: true,
                      fillColor: context.appSurface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: context.appBorder),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ChoiceGroup(
                    title: 'Your age range',
                    options: const ['Under 18', '18–24', '25–34', '35+'],
                    value: learner.ageRange,
                    onSelect: (v) => setState(() => learner.ageRange = v),
                  ),
                  const SizedBox(height: 18),
                  _ChoiceGroup(
                    title: 'Qualification',
                    options: const [
                      'School',
                      'Undergraduate',
                      'Graduate',
                      'Other',
                    ],
                    value: learner.qualification,
                    onSelect: (v) => setState(() => learner.qualification = v),
                  ),
                  const SizedBox(height: 18),
                  _ChoiceGroup(
                    title: 'How did you hear about us?',
                    options: const [
                      'Search',
                      'Social media',
                      'Friend',
                      'Other',
                    ],
                    value: learner.referralSource,
                    onSelect: (v) => setState(() => learner.referralSource = v),
                  ),
                ],
                if (step == 2) ...[
                  _ChoiceGroup(
                    title: 'Have you coded before?',
                    options: const ['Yes', 'No'],
                    value: learner.hasCodedBefore,
                    onSelect: (v) => setState(() => learner.hasCodedBefore = v),
                  ),
                  const SizedBox(height: 18),
                  _ChoiceGroup(
                    title: 'Your Python level',
                    options: const [
                      'New to Python',
                      'Beginner',
                      'Intermediate',
                      'Advanced',
                    ],
                    value: learner.pythonLevel,
                    onSelect: (v) => setState(() => learner.pythonLevel = v),
                  ),
                  const SizedBox(height: 18),
                  _ChoiceGroup(
                    title: 'What brings you here?',
                    options: const [
                      'Career',
                      'Automation',
                      'Data / AI',
                      'Just curious',
                    ],
                    value: learner.goal,
                    onSelect: (v) => setState(() => learner.goal = v),
                  ),
                ],
                if (step == 3) ...[
                  _ChoiceGroup(
                    title: 'Daily learning time',
                    options: const ['15 min', '30 min', '45 min', '60 min'],
                    value: learner.dailyTime,
                    onSelect: (v) => setState(() => learner.dailyTime = v),
                  ),
                  const SizedBox(height: 18),
                  _ChoiceGroup(
                    title: 'Learning style',
                    options: const ['Hands-on', 'Read first', 'Examples first'],
                    value: learner.learningStyle,
                    onSelect: (v) => setState(() => learner.learningStyle = v),
                  ),
                  const SizedBox(height: 18),
                  _ChoiceGroup(
                    title: 'Language',
                    options: const ['English', 'Malayalam'],
                    value: learner.language,
                    onSelect: (v) => setState(() => learner.language = v),
                  ),
                  const SizedBox(height: 18),
                  _ChoiceGroup(
                    title: 'Choose your tutor name',
                    options: const ['Python Coach', 'Nova', 'Byte'],
                    value: learner.buddyName,
                    onSelect: (v) => setState(() => learner.buddyName = v),
                  ),
                ],
                if (step == 4) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome, ${learner.username}!',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: context.appText,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Starting Stage: Stage ${learner.personalizedStartStageNumber} (${learner.pythonLevel})',
                            style: TextStyle(
                              color: context.appText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Format: Learn 1 topic → Build its project → Next topic',
                            style: TextStyle(color: context.appText),
                          ),
                          Text(
                            'Daily pace: ${learner.lessonsPerDay} step${learner.lessonsPerDay == 1 ? '' : 's'} (${learner.dailyTime})',
                            style: TextStyle(color: context.appText),
                          ),
                          Text(
                            'Focus Track: ${learner.goal}',
                            style: TextStyle(color: context.appText),
                          ),
                          Text(
                            'Estimated finish: ${learner.estimatedFinishDate.toLocal().toString().split(' ').first}',
                            style: TextStyle(color: context.appText),
                          ),
                          Text(
                            'Learning style: ${learner.learningStyle}',
                            style: TextStyle(color: context.appText),
                          ),
                          Text(
                            'Buddy: ${learner.buddyName}',
                            style: TextStyle(color: context.appText),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Your plan adjusts as you practice. You can change your daily time later.',
                            style: TextStyle(
                              height: 1.45,
                              color: context.appMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                /*
                const SizedBox(height: 18),
                _ChoiceGroup(
                  title: 'Daily time',
                  options: const ['15 min', '30 min', '45 min'],
                  value: learner.dailyTime,
                  onSelect: (v) => setState(() => learner.dailyTime = v),
                ),
                const SizedBox(height: 18),
                _ChoiceGroup(
                  title: 'Python experience',
                  options: const ['New', 'Some', 'Pro'],
                  value: learner.experience,
                  onSelect: (v) => setState(() => learner.experience = v),
                ),
                */
              ],
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton(
              onPressed: () {
                if (step < 4) {
                  if (step == 3) _prepareLearningPlan();
                  setState(() => step++);
                } else {
                  _finish();
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: coral,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(17),
                ),
              ),
              child: Text(
                step == 3
                    ? 'Build my plan'
                    : step == 4
                    ? 'Start learning'
                    : 'Continue',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _finish() async {
    await widget.learner.finishOnboarding();
    widget.onDone();
  }

  void _prepareLearningPlan() {
    final enteredName = nameController.text.trim();
    widget.learner.username = enteredName.isEmpty ? 'friend' : enteredName;
    widget.learner.selectedStage4Track =
        PersonalizationEngine.defaultStage4TrackForGoal(widget.learner.goal);
    widget.learner.applyKnowledgeSeed(widget.learner.pythonLevel);
  }
}

class _LearningIllustration extends StatelessWidget {
  const _LearningIllustration();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 290,
    height: 290,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 258,
          height: 258,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFFFD36A),
          ),
        ),
        Container(
          width: 218,
          height: 218,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: .3),
              width: 2,
            ),
          ),
        ),
        Container(
          width: 160,
          height: 142,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2C82D8), Color(0xFF1757A8)],
            ),
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [
              BoxShadow(
                color: Color(0x553157A7),
                blurRadius: 22,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: 12,
                child: Container(
                  width: 54,
                  height: 18,
                  decoration: BoxDecoration(
                    color: const Color(0xFF16477E),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const Icon(
                Icons.laptop_mac_rounded,
                color: Colors.white,
                size: 76,
              ),
              Positioned(
                bottom: 13,
                right: 15,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFFFD36A),
                  ),
                  child: const Center(
                    child: Text(
                      'Py',
                      style: TextStyle(
                        color: Color(0xFF234779),
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Positioned(
          top: 20,
          left: 30,
          child: _FloatBadge(
            icon: Icons.auto_stories_rounded,
            color: Color(0xFFFF8C76),
          ),
        ),
        const Positioned(
          top: 37,
          right: 22,
          child: _FloatBadge(
            icon: Icons.bolt_rounded,
            color: Color(0xFF766BF1),
          ),
        ),
        const Positioned(
          bottom: 26,
          left: 18,
          child: _FloatBadge(
            icon: Icons.code_rounded,
            color: Color(0xFF59C8AE),
          ),
        ),
        const Positioned(
          bottom: 38,
          right: 20,
          child: _FloatBadge(
            icon: Icons.star_rounded,
            color: Color(0xFFFFA94D),
          ),
        ),
      ],
    ),
  );
}

class _FloatBadge extends StatelessWidget {
  const _FloatBadge({required this.icon, required this.color});
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 52,
    height: 52,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      boxShadow: const [
        BoxShadow(
          color: Color(0x22334C85),
          blurRadius: 12,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Icon(icon, color: color, size: 27),
  );
}

class _ChoiceGroup extends StatelessWidget {
  const _ChoiceGroup({
    required this.title,
    required this.options,
    required this.value,
    required this.onSelect,
  });
  final String title;
  final List<String> options;
  final String value;
  final ValueChanged<String> onSelect;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w700, color: context.appText),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: options
            .map(
              (option) => ChoiceChip(
                label: Text(option),
                selected: value == option,
                onSelected: (_) => onSelect(option),
                selectedColor: context.isDarkMode
                    ? const Color(0xFF263A5E)
                    : const Color(0xFFDCEAF6),
                backgroundColor: context.isDarkMode
                    ? const Color(0xFF242844)
                    : Colors.white,
                labelStyle: TextStyle(
                  color: value == option
                      ? (context.isDarkMode ? const Color(0xFF90C2FF) : primary)
                      : context.appText,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: value == option
                        ? (context.isDarkMode
                              ? const Color(0xFF90C2FF)
                              : primary)
                        : context.appBorder,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    ],
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.learner, required this.onChanged});
  final LearnerState learner;
  final VoidCallback onChanged;
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        learner: widget.learner,
        onOpenLesson: openLesson,
        onAskTutor: openTutor,
        onTab: (i) => setState(() => tab = i),
        onChanged: refresh,
      ),
      PathScreen(
        learner: widget.learner,
        onOpenLesson: (idx) => openLesson(idx),
        onOpenSubTopic: (lessonIdx, subIdx) =>
            openLesson(lessonIdx, initialSubTopicIndex: subIdx),
        onAskTutor: (question) => openTutor(initialQuestion: question),
        onChanged: refresh,
      ),
      PythonIdeScreen(learnerName: widget.learner.name),
      PracticeScreen(
        learner: widget.learner,
        onChanged: refresh,
        onOpenSyllabus: () => setState(() => tab = 1),
      ),
      ProfileScreen(learner: widget.learner, onChanged: refresh),
    ];
    return Scaffold(
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded),
            label: 'Syllabus',
          ),
          NavigationDestination(
            icon: Icon(Icons.code_rounded),
            selectedIcon: Icon(Icons.code_rounded),
            label: 'IDE',
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            label: 'Practice',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  void refresh() => setState(() {});
  void openLesson(int index, {int initialSubTopicIndex = 0}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LessonScreen(
          learner: widget.learner,
          index: index,
          initialSubTopicIndex: initialSubTopicIndex,
          onChanged: refresh,
          onAskTutor: (question) =>
              openTutor(lessonIndex: index, initialQuestion: question),
        ),
      ),
    );
    refresh();
  }

  void openTutor({int? lessonIndex, String? initialQuestion}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TutorScreen(
          learner: widget.learner,
          lessonIndex:
              lessonIndex ??
              widget.learner.selectedLesson
                  .clamp(0, lessons.length - 1)
                  .toInt(),
          initialQuestion: initialQuestion,
        ),
      ),
    );
  }
}

class _PathModule {
  const _PathModule({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tint,
    required this.start,
    required this.end,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final int start;
  final int end;
  List<int> get indexes => List.generate(end - start + 1, (i) => start + i);
  int completedCount(LearnerState learner) =>
      indexes.where((i) => learner.completed.contains(lessons[i].id)).length;
}

const _pathModules = <_PathModule>[
  _PathModule(
    title: 'Getting started',
    subtitle: 'Your first Python steps',
    icon: Icons.rocket_launch_rounded,
    tint: Color(0xFFFA9A74),
    start: 0,
    end: 2,
  ),
  _PathModule(
    title: 'Variables & data',
    subtitle: 'Give information a name',
    icon: Icons.inventory_2_rounded,
    tint: Color(0xFF55C6B1),
    start: 3,
    end: 6,
  ),
  _PathModule(
    title: 'Decisions',
    subtitle: 'Teach code to choose',
    icon: Icons.alt_route_rounded,
    tint: Color(0xFF8379EE),
    start: 7,
    end: 10,
  ),
  _PathModule(
    title: 'Loops',
    subtitle: 'Repeat useful actions',
    icon: Icons.loop_rounded,
    tint: Color(0xFFF2B942),
    start: 11,
    end: 15,
  ),
];

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.learner,
    required this.onOpenLesson,
    required this.onAskTutor,
    required this.onTab,
    required this.onChanged,
  });
  final LearnerState learner;
  final ValueChanged<int> onOpenLesson;
  final VoidCallback onAskTutor;
  final ValueChanged<int> onTab;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final current = learner.selectedLesson.clamp(0, lessons.length - 1).toInt();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HELLO, PYTHON LEARNER',
                      style: TextStyle(
                        color: context.appMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Find your next win',
                      style: TextStyle(
                        color: context.appText,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.5,
                      ),
                    ),
                  ],
                ),
              ),
              _RoundAction(
                icon: Icons.search_rounded,
                label: 'Search lessons',
                onTap: () => _showLessonSearch(context),
              ),
              const SizedBox(width: 9),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: context.isDarkMode
                      ? const Color(0xFF45352C)
                      : const Color(0xFFFFF0E8),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: streakColor,
                      size: 19,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${learner.streak}',
                      style: TextStyle(
                        color: context.appText,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _ContinueBanner(
            lesson: lessons[current],
            current: current,
            completed: learner.completed.length,
            onTap: () => onOpenLesson(current),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              const Expanded(child: _SectionLabel('Explore your path')),
              TextButton(
                onPressed: () => onTab(1),
                child: const Text('View all'),
              ),
            ],
          ),
          const SizedBox(height: 5),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _pathModules.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: .91,
            ),
            itemBuilder: (context, index) {
              final module = _pathModules[index];
              return _CourseTile(
                module: module,
                learner: learner,
                onTap: () => _openModule(context, module),
              );
            },
          ),
          const SizedBox(height: 16),
          // Dedicated Python IDE Card
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onTab(2),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: context.isDarkMode
                        ? const [Color(0xFF1E2838), Color(0xFF161F2E)]
                        : const [Color(0xFFEBF5FF), Color(0xFFFFFFFF)],
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 45,
                      height: 45,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.blue, AppColors.violet],
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.code_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'Dedicated Python IDE',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: context.appText,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.blue.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'OFFLINE',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.blue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Write, run & debug scripts in the Python IDE',
                            style: TextStyle(
                              fontSize: 12,
                              color: context.appMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_rounded, color: primary),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Python teaching mode card
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onAskTutor,
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: context.isDarkMode
                        ? const [Color(0xFF282641), Color(0xFF20233F)]
                        : const [Color(0xFFF1F0FF), Color(0xFFFFFFFF)],
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 45,
                      height: 45,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF8174EF), Color(0xFFFFA23A)],
                        ),
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: context.isDarkMode
                                ? Colors.transparent
                                : const Color(0x160F2860),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your Python Learning Path',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: context.appText,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Instant answers, error debugging & study tips',
                            style: TextStyle(
                              fontSize: 12,
                              color: context.appMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_rounded, color: primary),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              onTap: () => onTab(3),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 5,
              ),
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: context.isDarkMode
                      ? const Color(0xFF3E3320)
                      : const Color(0xFFFFF2D7),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: context.isDarkMode
                      ? const Color(0xFFFFD36A)
                      : const Color(0xFFE8A529),
                ),
              ),
              title: Text(
                learner.dueReviews == 0
                    ? 'You’re all caught up'
                    : '${learner.dueReviews} quick reviews',
                style: TextStyle(
                  color: context.appText,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: const Text('A few minutes to keep your skills fresh'),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: context.appMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openModule(BuildContext context, _PathModule module) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _ModuleDetailScreen(
          module: module,
          learner: learner,
          onOpenLesson: onOpenLesson,
        ),
      ),
    );
  }

  void _showLessonSearch(BuildContext context) {
    showSearch<int?>(
      context: context,
      delegate: _LessonSearchDelegate(onOpenLesson: onOpenLesson),
    );
  }
}

class _ContinueBanner extends StatelessWidget {
  const _ContinueBanner({
    required this.lesson,
    required this.current,
    required this.completed,
    required this.onTap,
  });
  final Lesson lesson;
  final int current;
  final int completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    height: 204,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF86A8FF), Color(0xFF607FEA), Color(0xFF7E76E8)],
      ),
      borderRadius: BorderRadius.circular(25),
      boxShadow: const [
        BoxShadow(
          color: Color(0x332F54B5),
          blurRadius: 18,
          offset: Offset(0, 9),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          right: -22,
          top: -24,
          child: Container(
            width: 175,
            height: 175,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .12),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Positioned(
          right: 14,
          bottom: -53,
          child: Container(
            width: 190,
            height: 190,
            decoration: BoxDecoration(
              color: const Color(0xFFFFD36A).withValues(alpha: .25),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Positioned(
          right: 30,
          top: 32,
          child: Transform.rotate(
            angle: -.12,
            child: Container(
              width: 110,
              height: 104,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(
                Icons.laptop_mac_rounded,
                size: 72,
                color: Colors.white,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 115, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'YOUR NEXT STEP',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Keep your\nPython journey going',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${lesson.title}  ·  ${lesson.minutes} min',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .87),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  SizedBox(
                    height: 36,
                    child: FilledButton(
                      onPressed: onTap,
                      style: FilledButton.styleFrom(
                        backgroundColor: coral,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Continue',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.arrow_forward_rounded, size: 14),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '$completed / 16 lessons',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .86),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: context.appSurface,
    shape: CircleBorder(side: BorderSide(color: context.appBorder)),
    elevation: context.isDarkMode ? 0 : 2,
    shadowColor: context.isDarkMode
        ? Colors.transparent
        : const Color(0x1C26395F),
    child: IconButton(
      tooltip: label,
      onPressed: onTap,
      icon: Icon(icon, color: primary),
    ),
  );
}

class _CourseTile extends StatelessWidget {
  const _CourseTile({
    required this.module,
    required this.learner,
    required this.onTap,
  });
  final _PathModule module;
  final LearnerState learner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = module.completedCount(learner);
    final total = module.end - module.start + 1;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 13, 13, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: module.tint.withValues(alpha: .17),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(module.icon, color: module.tint, size: 31),
                  ),
                  const Spacer(),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: context.appSubtle,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      done == total
                          ? Icons.check_rounded
                          : Icons.arrow_outward_rounded,
                      color: done == total ? success : context.appMuted,
                      size: 16,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                module.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.appText,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '$total bite-size lessons',
                style: TextStyle(color: context.appMuted, fontSize: 10),
              ),
              const SizedBox(height: 9),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: done / total,
                  minHeight: 5,
                  color: module.tint,
                  backgroundColor: context.appSubtle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModuleDetailScreen extends StatelessWidget {
  const _ModuleDetailScreen({
    required this.module,
    required this.learner,
    required this.onOpenLesson,
  });
  final _PathModule module;
  final LearnerState learner;
  final ValueChanged<int> onOpenLesson;

  @override
  Widget build(BuildContext context) {
    final done = module.completedCount(learner);
    final total = module.end - module.start + 1;
    return Scaffold(
      appBar: AppBar(title: const Text('Course details')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 110),
        children: [
          Container(
            height: 205,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  module.tint.withValues(alpha: .92),
                  const Color(0xFF6C82EA),
                ],
              ),
              borderRadius: BorderRadius.circular(27),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -10,
                  top: -18,
                  child: Container(
                    width: 155,
                    height: 155,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .15),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  right: 23,
                  top: 35,
                  child: Icon(
                    module.icon,
                    size: 105,
                    color: Colors.white.withValues(alpha: .92),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'FOUNDATIONS  ·  ${module.end - module.start + 1} LESSONS',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: .8,
                          ),
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: 180,
                        child: Text(
                          module.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            height: 1.05,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: 185,
                        child: Text(
                          module.subtitle,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .9),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(child: _SectionLabel('Course outline')),
              Text(
                '$done / $total done',
                style: TextStyle(
                  color: context.appMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                for (final index in module.indexes)
                  _OutlineLessonRow(
                    index: index,
                    completed: learner.completed.contains(lessons[index].id),
                    onTap: () => onOpenLesson(index),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
          child: SizedBox(
            height: 54,
            child: FilledButton.icon(
              onPressed: () => onOpenLesson(
                module.indexes.firstWhere(
                  (i) => !learner.completed.contains(lessons[i].id),
                  orElse: () => module.start,
                ),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                done == total ? 'Review this course' : 'Start course',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(17),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OutlineLessonRow extends StatelessWidget {
  const _OutlineLessonRow({
    required this.index,
    required this.completed,
    required this.onTap,
  });
  final int index;
  final bool completed;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
    leading: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: completed
            ? (context.isDarkMode
                  ? const Color(0xFF183B30)
                  : const Color(0xFFE2F6EF))
            : (context.isDarkMode
                  ? const Color(0xFF252945)
                  : const Color(0xFFF0F2FC)),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(
        completed ? Icons.check_rounded : Icons.play_arrow_rounded,
        color: completed ? success : primary,
        size: 21,
      ),
    ),
    title: Text(
      lessons[index].title,
      style: TextStyle(
        color: context.appText,
        fontWeight: FontWeight.w800,
        fontSize: 13,
      ),
    ),
    subtitle: Text(
      '${lessons[index].minutes} min  ·  Lesson ${index + 1}',
      style: TextStyle(color: context.appMuted, fontSize: 11),
    ),
    trailing: Icon(Icons.chevron_right_rounded, color: context.appMuted),
  );
}

class _LessonSearchDelegate extends SearchDelegate<int?> {
  _LessonSearchDelegate({required this.onOpenLesson});
  final ValueChanged<int> onOpenLesson;

  @override
  String get searchFieldLabel => 'Search Python lessons';
  @override
  ThemeData appBarTheme(BuildContext context) {
    final theme = Theme.of(context);
    return theme.copyWith(
      appBarTheme: theme.appBarTheme.copyWith(
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: theme.colorScheme.onSurface,
      ),
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        hintStyle: TextStyle(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) => [
    IconButton(
      onPressed: () => query = '',
      icon: const Icon(Icons.clear_rounded),
    ),
  ];
  @override
  Widget? buildLeading(BuildContext context) => IconButton(
    onPressed: () => close(context, null),
    icon: const Icon(Icons.arrow_back_rounded),
  );
  @override
  Widget buildResults(BuildContext context) => _results(context);
  @override
  Widget buildSuggestions(BuildContext context) => _results(context);

  Widget _results(BuildContext context) {
    final found = <int>[];
    for (var i = 0; i < lessons.length; i++) {
      if (lessons[i].title.toLowerCase().contains(query.toLowerCase()) ||
          lessons[i].module.toLowerCase().contains(query.toLowerCase())) {
        found.add(i);
      }
    }
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        for (final i in found)
          Card(
            child: _OutlineLessonRow(
              index: i,
              completed: false,
              onTap: () {
                close(context, i);
                onOpenLesson(i);
              },
            ),
          ),
        if (found.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No matching lessons yet. Try “loops” or “variables”.'),
          ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w800,
      color: context.appText,
    ),
  );
}

class PathScreen extends StatefulWidget {
  const PathScreen({
    super.key,
    required this.learner,
    required this.onOpenLesson,
    this.onOpenSubTopic,
    this.onAskTutor,
    this.onChanged,
  });
  final LearnerState learner;
  final ValueChanged<int> onOpenLesson;
  final void Function(int lessonIndex, int subTopicIndex)? onOpenSubTopic;
  final ValueChanged<String>? onAskTutor;
  final VoidCallback? onChanged;

  @override
  State<PathScreen> createState() => _PathScreenState();
}

class _PathScreenState extends State<PathScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showAllCatalog = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _pulseAnimation = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _openTopic(int lessonIdx, {int subTopicIdx = 0}) {
    if (widget.onOpenSubTopic != null) {
      widget.onOpenSubTopic!(lessonIdx, subTopicIdx);
    } else {
      widget.onOpenLesson(lessonIdx);
    }
  }

  Future<void> _openProject({
    required String projectId,
    required Map<String, dynamic> projectData,
    ContentTask? parentTask,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProjectWorkspaceScreen(
          learner: widget.learner,
          projectId: projectId,
          projectData: projectData,
          parentTask: parentTask,
          onAskTutor: widget.onAskTutor,
          onChanged: () {
            widget.onChanged?.call();
            if (mounted) setState(() {});
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  void _showSkillProfileSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        String level = widget.learner.pythonLevel;
        String style = widget.learner.learningStyle;
        String goal = widget.learner.goal;

        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: context.appBorder,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Customize Course Outline',
                      style: TextStyle(
                        color: context.appText,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tailors your starting stage, skipped basics, and specialization track based on your Python knowledge.',
                      style: TextStyle(color: context.appMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Python Knowledge Level',
                      style: TextStyle(
                        color: context.appText,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final opt in [
                          'New to Python',
                          'Beginner',
                          'Intermediate',
                          'Advanced',
                        ])
                          ChoiceChip(
                            label: Text(opt),
                            selected: level == opt,
                            selectedColor: success.withValues(alpha: 0.2),
                            onSelected: (_) => setModalState(() => level = opt),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Preferred Teaching Flow',
                      style: TextStyle(
                        color: context.appText,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final opt in [
                          'Read first',
                          'Examples first',
                          'Hands-on',
                        ])
                          ChoiceChip(
                            label: Text(opt),
                            selected: style == opt,
                            selectedColor: primary.withValues(alpha: 0.2),
                            onSelected: (_) => setModalState(() => style = opt),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Learning Goal',
                      style: TextStyle(
                        color: context.appText,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final opt in [
                          'Career',
                          'Automation',
                          'Data / AI',
                          'Just curious',
                        ])
                          ChoiceChip(
                            label: Text(opt),
                            selected: goal == opt,
                            selectedColor: accent.withValues(alpha: 0.2),
                            onSelected: (_) => setModalState(() => goal = opt),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () async {
                          await widget.learner.applySkillProfile(
                            newLevel: level,
                            newLearningStyle: style,
                            newGoal: goal,
                          );
                          if (!mounted) return;
                          setState(() {
                            _showAllCatalog = false;
                          });
                          widget.onChanged?.call();
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: success,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Update My Learning Path',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  bool _taskHasProject(ContentTask t) =>
      (t.project['title'] as String? ?? '').trim().isNotEmpty;

  /// Finds the next sequential step in Learn -> Project -> Learn -> Project order.
  ({ContentTask task, int globalIndex, bool isProjectStep})? _nextSequentialStep(
    List<CourseStage> visibleStages,
    List<ContentTask> allTasks,
  ) {
    final visibleTasks = [for (final s in visibleStages) ...s.tasks];
    for (final task in visibleTasks) {
      final globalIdx = allTasks.indexWhere((t) => t.id == task.id);
      final topicDone = widget.learner.isTopicFinished(task);
      final projDone = widget.learner.completedProjects.contains(task.id);
      if (!topicDone) {
        return (task: task, globalIndex: globalIdx, isProjectStep: false);
      }
      if (!projDone && _taskHasProject(task)) {
        return (task: task, globalIndex: globalIdx, isProjectStep: true);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final allStages = activeContentPack?.stages ?? const <CourseStage>[];
    final allTasks = activeContentPack?.tasks ?? const <ContentTask>[];
    final visibleStages = widget.learner.customizedStages(
      allStages,
      includeEarlier: _showAllCatalog,
    );
    final visibleTasks = [for (final s in visibleStages) ...s.tasks];

    final doneTopics =
        visibleTasks.where((t) => widget.learner.isTopicFinished(t)).length;
    final totalProjCount = visibleTasks.where(_taskHasProject).length;
    final doneProjCount = visibleTasks
        .where(
          (t) =>
              _taskHasProject(t) &&
              widget.learner.completedProjects.contains(t.id),
        )
        .length;
    final totalSteps = visibleTasks.length + totalProjCount;
    final doneSteps = doneTopics + doneProjCount;
    final pathProgress =
        totalSteps > 0 ? (doneSteps / totalSteps).clamp(0.0, 1.0) : 0.0;

    final nextStep = _nextSequentialStep(visibleStages, allTasks);
    final skippedCount = allStages.length -
        widget.learner.customizedStages(allStages, includeEarlier: false).length;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 40),
        children: [
          _buildHeader(context, visibleTasks.length, totalProjCount),
          const SizedBox(height: 12),

          _buildPersonalizedBanner(
            context,
            skippedCount: skippedCount,
            doneTopics: doneTopics,
            totalTopics: visibleTasks.length,
            doneProjects: doneProjCount,
            totalProjects: totalProjCount,
            progress: pathProgress,
          ),
          const SizedBox(height: 14),

          if (nextStep != null) ...[
            _buildNextStepHeroCard(context, nextStep),
            const SizedBox(height: 14),
          ],

          _buildSearchBar(context),
          const SizedBox(height: 16),

          if (_searchQuery.trim().isNotEmpty)
            _buildSearchResults(context, visibleTasks, allTasks)
          else ...[
            for (final stage in visibleStages)
              _buildStageTimeline(context, stage, allTasks),
          ],
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, int topicCount, int projectCount) {
    final l = widget.learner;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your Course Outline',
                style: TextStyle(
                  color: context.appText,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$topicCount topics · $projectCount hands-on projects · Step by step',
                style: TextStyle(color: context.appMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: _showSkillProfileSheet,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: context.appSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: context.appBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.pythonLevel,
                  style: TextStyle(
                    color: context.appText,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.tune_rounded, size: 15, color: context.appMuted),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPersonalizedBanner(
    BuildContext context, {
    required int skippedCount,
    required int doneTopics,
    required int totalTopics,
    required int doneProjects,
    required int totalProjects,
    required double progress,
  }) {
    final l = widget.learner;
    final levelNote = switch (l.pythonLevel) {
      'Intermediate' =>
        'Starts at Stage 2 because you already know Python fundamentals.',
      'Advanced' =>
        'Fast-tracked to Stage 3 & Stage 4 mastery for your ${l.goal} goal.',
      _ =>
        'Starts from Python basics step by step, building a project after each topic.',
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: success.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  'TAILORED · ${l.pythonLevel.toUpperCase()}',
                  style: const TextStyle(
                    color: success,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '· ${l.goal} · ${l.dailyTime}/day',
                style: TextStyle(
                  color: context.appMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            levelNote,
            style: TextStyle(
              color: context.appText,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    color: success,
                    backgroundColor: context.appSubtle,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$doneTopics/$totalTopics topics · $doneProjects/$totalProjects projects',
                style: TextStyle(
                  color: context.appMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (skippedCount > 0) ...[
            const SizedBox(height: 10),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _showAllCatalog = !_showAllCatalog),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _showAllCatalog
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 15,
                      color: primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _showAllCatalog
                          ? 'Hide skipped earlier stages (Back to custom path)'
                          : 'Include $skippedCount skipped foundation stage${skippedCount > 1 ? 's' : ''} for refresher',
                      style: const TextStyle(
                        color: primary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNextStepHeroCard(
    BuildContext context,
    ({ContentTask task, int globalIndex, bool isProjectStep}) nextStep,
  ) {
    final isProj = nextStep.isProjectStep;
    final task = nextStep.task;
    final badgeColor = isProj ? accent : success;
    final projectTitle = task.project['title'] as String? ?? '${task.title} Project';
    final projectDesc = task.project['scenario'] as String? ?? task.overview;

    return Container(
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: badgeColor.withValues(alpha: 0.45), width: 1.4),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, _) => Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: badgeColor,
                    boxShadow: [
                      BoxShadow(
                        color: badgeColor.withValues(
                          alpha: 0.55 * _pulseAnimation.value,
                        ),
                        blurRadius: 5 * _pulseAnimation.value,
                        spreadRadius: 1.2 * _pulseAnimation.value,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                isProj ? 'NEXT STEP · BUILD PROJECT' : 'NEXT STEP · LEARN TOPIC',
                style: TextStyle(
                  color: badgeColor,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.8,
                ),
              ),
              const Spacer(),
              Text(
                '${widget.learner.streak}d · ${widget.learner.xp} XP',
                style: TextStyle(
                  color: context.appMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isProj ? projectTitle : task.title,
            style: TextStyle(
              color: context.appText,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isProj ? projectDesc : task.overview,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.appMuted,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                if (isProj) {
                  _openProject(
                    projectId: task.id,
                    projectData: task.project,
                    parentTask: task,
                  );
                } else {
                  _openTopic(nextStep.globalIndex);
                }
              },
              icon: Icon(
                isProj ? Icons.build_rounded : Icons.menu_book_rounded,
                size: 17,
              ),
              label: Text(
                isProj ? 'Build This Project →' : 'Read Lesson & Examples →',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: badgeColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.appBorder),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) => setState(() => _searchQuery = val),
        style: TextStyle(color: context.appText, fontSize: 13),
        decoration: InputDecoration(
          hintText: 'Search topics or projects (e.g. loops, calculator, OOP)...',
          hintStyle: TextStyle(color: context.appMuted, fontSize: 12),
          prefixIcon: Icon(Icons.search_rounded, color: context.appMuted, size: 19),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
        ),
      ),
    );
  }

  Widget _buildSearchResults(
    BuildContext context,
    List<ContentTask> visibleTasks,
    List<ContentTask> allTasks,
  ) {
    final query = _searchQuery.trim().toLowerCase();
    final matchedTasks = visibleTasks.where((t) {
      final projTitle = (t.project['title'] as String? ?? '').toLowerCase();
      return t.title.toLowerCase().contains(query) ||
          t.overview.toLowerCase().contains(query) ||
          projTitle.contains(query) ||
          t.lesson.any(
            (s) => (s['heading'] ?? '').toLowerCase().contains(query),
          );
    }).toList();

    if (matchedTasks.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            'No topics or projects match "$_searchQuery"',
            style: TextStyle(color: context.appMuted, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (final task in matchedTasks)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              title: Text(
                task.title,
                style: TextStyle(
                  color: context.appText,
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: Text(
                _taskHasProject(task)
                    ? 'Project: ${task.project['title']}'
                    : 'Concept Chapter',
                style: TextStyle(color: context.appMuted, fontSize: 12),
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
              onTap: () => _openTopic(allTasks.indexWhere((t) => t.id == task.id)),
            ),
          ),
      ],
    );
  }

  Widget _buildStageTimeline(
    BuildContext context,
    CourseStage stage,
    List<ContentTask> allTasks,
  ) {
    final stageColor = switch (stage.stageNumber) {
      1 => success,
      2 => primary,
      3 => accent,
      _ => const Color(0xFF8B5CF6),
    };
    final doneTopics = stage.tasks
        .where((t) => widget.learner.isTopicFinished(t))
        .length;
    final doneProjects = stage.tasks
        .where((t) => widget.learner.completedProjects.contains(t.id))
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Stage Divider Header
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 10, 2, 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: stageColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'STAGE ${stage.stageNumber}',
                  style: TextStyle(
                    color: stageColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  stage.title.replaceFirst(RegExp(r'^Stage \d+:\s*'), ''),
                  style: TextStyle(
                    color: context.appText,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '$doneTopics/${stage.tasks.length} · $doneProjects proj',
                style: TextStyle(
                  color: context.appMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),

        // Interleaved Step-by-Step Timeline: Learn Topic -> Build Project -> Next Topic
        for (var i = 0; i < stage.tasks.length; i++)
          _buildLearnProjectPair(
            context,
            task: stage.tasks[i],
            stageTasks: stage.tasks,
            localIndex: i,
            allTasks: allTasks,
            stageColor: stageColor,
            hasMoreAfter: i < stage.tasks.length - 1 || stage.projects.isNotEmpty,
          ),

        // Stage Milestone Capstone Projects (at the end of Stage 1, 2, 3)
        if (stage.projects.isNotEmpty) ...[
          for (var pIdx = 0; pIdx < stage.projects.length; pIdx++)
            _buildStageMilestoneProjectCard(
              context,
              project: stage.projects[pIdx],
              stageColor: stageColor,
              unlocked: doneTopics == stage.tasks.length,
              isLast: pIdx == stage.projects.length - 1,
            ),
        ],

        // Stage 4 Goal-Aligned Specialization Track Selector
        if (stage.stageNumber == 4)
          _buildStage4TrackSelector(context, stage),

        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildLearnProjectPair(
    BuildContext context, {
    required ContentTask task,
    required List<ContentTask> stageTasks,
    required int localIndex,
    required List<ContentTask> allTasks,
    required Color stageColor,
    required bool hasMoreAfter,
  }) {
    final globalIdx = allTasks.indexWhere((t) => t.id == task.id);
    final topicFinished = widget.learner.isTopicFinished(task);
    final projectFinished = widget.learner.completedProjects.contains(task.id);

    final bool topicUnlocked;
    if (globalIdx <= widget.learner.selectedLesson || localIndex == 0) {
      topicUnlocked = true;
    } else {
      final prevTask = allTasks[globalIdx - 1];
      final prevFinished = widget.learner.isTopicFinished(prevTask) &&
          (!_taskHasProject(prevTask) ||
              widget.learner.completedProjects.contains(prevTask.id) ||
              widget.learner.completed.contains(prevTask.id));
      topicUnlocked = prevFinished;
    }

    final projectUnlocked = topicFinished || projectFinished;
    final hasProject = _taskHasProject(task);
    final projectTitle =
        task.project['title'] as String? ?? '${task.title} Project';
    final projectScenario = task.project['scenario'] as String? ?? '';

    return Column(
      children: [
        // 1) LEARN NODE
        _TimelineStepRow(
          lineTop: localIndex > 0,
          lineBottom: hasProject || hasMoreAfter,
          lineBottomActive: topicFinished,
          dotColor: topicFinished
              ? success
              : (topicUnlocked ? stageColor : context.appBorder),
          dotCompleted: topicFinished,
          dotNumber: task.order,
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: () {
              if (!topicUnlocked) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Finish the previous topic & its project step by step first.',
                    ),
                    duration: Duration(seconds: 2),
                  ),
                );
                return;
              }
              _openTopic(globalIdx);
            },
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.appSurface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: topicUnlocked && !topicFinished
                      ? stageColor.withValues(alpha: 0.6)
                      : context.appBorder,
                  width: topicUnlocked && !topicFinished ? 1.4 : 1.0,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'STEP ${task.order} · LEARN',
                              style: TextStyle(
                                color: topicFinished
                                    ? success
                                    : (topicUnlocked
                                        ? stageColor
                                        : context.appMuted),
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.7,
                              ),
                            ),
                            if (task.hasQna) ...[
                              const SizedBox(width: 6),
                              Text(
                                '· Q&A after',
                                style: TextStyle(
                                  color: context.appMuted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          task.title,
                          style: TextStyle(
                            color: topicUnlocked
                                ? context.appText
                                : context.appMuted,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${task.lesson.length} W3Schools sections · ${task.minutes} min read',
                          style: TextStyle(
                            color: context.appMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!topicUnlocked)
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: context.appMuted.withValues(alpha: 0.6),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: topicFinished
                            ? success.withValues(alpha: 0.12)
                            : stageColor,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        topicFinished ? 'Review' : 'Learn →',
                        style: TextStyle(
                          color: topicFinished ? success : Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),

        // 2) BUILD PROJECT NODE (paired directly after this topic!)
        if (hasProject)
          _TimelineStepRow(
            lineTop: true,
            lineTopActive: topicFinished,
            lineBottom: hasMoreAfter,
            lineBottomActive: projectFinished,
            dotColor: projectFinished
                ? success
                : (projectUnlocked ? accent : context.appBorder),
            dotCompleted: projectFinished,
            dotIcon: Icons.build_rounded,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                if (!projectUnlocked) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Complete "${task.title}" above first to unlock "$projectTitle".',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                  if (topicUnlocked) _openTopic(globalIdx);
                  return;
                }
                _openProject(
                  projectId: task.id,
                  projectData: task.project,
                  parentTask: task,
                );
              },
              child: Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: projectFinished
                      ? success.withValues(alpha: 0.06)
                      : (projectUnlocked
                          ? accent.withValues(alpha: 0.08)
                          : context.appSubtle),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: projectFinished
                        ? success.withValues(alpha: 0.35)
                        : (projectUnlocked
                            ? accent.withValues(alpha: 0.5)
                            : context.appBorder),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            projectFinished
                                ? 'PROJECT BUILT ✓'
                                : (projectUnlocked
                                    ? 'BUILD PROJECT · UNLOCKED'
                                    : 'PROJECT · FINISH TOPIC ABOVE'),
                            style: TextStyle(
                              color: projectFinished
                                  ? success
                                  : (projectUnlocked ? accent : context.appMuted),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            projectTitle,
                            style: TextStyle(
                              color: projectUnlocked
                                  ? context.appText
                                  : context.appMuted,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (projectScenario.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              projectScenario,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: context.appMuted,
                                fontSize: 11,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      projectUnlocked
                          ? Icons.play_circle_fill_rounded
                          : Icons.lock_outline_rounded,
                      color: projectFinished
                          ? success
                          : (projectUnlocked ? accent : context.appMuted),
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStageMilestoneProjectCard(
    BuildContext context, {
    required Map<String, dynamic> project,
    required Color stageColor,
    required bool unlocked,
    required bool isLast,
  }) {
    final id = project['id'] as String? ?? 'milestone';
    final title = project['title'] as String? ?? 'Milestone Project';
    final desc = project['description'] as String? ?? '';
    final done = widget.learner.completedProjects.contains(id);

    return _TimelineStepRow(
      lineTop: true,
      lineTopActive: unlocked,
      lineBottom: !isLast,
      lineBottomActive: done,
      dotColor: done ? success : (unlocked ? stageColor : context.appBorder),
      dotCompleted: done,
      dotIcon: Icons.flag_rounded,
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => _openProject(
          projectId: id,
          projectData: {
            'title': title,
            'scenario': desc,
            if (project['deliverable'] != null)
              'steps': ['Deliverable: ${project['deliverable']}'],
          },
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.appSurface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: done
                  ? success.withValues(alpha: 0.45)
                  : stageColor.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      done ? 'MILESTONE BUILT ✓' : 'STAGE MILESTONE PROJECT',
                      style: TextStyle(
                        color: done ? success : stageColor,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title,
                      style: TextStyle(
                        color: context.appText,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (desc.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        desc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.appMuted,
                          fontSize: 11.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_rounded,
                color: done ? success : stageColor,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStage4TrackSelector(
    BuildContext context,
    CourseStage stage,
  ) {
    final selectedId = widget.learner.selectedStage4Track;
    CourseTrack? currentTrack;
    for (final t in stage.tracks) {
      if (t.id == selectedId) currentTrack = t;
    }
    currentTrack ??= stage.tracks.isNotEmpty ? stage.tracks.first : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 10, 2, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SPECIALIZATION CAPSTONE TRACKS (${widget.learner.goal})',
            style: const TextStyle(
              color: Color(0xFF8B5CF6),
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 96,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: stage.tracks.length,
              itemBuilder: (context, idx) {
                final track = stage.tracks[idx];
                final isSelected = track.id == selectedId;
                final trackIcon = switch (track.id) {
                  'web' => Icons.language_rounded,
                  'data' => Icons.analytics_rounded,
                  'automation' => Icons.smart_toy_rounded,
                  'ai_ml' => Icons.psychology_rounded,
                  'security' => Icons.security_rounded,
                  _ => Icons.code_rounded,
                };

                return Container(
                  width: 148,
                  margin: const EdgeInsets.only(right: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      setState(() {
                        widget.learner.selectedStage4Track = track.id;
                      });
                      await widget.learner.save();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? success.withValues(alpha: 0.12)
                            : context.appSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? success : context.appBorder,
                          width: isSelected ? 1.5 : 1.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                trackIcon,
                                color: isSelected ? success : context.appMuted,
                                size: 18,
                              ),
                              const Spacer(),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: success,
                                  size: 15,
                                ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            track.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: context.appText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (currentTrack != null) ...[
            const SizedBox(height: 10),
            Builder(
              builder: (context) {
                final track = currentTrack!;
                final capstoneId = 'CAPSTONE-${track.id}';
                final capstoneDone =
                    widget.learner.completedProjects.contains(capstoneId);
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _openProject(
                    projectId: capstoneId,
                    projectData: {
                      'title': track.capstone['title'] ?? track.title,
                      'scenario':
                          track.capstone['scenario'] ?? track.description,
                      'steps': [
                        for (final tech in track.technologies)
                          'Integrate $tech cleanly into your solution',
                      ],
                    },
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.appSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: capstoneDone
                            ? success.withValues(alpha: 0.5)
                            : const Color(0xFF8B5CF6).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Capstone Project: ${track.capstone['title'] ?? track.title}',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: context.appText,
                                ),
                              ),
                            ),
                            Icon(
                              capstoneDone
                                  ? Icons.check_circle_rounded
                                  : Icons.play_circle_fill_rounded,
                              color: capstoneDone
                                  ? success
                                  : const Color(0xFF8B5CF6),
                              size: 20,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          track.capstone['scenario'] as String? ??
                              track.description,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: context.appMuted,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _TimelineStepRow extends StatelessWidget {
  const _TimelineStepRow({
    required this.lineTop,
    required this.lineBottom,
    this.lineTopActive = false,
    this.lineBottomActive = false,
    required this.dotColor,
    required this.dotCompleted,
    this.dotNumber,
    this.dotIcon,
    required this.child,
  });

  final bool lineTop;
  final bool lineBottom;
  final bool lineTopActive;
  final bool lineBottomActive;
  final Color dotColor;
  final bool dotCompleted;
  final int? dotNumber;
  final IconData? dotIcon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Expanded(
                  child: lineTop
                      ? Container(
                          width: 2,
                          color: lineTopActive
                              ? success.withValues(alpha: 0.55)
                              : context.appBorder,
                        )
                      : const SizedBox.shrink(),
                ),
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: dotCompleted
                        ? success
                        : dotColor.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: dotCompleted ? success : dotColor,
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: dotCompleted
                      ? const Icon(Icons.check_rounded,
                          size: 14, color: Colors.white)
                      : (dotIcon != null
                          ? Icon(dotIcon, size: 12, color: dotColor)
                          : Text(
                              '${dotNumber ?? ''}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: dotColor,
                              ),
                            )),
                ),
                Expanded(
                  child: lineBottom
                      ? Container(
                          width: 2,
                          color: lineBottomActive
                              ? success.withValues(alpha: 0.55)
                              : context.appBorder,
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class ProjectWorkspaceScreen extends StatefulWidget {
  const ProjectWorkspaceScreen({
    super.key,
    required this.learner,
    required this.projectId,
    required this.projectData,
    this.parentTask,
    this.onAskTutor,
    required this.onChanged,
  });

  final LearnerState learner;
  final String projectId;
  final Map<String, dynamic> projectData;
  final ContentTask? parentTask;
  final ValueChanged<String>? onAskTutor;
  final VoidCallback onChanged;

  @override
  State<ProjectWorkspaceScreen> createState() => _ProjectWorkspaceScreenState();
}

class _ProjectWorkspaceScreenState extends State<ProjectWorkspaceScreen> {
  final GlobalKey<PyodideRunnerState> _runnerKey =
      GlobalKey<PyodideRunnerState>();
  late final TextEditingController _codeController;
  bool _runnerReady = false;
  bool _running = false;
  String? _output;
  bool _hadError = false;
  bool _testsPassed = false;

  String get _title =>
      widget.projectData['title'] as String? ?? 'Hands-on Project';
  String get _scenario => widget.projectData['scenario'] as String? ?? '';
  List<String> get _steps => (widget.projectData['steps'] as List? ?? const [])
      .map((e) => e.toString())
      .toList();
  List<String> get _expectedLines {
    final tests = widget.projectData['tests'] as List? ?? const [];
    if (tests.isEmpty) return const [];
    final first = tests.first;
    if (first is Map && first['stdoutLines'] is List) {
      return (first['stdoutLines'] as List).map((e) => e.toString()).toList();
    }
    return const [];
  }

  @override
  void initState() {
    super.initState();
    final starter = widget.projectData['starter'] as String? ??
        (widget.parentTask != null && widget.parentTask!.examples.isNotEmpty
            ? '# $_title\n# Write your project code below\n'
            : '# $_title\n');
    _codeController = TextEditingController(text: starter);
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _runProjectCode() async {
    final source = _codeController.text.trim();
    if (source.isEmpty || _running) return;

    setState(() {
      _running = true;
      _hadError = false;
    });

    if (_runnerReady && _runnerKey.currentState != null) {
      try {
        final res = await _runnerKey.currentState!.run(
          source,
          timeout: const Duration(seconds: 8),
        );
        if (!mounted) return;
        final hasErr =
            res.executionError != null || res.stderr.trim().isNotEmpty;
        final outText = hasErr
            ? (res.executionError ?? res.stderr).trim()
            : res.stdout.trim();
        var passed = !hasErr && outText.isNotEmpty;
        if (passed && _expectedLines.isNotEmpty) {
          final actualLines = res.stdout
              .trimRight()
              .split(RegExp(r'\r?\n'))
              .map((l) => l.trim())
              .toList();
          passed = actualLines.length == _expectedLines.length &&
              List.generate(
                _expectedLines.length,
                (i) => actualLines[i] == _expectedLines[i].trim(),
              ).every((m) => m);
        }

        setState(() {
          _hadError = hasErr;
          _output = outText.isEmpty ? '(no output)' : outText;
          _testsPassed = passed;
          _running = false;
        });
        if (passed) {
          await widget.learner.completeProject(
            widget.projectId,
            task: widget.parentTask,
          );
          widget.onChanged();
        }
        return;
      } catch (_) {
        // Fall through if runtime still warming up
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 160));
    if (!mounted) return;
    setState(() {
      _hadError = false;
      _output = 'Python engine warming up... tap Run again in a moment.';
      _running = false;
    });
  }

  Future<void> _markCompleted() async {
    await widget.learner.completeProject(
      widget.projectId,
      task: widget.parentTask,
    );
    widget.onChanged();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Project "$_title" completed! Next topic unlocked.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final alreadyDone =
        widget.learner.completedProjects.contains(widget.projectId);
    final friendPrompt =
        (widget.projectData['friendPrompt'] as String? ?? _scenario).replaceAll(
          '{name}',
          widget.learner.username.trim().isEmpty
              ? 'friend'
              : widget.learner.username,
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _title,
          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
        ),
        actions: [
          if (alreadyDone || _testsPassed)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.check_circle_rounded, color: success),
            ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                    children: [
                      if (widget.parentTask != null)
                        Text(
                          'PROJECT FOR · ${widget.parentTask!.title.toUpperCase()}',
                          style: const TextStyle(
                            color: accent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      const SizedBox(height: 6),
                      if (_scenario.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: context.appSurface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: context.appBorder),
                          ),
                          child: Text(
                            _scenario,
                            style: TextStyle(
                              color: context.appText,
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ),
                      if (_steps.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          'Build Steps',
                          style: TextStyle(
                            color: context.appText,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: context.appSurface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: context.appBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var i = 0; i < _steps.length; i++)
                                Padding(
                                  padding: EdgeInsets.only(
                                    bottom: i == _steps.length - 1 ? 0 : 7,
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${i + 1}. ',
                                        style: const TextStyle(
                                          color: success,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          _steps[i],
                                          style: TextStyle(
                                            color: context.appText,
                                            fontSize: 13,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                      if (_expectedLines.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: success.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: success.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'EXPECTED OUTPUT',
                                style: TextStyle(
                                  color: success,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _expectedLines.join('\n'),
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12.5,
                                  color: context.appText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF283548)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 8,
                              ),
                              color: const Color(0xFF1A2436),
                              child: Row(
                                children: [
                                  const Text(
                                    'Project Workspace',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const Spacer(),
                                  FilledButton.icon(
                                    onPressed:
                                        _running ? null : _runProjectCode,
                                    icon: Icon(
                                      _running
                                          ? Icons.hourglass_top_rounded
                                          : Icons.play_arrow_rounded,
                                      size: 15,
                                    ),
                                    label: Text(
                                      _running ? 'Running' : 'Run & Check',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: success,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 5,
                                      ),
                                      minimumSize: Size.zero,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(13),
                              child: TextField(
                                controller: _codeController,
                                maxLines: null,
                                minLines: 6,
                                style: const TextStyle(
                                  color: Color(0xFFF8FAFC),
                                  fontFamily: 'monospace',
                                  fontSize: 13.5,
                                  height: 1.45,
                                ),
                                cursorColor: Colors.greenAccent,
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                            if (_output != null)
                              Container(
                                padding:
                                    const EdgeInsets.fromLTRB(13, 9, 13, 11),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF090E1A),
                                  border: Border(
                                    top: BorderSide(color: Color(0xFF1E293B)),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _hadError
                                          ? 'ERROR'
                                          : (_testsPassed
                                              ? 'CHECKS PASSED ✓'
                                              : 'OUTPUT'),
                                      style: TextStyle(
                                        color: _hadError
                                            ? Colors.redAccent
                                            : (_testsPassed
                                                ? Colors.greenAccent
                                                : const Color(0xFF64748B)),
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.9,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    SelectableText(
                                      _output!,
                                      style: TextStyle(
                                        color: _hadError
                                            ? Colors.redAccent
                                            : Colors.greenAccent,
                                        fontFamily: 'monospace',
                                        fontSize: 13,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                  decoration: BoxDecoration(
                    color: context.appSurface,
                    border: Border(top: BorderSide(color: context.appBorder)),
                  ),
                  child: Row(
                    children: [
                      if (widget.onAskTutor != null) ...[
                        OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            widget.onAskTutor!(friendPrompt);
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(86, 46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          child: const Text('Ask AI'),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _markCompleted,
                          icon: Icon(
                            alreadyDone || _testsPassed
                                ? Icons.check_circle_rounded
                                : Icons.done_all_rounded,
                            size: 18,
                          ),
                          label: Text(
                            alreadyDone || _testsPassed
                                ? 'Project Done · Next Topic →'
                                : 'Complete Project & Unlock Next ✓',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: success,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            minimumSize: const Size(0, 46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            bottom: 0,
            child: IgnorePointer(
              child: PyodideRunner(
                key: _runnerKey,
                onReady: (ready) {
                  if (mounted && _runnerReady != ready) {
                    setState(() => _runnerReady = ready);
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LessonScreen extends StatefulWidget {
  const LessonScreen({
    super.key,
    required this.learner,
    required this.index,
    this.initialSubTopicIndex = 0,
    required this.onChanged,
    required this.onAskTutor,
  });

  final LearnerState learner;
  final int index;
  final int initialSubTopicIndex;
  final VoidCallback onChanged;
  final ValueChanged<String> onAskTutor;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final GlobalKey<PyodideRunnerState> _runnerKey =
      GlobalKey<PyodideRunnerState>();
  final ScrollController _scrollController = ScrollController();
  late final TextEditingController _demoController;
  final Map<int, GlobalKey> _sectionKeys = {};

  int _exampleIndex = 0;
  int _activeSection = 0;
  bool _runnerReady = false;
  bool _runningDemo = false;
  String? _demoOutput;
  bool _demoHadError = false;

  ContentTask? get _contentTask {
    final allTasks = activeContentPack?.tasks ?? const <ContentTask>[];
    if (widget.index >= 0 && widget.index < allTasks.length) {
      return allTasks[widget.index];
    }
    return null;
  }

  List<Map<String, String>> get _sections => _contentTask?.lesson ?? const [];

  List<Map<String, String>> get _examples => _contentTask?.examples ?? const [];

  String get _initialCode {
    if (_examples.isNotEmpty) {
      return _examples[_exampleIndex.clamp(0, _examples.length - 1)]['code'] ?? '';
    }
    return widget.index < lessons.length ? lessons[widget.index].example : '';
  }

  @override
  void initState() {
    super.initState();
    _demoController = TextEditingController(text: _initialCode);
    for (var i = 0; i < _sections.length; i++) {
      _sectionKeys[i] = GlobalKey();
    }
    if (widget.initialSubTopicIndex > 0 &&
        widget.initialSubTopicIndex < _sections.length) {
      _activeSection = widget.initialSubTopicIndex;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToSection(widget.initialSubTopicIndex);
      });
    }
  }

  @override
  void dispose() {
    _demoController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSection(int index) {
    if (index < 0 || index >= _sections.length) return;
    setState(() => _activeSection = index);
    final ctx = _sectionKeys[index]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        alignment: 0.08,
      );
    }
  }

  void _selectExample(int index) {
    if (index < 0 || index >= _examples.length) return;
    setState(() {
      _exampleIndex = index;
      _demoController.text = _examples[index]['code'] ?? '';
      _demoOutput = null;
      _demoHadError = false;
    });
  }

  Future<void> _runLiveDemo() async {
    final code = _demoController.text.trim();
    if (code.isEmpty || _runningDemo) return;

    setState(() {
      _runningDemo = true;
      _demoHadError = false;
    });

    if (_runnerReady && _runnerKey.currentState != null) {
      try {
        final res = await _runnerKey.currentState!.run(
          code,
          timeout: const Duration(seconds: 8),
        );
        if (!mounted) return;
        final hasErr =
            res.executionError != null || res.stderr.trim().isNotEmpty;
        setState(() {
          _demoHadError = hasErr;
          _demoOutput = hasErr
              ? (res.executionError ?? res.stderr).trim()
              : (res.stdout.trim().isEmpty ? '(no output)' : res.stdout.trim());
          _runningDemo = false;
        });
        return;
      } catch (_) {
        // Fall through if local WebView engine is still warming up
      }
    }

    await Future<void>.delayed(const Duration(milliseconds: 160));
    if (!mounted) return;
    setState(() {
      _demoHadError = false;
      _demoOutput =
          'Python engine is warming up... tap Run again in a second to execute live.';
      _runningDemo = false;
    });
  }

  Future<void> _markChapterFinished(ContentTask? task) async {
    if (task != null) {
      await widget.learner.completeTopicChapter(task);
    } else {
      await widget.learner.completeLesson(widget.index);
    }
    widget.onChanged();
    if (mounted) setState(() {});
  }

  void _openNextTopic(int totalCount) {
    if (widget.index + 1 < totalCount) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => LessonScreen(
            learner: widget.learner,
            index: widget.index + 1,
            onChanged: widget.onChanged,
            onAskTutor: widget.onAskTutor,
          ),
        ),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final allTasks = activeContentPack?.tasks ?? const <ContentTask>[];
    final task = _contentTask;
    final fallbackLesson =
        (widget.index >= 0 && widget.index < lessons.length)
            ? lessons[widget.index]
            : lessons[0];
    final guide =
        lessonGuides[task?.id ?? fallbackLesson.id] ??
        (task != null ? task.toGuide() : lessonGuides['L1-01']!);
    final sections = _sections;
    final examples = _examples;
    final hasExamples = examples.isNotEmpty || task == null;
    final hasQna = task != null && task.hasQna && task.practicals.isNotEmpty;
    final totalCount = allTasks.isNotEmpty ? allTasks.length : lessons.length;
    final topicFinished = task != null
        ? widget.learner.isTopicFinished(task)
        : widget.learner.isTopicFinishedByIndex(widget.index);
    final name = widget.learner.username.trim().isEmpty
        ? 'friend'
        : widget.learner.username;
    final friendProblem = guide.friendProblem.replaceAll('{name}', name);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          task?.title ?? fallbackLesson.title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        actions: [
          if (hasQna)
            TextButton.icon(
              onPressed: () {
                if (!topicFinished) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Finish reading the full topic before attending Q&A.',
                      ),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  return;
                }
                _openQuestions(context, task);
              },
              icon: Icon(
                topicFinished
                    ? Icons.quiz_outlined
                    : Icons.lock_outline_rounded,
                size: 16,
                color: topicFinished ? success : context.appMuted,
              ),
              label: Text(
                'Q&A',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: topicFinished ? success : context.appMuted,
                ),
              ),
            ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          SafeArea(
            child: Column(
              children: [
                if (sections.length > 1)
                  Container(
                    height: 44,
                    padding: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: context.appBorder),
                      ),
                    ),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: sections.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (context, i) {
                        final active = i == _activeSection;
                        return InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => _scrollToSection(i),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? success.withValues(alpha: 0.14)
                                  : context.appSurface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: active
                                    ? success
                                    : context.appBorder,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                '${i + 1}. ${sections[i]['heading'] ?? 'Section ${i + 1}'}',
                                style: TextStyle(
                                  color: active ? success : context.appText,
                                  fontSize: 11.5,
                                  fontWeight: active
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                // Full W3Schools Tutorial Page
                Expanded(
                  child: ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                    children: [
                      _buildChapterHeader(
                        context,
                        task: task,
                        fallbackTitle: fallbackLesson.title,
                        topicFinished: topicFinished,
                        index: widget.index,
                        totalCount: totalCount,
                      ),
                      const SizedBox(height: 18),

                      if (sections.isNotEmpty)
                        for (var i = 0; i < sections.length; i++) ...[
                          Container(
                            key: _sectionKeys[i],
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: context.appSurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: context.appBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sections[i]['heading'] ?? 'Section ${i + 1}',
                                  style: TextStyle(
                                    color: context.appText,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  sections[i]['body'] ?? '',
                                  style: TextStyle(
                                    color: context.appText,
                                    fontSize: 14.5,
                                    height: 1.58,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ]
                      else ...[
                        _LessonGuideCard(guide: guide),
                        const SizedBox(height: 14),
                      ],

                      // Try it Yourself (Live Demo) ONLY for topics with runnable examples
                      if (hasExamples) ...[
                        const SizedBox(height: 4),
                        _buildTryItYourselfCard(context, examples),
                        const SizedBox(height: 18),
                      ],

                      // End-of-chapter status: NEVER show "Topic Complete" prematurely
                      if (topicFinished && task != null)
                        _buildTopicCompletedCard(
                          context,
                          task: task,
                          friendProblem: friendProblem,
                          hasQna: hasQna,
                          onNext: () => _openNextTopic(totalCount),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: context.appSubtle,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: context.appBorder),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.menu_book_outlined,
                                color: context.appMuted,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  hasQna
                                      ? 'Finish reading this full chapter above, then tap "Mark Topic Complete" below to unlock Q&A for ${task.title}.'
                                      : 'Finish reviewing this chapter above, then tap "Mark Topic Complete" below to continue.',
                                  style: TextStyle(
                                    color: context.appMuted,
                                    fontSize: 12.5,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),

                _buildChapterBottomBar(
                  context,
                  task: task,
                  topicFinished: topicFinished,
                  hasQna: hasQna,
                  totalCount: totalCount,
                ),
              ],
            ),
          ),

          if (hasExamples)
            Positioned(
              left: 0,
              bottom: 0,
              child: IgnorePointer(
                child: PyodideRunner(
                  key: _runnerKey,
                  onReady: (ready) {
                    if (mounted && _runnerReady != ready) {
                      setState(() => _runnerReady = ready);
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildChapterHeader(
    BuildContext context, {
    required ContentTask? task,
    required String fallbackTitle,
    required bool topicFinished,
    required int index,
    required int totalCount,
  }) {
    final stageLabel =
        (task?.stageId ?? 'stage-1').replaceAll('stage-', '').toUpperCase();
    final mins = task?.minutes ?? 6;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'STAGE $stageLabel · CHAPTER ${index + 1}/$totalCount · $mins MIN READ',
                style: const TextStyle(
                  color: success,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const Spacer(),
            if (topicFinished)
              const Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: success, size: 16),
                  SizedBox(width: 4),
                  Text(
                    'Completed',
                    style: TextStyle(
                      color: success,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          task?.title ?? fallbackTitle,
          style: TextStyle(
            color: context.appText,
            fontSize: 24,
            fontWeight: FontWeight.w900,
            height: 1.18,
          ),
        ),
        if (task != null && task.overview.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            task.overview,
            style: TextStyle(
              color: context.appMuted,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTryItYourselfCard(
    BuildContext context,
    List<Map<String, String>> examples,
  ) {
    final currentEx = examples.isNotEmpty
        ? examples[_exampleIndex.clamp(0, examples.length - 1)]
        : const <String, String>{};
    final exTitle = currentEx['title'] ?? 'Try it Yourself';
    final exExplanation = currentEx['explanation'] ?? '';
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF283548)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            color: const Color(0xFF1A2436),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Try it Yourself · $exTitle',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _demoController.text = _initialCode;
                      _demoOutput = null;
                      _demoHadError = false;
                    });
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF94A3B8),
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                  ),
                  child: const Text('Reset', style: TextStyle(fontSize: 11)),
                ),
                const SizedBox(width: 4),
                FilledButton.icon(
                  onPressed: _runningDemo ? null : _runLiveDemo,
                  icon: _runningDemo
                      ? const SizedBox(
                          width: 11,
                          height: 11,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.play_arrow_rounded, size: 15),
                  label: Text(
                    _runningDemo ? 'Running' : 'Run',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: success,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    minimumSize: Size.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (examples.length > 1)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Wrap(
                spacing: 6,
                children: [
                  for (var i = 0; i < examples.length; i++)
                    ChoiceChip(
                      label: Text('Example ${i + 1}'),
                      selected: i == _exampleIndex,
                      onSelected: (_) => _selectExample(i),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(13),
            child: TextField(
              controller: _demoController,
              maxLines: null,
              minLines: 2,
              style: const TextStyle(
                color: Color(0xFFF8FAFC),
                fontFamily: 'monospace',
                fontSize: 13.5,
                height: 1.45,
              ),
              cursorColor: Colors.greenAccent,
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_demoOutput != null || exExplanation.isNotEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(13, 9, 13, 11),
              decoration: const BoxDecoration(
                color: Color(0xFF090E1A),
                border: Border(top: BorderSide(color: Color(0xFF1E293B))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_demoOutput != null) ...[
                    Text(
                      _demoHadError ? 'ERROR' : 'OUTPUT',
                      style: TextStyle(
                        color: _demoHadError
                            ? Colors.redAccent
                            : const Color(0xFF64748B),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      _demoOutput!,
                      style: TextStyle(
                        color: _demoHadError
                            ? Colors.redAccent
                            : Colors.greenAccent,
                        fontFamily: 'monospace',
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (exExplanation.isNotEmpty) ...[
                    if (_demoOutput != null) const SizedBox(height: 6),
                    Text(
                      exExplanation,
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 11.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTopicCompletedCard(
    BuildContext context, {
    required ContentTask task,
    required String friendProblem,
    required bool hasQna,
    required VoidCallback onNext,
  }) {
    final projectTitle = task.project['title'] as String? ?? '';
    final hasProject = projectTitle.trim().isNotEmpty;
    final projectScenario = task.project['scenario'] as String? ?? '';
    final steps = (task.project['steps'] as List? ?? const [])
        .map((e) => e.toString())
        .toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: success.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: success, size: 18),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  hasProject
                      ? '${task.title} Completed · $projectTitle'
                      : '${task.title} Completed',
                  style: TextStyle(
                    color: context.appText,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (projectScenario.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(
              projectScenario,
              style: TextStyle(
                color: context.appMuted,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
          ],
          if (steps.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '${i + 1}. ${steps[i]}',
                  style: TextStyle(
                    color: context.appMuted,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ),
          ],
          const SizedBox(height: 12),
          if (hasProject) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProjectWorkspaceScreen(
                      learner: widget.learner,
                      projectId: task.id,
                      projectData: task.project,
                      parentTask: task,
                      onAskTutor: widget.onAskTutor,
                      onChanged: widget.onChanged,
                    ),
                  ),
                ),
                icon: const Icon(Icons.build_rounded, size: 16),
                label: Text(
                  'Build Project: $projectTitle →',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => widget.onAskTutor(friendProblem),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text('Ask ${widget.learner.buddyName}'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: hasQna ? () => _openQuestions(context, task) : onNext,
                  style: FilledButton.styleFrom(
                    backgroundColor: success,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    hasQna ? 'Start Q&A' : 'Next Topic →',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChapterBottomBar(
    BuildContext context, {
    required ContentTask? task,
    required bool topicFinished,
    required bool hasQna,
    required int totalCount,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      decoration: BoxDecoration(
        color: context.appSurface,
        border: Border(top: BorderSide(color: context.appBorder)),
      ),
      child: Row(
        children: [
          if (!topicFinished)
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _markChapterFinished(task),
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(
                  hasQna
                      ? 'Mark Topic Complete & Unlock Q&A'
                      : 'Mark Topic Complete',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: success,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(0, 46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            )
          else ...[
            if (hasQna && task != null) ...[
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _openQuestions(context, task),
                  icon: const Icon(Icons.quiz_outlined, size: 17),
                  label: Text(
                    'Start ${task.title} Q&A →',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: success,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: () => _openNextTopic(totalCount),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(80, 46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: Text(widget.index + 1 < totalCount ? 'Next →' : 'Done'),
              ),
            ] else
              Expanded(
                child: FilledButton(
                  onPressed: () => _openNextTopic(totalCount),
                  style: FilledButton.styleFrom(
                    backgroundColor: success,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: Text(
                    widget.index + 1 < totalCount ? 'Next Topic →' : 'Done ✓',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  void _openQuestions(BuildContext context, ContentTask task) {
    if (!widget.learner.isTopicFinished(task)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Finish this topic before attending Q&A.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuestionPracticeScreen(
          learner: widget.learner,
          task: task,
          onChanged: widget.onChanged,
          onAskTutor: widget.onAskTutor,
        ),
      ),
    );
  }
}

class QuestionPracticeScreen extends StatefulWidget {
  const QuestionPracticeScreen({
    super.key,
    required this.learner,
    required this.task,
    required this.onChanged,
    required this.onAskTutor,
  });

  final LearnerState learner;
  final ContentTask task;
  final VoidCallback onChanged;
  final ValueChanged<String> onAskTutor;

  @override
  State<QuestionPracticeScreen> createState() => _QuestionPracticeScreenState();
}

class _QuestionPracticeScreenState extends State<QuestionPracticeScreen> {
  final runnerKey = GlobalKey<PyodideRunnerState>();
  late final TextEditingController responseController;
  int questionIndex = 0;
  String? selectedOption;
  String? runOutput;
  AnswerEvaluation? evaluation;
  TeachingFeedback? teachingFeedback;
  bool runnerReady = false;
  bool checking = false;

  PracticalItem get question => widget.task.practicals[questionIndex];

  @override
  void initState() {
    super.initState();
    responseController = TextEditingController();
  }

  @override
  void dispose() {
    responseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.task.hasQna || widget.task.practicals.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('${widget.task.title} · Q&A')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.menu_book_rounded,
                  size: 42,
                  color: context.appMuted,
                ),
                const SizedBox(height: 14),
                Text(
                  'No Q&A required for this topic',
                  style: TextStyle(
                    color: context.appText,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${widget.task.title} is a conceptual & workflow chapter.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.appMuted,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Back to Topic'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!widget.learner.isTopicFinished(widget.task)) {
      return Scaffold(
        appBar: AppBar(title: Text('${widget.task.title} · Q&A')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 42,
                  color: context.appMuted,
                ),
                const SizedBox(height: 14),
                Text(
                  'Finish this topic first',
                  style: TextStyle(
                    color: context.appText,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Complete the full "${widget.task.title}" topic before attending Q&A.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.appMuted,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: success,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  child: const Text('Back to Topic'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final isFinished = questionIndex >= widget.task.practicals.length;
    final isCode =
        !isFinished &&
        (question.type == 'code' || question.type == 'fixTheBug');
    final isPrompt =
        !isFinished &&
        (isCode ||
            (question.commandPrompt != null &&
                question.commandPrompt!.isNotEmpty) ||
            question.type == 'shortAnswer');
    final userName = widget.learner.name.trim().isEmpty
        ? 'friend'
        : widget.learner.name.trim();

    return Scaffold(
      appBar: AppBar(title: Text('${widget.task.title} · Practical')),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (isFinished)
            _finishPanel(context)
          else
            Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                    children: [
                      // Stage & Question Progress
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'QUESTION ${questionIndex + 1} OF ${widget.task.practicals.length}',
                            style: const TextStyle(
                              color: primary,
                              fontSize: 11,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${((questionIndex + (evaluation?.isCorrect == true ? 1 : 0)) / widget.task.practicals.length * 100).round()}% done',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: context.appMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value:
                              (questionIndex +
                                  (evaluation?.isCorrect == true ? 1 : 0)) /
                              widget.task.practicals.length,
                          minHeight: 7,
                          color: success,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Friendly AI Agent Greeting
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: context.isDarkMode
                              ? const Color(0xFF1E2838)
                              : const Color(0xFFEDF4FD),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: primary.withValues(
                              alpha: context.isDarkMode ? 0.35 : 0.25,
                            ),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: primary.withValues(alpha: 0.15),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.smart_toy_rounded,
                                  color: primary,
                                  size: 20,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${widget.learner.buddyName} (AI Coach)',
                                    style: const TextStyle(
                                      color: primary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    (question.scenario != null &&
                                            question.scenario!.isNotEmpty)
                                        ? 'Hey $userName! ${question.scenario}'
                                        : 'Hey $userName, let\'s tackle this hands-on challenge together!',
                                    style: TextStyle(
                                      color: context.appText,
                                      fontSize: 13.5,
                                      height: 1.4,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Question Prompt
                      Text(
                        question.prompt,
                        style: TextStyle(
                          fontSize: 19,
                          height: 1.35,
                          color: context.appText,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Input Options / Terminal
                      if (question.type == 'yesNo')
                        _choiceOptions(const ['Yes', 'No'])
                      else if (question.type == 'multipleChoice')
                        _choiceOptions(question.options)
                      else if (isPrompt) ...[
                        // Command Prompt Style Terminal
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFF334155),
                              width: 1.2,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF1E293B),
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(13),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFEF4444),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFF59E0B),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF10B981),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        isCode
                                            ? 'terminal · python 3 prompt'
                                            : 'command prompt',
                                        style: const TextStyle(
                                          color: Color(0xFF94A3B8),
                                          fontSize: 11,
                                          fontFamily: 'monospace',
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.only(
                                        top: 2,
                                        right: 8,
                                      ),
                                      child: Text(
                                        '>>> ',
                                        style: TextStyle(
                                          color: Color(0xFF38BDF8),
                                          fontFamily: 'monospace',
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: TextField(
                                        controller: responseController,
                                        minLines: isCode ? 4 : 1,
                                        maxLines: isCode ? 10 : 4,
                                        keyboardType: isCode
                                            ? TextInputType.multiline
                                            : TextInputType.text,
                                        style: const TextStyle(
                                          color: Color(0xFFF8FAFC),
                                          fontFamily: 'monospace',
                                          fontSize: 15,
                                          height: 1.45,
                                        ),
                                        cursorColor: const Color(0xFF38BDF8),
                                        decoration: InputDecoration(
                                          border: InputBorder.none,
                                          isDense: true,
                                          contentPadding: EdgeInsets.zero,
                                          hintText: isCode
                                              ? 'Type Python code here…'
                                              : 'Type your answer here…',
                                          hintStyle: const TextStyle(
                                            color: Color(0xFF64748B),
                                            fontFamily: 'monospace',
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isCode) ...[
                          const SizedBox(height: 10),
                          Text(
                            runnerReady
                                ? 'Python runs on this device and works offline.'
                                : 'Preparing the offline Python runner…',
                            style: TextStyle(
                              color: context.appMuted,
                              fontSize: 12,
                            ),
                          ),
                          if (runOutput != null)
                            Container(
                              margin: const EdgeInsets.only(top: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0B132B),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFF1C2541),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'OUTPUT',
                                    style: TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  SelectableText(
                                    runOutput!.isEmpty
                                        ? '(no output)'
                                        : runOutput!,
                                    style: const TextStyle(
                                      color: Color(0xFFE2E8F0),
                                      fontFamily: 'monospace',
                                      fontSize: 13,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ],

                      // AI Analysis Feedback
                      if (evaluation != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: evaluation!.isCorrect
                                ? (context.isDarkMode
                                      ? const Color(0xFF14382F)
                                      : const Color(0xFFE8F6EF))
                                : (context.isDarkMode
                                      ? const Color(0xFF452227)
                                      : const Color(0xFFFFF1EE)),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: evaluation!.isCorrect
                                  ? success.withValues(alpha: 0.5)
                                  : error.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    evaluation!.isCorrect
                                        ? Icons.check_circle_rounded
                                        : Icons.cancel_rounded,
                                    color: evaluation!.isCorrect
                                        ? success
                                        : error,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      teachingFeedback?.headline ??
                                          (evaluation!.isCorrect
                                              ? 'Right! Well done, $userName.'
                                              : 'Not quite yet, $userName.'),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                        color: evaluation!.isCorrect
                                            ? success
                                            : error,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                evaluation!.message,
                                style: TextStyle(
                                  height: 1.45,
                                  color: context.appText,
                                ),
                              ),
                              if (teachingFeedback?.tip != null ||
                                  (question.aiExplanation != null &&
                                      question.aiExplanation!.isNotEmpty)) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: context.isDarkMode
                                        ? Colors.black26
                                        : Colors.white70,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: primary.withValues(alpha: 0.2),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 16,
                                        color: AppColors.orange,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          teachingFeedback?.tip != null
                                              ? 'Python Tip: ${teachingFeedback!.tip}'
                                              : question.aiExplanation!,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            height: 1.4,
                                            fontWeight: FontWeight.w600,
                                            color: context.appText,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!evaluation!.isCorrect)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () => widget.onAskTutor(
                                  '${question.prompt}\nMy attempt: ${responseController.text}\nHelp me understand why this was not right.',
                                ),
                                icon: const Icon(Icons.auto_awesome_rounded),
                                label: Text(
                                  'Ask ${widget.learner.buddyName} for a hint',
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: checking || (isCode && !runnerReady)
                            ? null
                            : evaluation?.isCorrect == true
                            ? _nextQuestion
                            : isCode
                            ? _runCode
                            : _checkWrittenAnswer,
                        child: Text(
                          checking
                              ? 'Checking…'
                              : evaluation?.isCorrect == true
                              ? questionIndex + 1 ==
                                        widget.task.practicals.length
                                    ? 'Finish practical'
                                    : 'Next question'
                              : isCode
                              ? 'Run and check'
                              : 'Check answer',
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          Positioned(
            left: 0,
            bottom: 0,
            child: IgnorePointer(
              child: PyodideRunner(
                key: runnerKey,
                onReady: (ready) {
                  if (mounted && runnerReady != ready) {
                    setState(() => runnerReady = ready);
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _choiceOptions(List<String> options) => Column(
    children: options
        .map(
          (option) => Card(
            // ignore: deprecated_member_use
            child: RadioListTile<String>(
              value: option,
              // ignore: deprecated_member_use
              groupValue: selectedOption,
              // ignore: deprecated_member_use
              onChanged: evaluation?.isCorrect == true
                  ? null
                  : (value) => setState(() => selectedOption = value),
              title: Text(option),
            ),
          ),
        )
        .toList(),
  );

  Future<void> _checkWrittenAnswer() async {
    final response = selectedOption ?? responseController.text.trim();
    final analysis = const PythonTeachingMode().analyzeSubmission(
      question: question,
      userResponse: response,
      userName: widget.learner.name,
    );
    teachingFeedback = analysis;
    final result = AnswerEvaluation(
      isCorrect: analysis.isCorrect,
      message: analysis.explanation,
    );
    await _recordResult(response, result);
  }

  Future<void> _runCode() async {
    final source = responseController.text;
    setState(() => checking = true);
    try {
      final runResult = await runnerKey.currentState!.run(source);
      final analysis = const PythonTeachingMode().analyzeSubmission(
        question: question,
        userResponse: source,
        userName: widget.learner.name,
        runResult: runResult,
      );
      teachingFeedback = analysis;
      final evaluationResult = AnswerEvaluation(
        isCorrect: analysis.isCorrect,
        message: analysis.explanation,
      );
      if (!mounted) return;
      setState(() => runOutput = runResult.stdout);
      await _recordResult(source, evaluationResult);
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  Future<void> _recordResult(String response, AnswerEvaluation result) async {
    await widget.learner.recordPracticalResult(
      taskId: widget.task.id,
      questionId: question.id,
      taskQuestionIds: widget.task.practicals.map((item) => item.id).toList(),
      correct: result.isCorrect,
    );
    if (!mounted) return;
    setState(() => evaluation = result);
    widget.onChanged();
  }

  void _nextQuestion() {
    if (questionIndex + 1 >= widget.task.practicals.length) {
      setState(() => questionIndex = widget.task.practicals.length);
      return;
    }
    setState(() {
      questionIndex++;
      selectedOption = null;
      evaluation = null;
      teachingFeedback = null;
      runOutput = null;
      responseController.clear();
    });
  }

  Widget _finishPanel(BuildContext context) {
    final project = widget.task.project;
    final projectTitle =
        project['title'] as String? ?? 'Real-World Mini Project';
    final projectScenario = project['scenario'] as String? ?? '';
    final projectSteps =
        (project['steps'] as List<dynamic>?)
            ?.map((s) => s.toString())
            .toList() ??
        <String>[];

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 10),
        const Center(
          child: Icon(Icons.celebration_rounded, color: success, size: 56),
        ),
        const SizedBox(height: 12),
        const Center(
          child: Text(
            'Topic Completed!',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'You mastered the practical questions for ${widget.task.title}. The next task on your roadmap is unlocked!',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.appMuted, height: 1.4),
          ),
        ),
        const SizedBox(height: 24),

        // Real-World Mini Project Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: context.isDarkMode
                ? const Color(0xFF1E2838)
                : const Color(0xFFF1F6FD),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: accent.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.rocket_launch_rounded,
                      color: accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'REAL-WORLD MINI PROJECT',
                          style: TextStyle(
                            color: accent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                        Text(
                          projectTitle,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: context.appText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (projectScenario.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  projectScenario,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: context.appText,
                  ),
                ),
              ],
              if (projectSteps.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Project Steps:',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                const SizedBox(height: 6),
                for (final step in projectSteps)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '• ',
                          style: TextStyle(
                            color: primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            step,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: context.appMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.alt_route_rounded),
          label: const Text('Back to Roadmap'),
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }
}

class _LessonGuideCard extends StatelessWidget {
  const _LessonGuideCard({required this.guide});
  final LessonGuide guide;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: context.appSurface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: context.appBorder),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D1D2742),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.menu_book_rounded, color: primary, size: 20),
            SizedBox(width: 8),
            Text(
              'Topic brief',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.appText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          guide.plainLanguage,
          style: TextStyle(color: context.appText, fontSize: 15, height: 1.55),
        ),
        const SizedBox(height: 16),
        _GuideDetail(title: 'Why it helps', text: guide.whyItMatters),
        const SizedBox(height: 14),
        _GuideDetail(title: 'How the example works', text: guide.walkThrough),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.isDarkMode
                ? const Color(0xFF3A3020)
                : const Color(0xFFFFF7E8),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                color: context.isDarkMode
                    ? const Color(0xFFFFD36A)
                    : const Color(0xFFB77913),
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  guide.watchOut,
                  style: TextStyle(
                    color: context.isDarkMode
                        ? const Color(0xFFFFE4A3)
                        : const Color(0xFF73531D),
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _GuideDetail extends StatelessWidget {
  const _GuideDetail({required this.title, required this.text});
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: TextStyle(color: context.appText, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 4),
      Text(text, style: TextStyle(color: context.appText, height: 1.55)),
    ],
  );
}

class _CodeCard extends StatelessWidget {
  const _CodeCard({required this.code});
  final String code;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: codeColor,
      borderRadius: BorderRadius.circular(15),
      border: const Border(left: BorderSide(color: accent, width: 4)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PYTHON 3',
          style: TextStyle(
            fontSize: 10,
            color: Color(0xFF9EB5D3),
            letterSpacing: 1.3,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 11),
        SelectableText(
          code,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 15,
            height: 1.6,
            color: Color(0xFFEAF0F8),
          ),
        ),
      ],
    ),
  );
}

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({
    super.key,
    required this.learner,
    required this.onChanged,
    this.lessonIndex,
    this.standalone = false,
    this.onOpenSyllabus,
  });
  final LearnerState learner;
  final VoidCallback onChanged;
  final int? lessonIndex;
  final bool standalone;
  final VoidCallback? onOpenSyllabus;
  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final runnerKey = GlobalKey<PyodideRunnerState>();
  late int index;
  late final TextEditingController controller;
  String output = '';
  String? friendlyError;
  int hintCount = 0;
  bool passed = false;
  bool runnerReady = false;
  bool running = false;

  @override
  void initState() {
    super.initState();
    index =
        widget.lessonIndex ??
        widget.learner.selectedLesson.clamp(0, lessons.length - 1).toInt();
    controller = TextEditingController(text: _practiceExample(index));
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  ContentTask? _latestFinishedQnaTask() {
    final tasks = activeContentPack?.tasks ?? const <ContentTask>[];
    for (var i = tasks.length - 1; i >= 0; i--) {
      final t = tasks[i];
      if (t.hasQna &&
          t.practicals.isNotEmpty &&
          widget.learner.isTopicFinished(t)) {
        return t;
      }
    }
    return null;
  }

  int? _latestFinishedIndex() {
    final tasks = activeContentPack?.tasks ?? const <ContentTask>[];
    final count = tasks.isNotEmpty ? tasks.length : lessons.length;
    for (var i = count - 1; i >= 0; i--) {
      if (tasks.isNotEmpty &&
          i < tasks.length &&
          (!tasks[i].hasQna || tasks[i].practicals.isEmpty)) {
        continue;
      }
      if (widget.learner.isTopicFinishedByIndex(i)) {
        return i.clamp(0, lessons.length - 1).toInt();
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final finishedQnaTask = _latestFinishedQnaTask();
    final bool topicUnlocked;
    int effectiveIdx = index;
    if (widget.standalone) {
      topicUnlocked = widget.learner.isTopicFinishedByIndex(index);
    } else if (finishedQnaTask != null) {
      final tasks = activeContentPack?.tasks ?? const <ContentTask>[];
      final tIdx = tasks.indexWhere((t) => t.id == finishedQnaTask.id);
      if (tIdx >= 0) {
        effectiveIdx = tIdx.clamp(0, lessons.length - 1).toInt();
      }
      topicUnlocked = true;
    } else {
      final finished = _latestFinishedIndex();
      if (finished != null) {
        effectiveIdx = finished;
        topicUnlocked = true;
      } else {
        topicUnlocked = false;
      }
    }

    if (!topicUnlocked) {
      final lockedContent = SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 42,
                  color: context.appMuted,
                ),
                const SizedBox(height: 14),
                Text(
                  'Finish a topic to unlock Q&A',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.appText,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Complete the brief lessons and demos in a topic first, then come back here for training questions.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.appMuted,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                if (widget.standalone)
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: success,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text('Back to Topic'),
                  )
                else if (widget.onOpenSyllabus != null)
                  FilledButton(
                    onPressed: widget.onOpenSyllabus,
                    style: FilledButton.styleFrom(
                      backgroundColor: success,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                    child: const Text('Open Syllabus'),
                  ),
              ],
            ),
          ),
        ),
      );
      if (widget.standalone) {
        return Scaffold(
          appBar: AppBar(title: const Text('Practice')),
          body: lockedContent,
        );
      }
      return lockedContent;
    }

    if (effectiveIdx != index) {
      index = effectiveIdx;
      controller.text = _practiceExample(effectiveIdx);
    }
    final lesson = lessons[index];
    final body = SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          if (!widget.standalone) ...[
            Text(
              'Daily practice',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                color: context.appText,
              ),
            ),
            if (finishedQnaTask != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.appSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: success.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: success.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.quiz_outlined,
                        color: success,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${finishedQnaTask.title} · Q&A Ready',
                            style: TextStyle(
                              color: context.appText,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${finishedQnaTask.practicals.where((q) => widget.learner.passedPracticalQuestions.contains(q.id)).length}/${finishedQnaTask.practicals.length} questions passed from this completed topic',
                            style: TextStyle(
                              color: context.appMuted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => QuestionPracticeScreen(
                            learner: widget.learner,
                            task: finishedQnaTask,
                            onChanged: widget.onChanged,
                            onAskTutor: (_) => Navigator.of(context).pop(),
                          ),
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: success,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                      ),
                      child: const Text(
                        'Start Q&A',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
          const SizedBox(height: 8),
          Text(
            'EXERCISE  ·  ${lesson.id}',
            style: TextStyle(
              color: primary,
              fontSize: 11,
              letterSpacing: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _prompt(index),
            style: TextStyle(
              fontSize: 19,
              height: 1.35,
              fontWeight: FontWeight.w800,
              color: context.appText,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: codeColor,
              borderRadius: BorderRadius.circular(15),
            ),
            padding: const EdgeInsets.all(14),
            child: TextField(
              controller: controller,
              minLines: 7,
              maxLines: 12,
              keyboardType: TextInputType.multiline,
              style: const TextStyle(
                color: Color(0xFFEAF0F8),
                fontFamily: 'monospace',
                fontSize: 15,
                height: 1.5,
              ),
              cursorColor: accent,
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'Write Python here',
                hintStyle: TextStyle(color: Colors.white38),
                labelText: 'Python editor',
                labelStyle: TextStyle(color: Colors.white54),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: running || !runnerReady ? null : _run,
                  icon: running
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.play_arrow_rounded),
                  label: Text(running ? 'Running…' : 'Run code'),
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: _showHint,
                icon: const Icon(Icons.lightbulb_outline_rounded),
                label: Text('Hint $hintCount/3'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(110, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Output',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: context.appText,
            ),
          ),
          const SizedBox(height: 7),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.appSurface,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: friendlyError != null
                    ? (context.isDarkMode
                          ? const Color(0xFF6E2A34)
                          : const Color(0xFFF3C6C2))
                    : context.appBorder,
              ),
            ),
            child: Text(
              output.isEmpty ? 'Your program output will appear here.' : output,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 14,
                height: 1.5,
                color: context.appText,
              ),
            ),
          ),
          if (friendlyError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(friendlyError!, style: const TextStyle(color: error)),
            ),
          const SizedBox(height: 18),
          Text(
            'Checks',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: context.appText,
            ),
          ),
          const SizedBox(height: 8),
          _TestRow(
            label: 'Program runs without an error',
            passed: output.isNotEmpty && friendlyError == null,
          ),
          _TestRow(label: 'Output matches this lesson', passed: passed),
          if (passed)
            Container(
              margin: const EdgeInsets.only(top: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.isDarkMode
                    ? const Color(0xFF173C35)
                    : const Color(0xFFE7F5EE),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: success),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Nice work! Your code passed.',
                      style: TextStyle(
                        color: context.isDarkMode
                            ? const Color(0xFF86E3B8)
                            : const Color(0xFF206543),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await widget.learner.awardExercise(
                        '${lesson.id}-EX',
                        hintCount: hintCount,
                      );
                      widget.onChanged();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Practice complete · XP added'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                    child: const Text('+ XP'),
                  ),
                ],
              ),
            ),
          if (!passed && (widget.learner.failures['${lesson.id}-EX'] ?? 0) >= 3)
            TextButton(
              onPressed: _showSolution,
              child: const Text('See worked example'),
            ),
          const SizedBox(height: 20),
          if (!widget.standalone)
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.auto_awesome_rounded,
                  color: streakColor,
                ),
                title: Text(
                  widget.learner.dueReviews == 0
                      ? 'No review items due'
                      : '${widget.learner.dueReviews} quick reviews',
                ),
                subtitle: const Text('Review a finished lesson'),
                onTap: () => _review(context),
              ),
            ),
        ],
      ),
    );
    final runnerStack = Stack(
      fit: StackFit.expand,
      children: [
        body,
        Positioned(
          left: 0,
          bottom: 0,
          child: IgnorePointer(
            child: PyodideRunner(
              key: runnerKey,
              onReady: (ready) {
                if (mounted && runnerReady != ready) {
                  setState(() => runnerReady = ready);
                }
              },
            ),
          ),
        ),
      ],
    );
    return widget.standalone
        ? Scaffold(
            appBar: AppBar(title: const Text('Try it')),
            body: runnerStack,
          )
        : runnerStack;
  }

  String _practiceExample(int lessonIndex) {
    for (final task in activeContentPack?.tasks ?? const <ContentTask>[]) {
      if (task.id == lessons[lessonIndex].id && task.examples.isNotEmpty) {
        return task.examples.first['code'] ?? lessons[lessonIndex].example;
      }
    }
    return lessons[lessonIndex].example;
  }

  String _expectedExampleOutput(int lessonIndex) {
    for (final task in activeContentPack?.tasks ?? const <ContentTask>[]) {
      if (task.id == lessons[lessonIndex].id && task.examples.isNotEmpty) {
        return task.examples.first['output'] ?? '';
      }
    }
    const outputs = {
      'L1-01': 'Hello, Python!\n',
      'L1-02': 'Good morning, Asha!\n',
      'L1-03': 'You can do this!\n',
      'L1-04': 'Asha\n',
      'L1-05': '30\n',
      'L1-06': 'Welcome, Asha!\n',
      'L1-07': 'int\n',
      'L1-08': 'True\n',
      'L1-09': 'Take an umbrella\n',
      'L1-10': 'Great work!\n',
      'L1-11': 'True\n',
      'L1-12': 'Mon\nTue\nWed\n',
      'L1-13': '1\n2\n3\n',
      'L1-14': 'Try again\nTry again\nTry again\n',
      'L1-15': '1\n2\n3\n',
      'L1-16': 'Try a higher number\n',
    };
    return outputs[lessons[lessonIndex].id] ?? '';
  }

  String _prompt(int lessonIndex) {
    for (final task in activeContentPack?.tasks ?? const <ContentTask>[]) {
      if (task.id == lessons[lessonIndex].id) {
        final codeQuestions = task.practicals.where(
          (item) => item.type == 'code',
        );
        if (codeQuestions.isNotEmpty) return codeQuestions.last.prompt;
      }
    }
    return 'Run the example for “${lessons[lessonIndex].title}”. Then change one value and run it again.';
  }

  Future<void> _run() async {
    final source = controller.text;
    final runner = runnerKey.currentState;
    if (runner == null || !runnerReady) {
      setState(() {
        friendlyError =
            'The offline Python runtime is preparing. Try again in a moment.';
      });
      return;
    }
    setState(() {
      running = true;
      friendlyError = null;
    });
    final result = await runner.run(source);
    final expected = _expectedExampleOutput(
      index,
    ).trim().replaceAll('\r\n', '\n');
    final actual = result.stdout.trim().replaceAll('\r\n', '\n');
    final codeRun = CodeRunResult(
      stdout: result.stdout,
      stderr: result.stderr,
      timedOut: result.timedOut,
      executionError: result.executionError,
    );
    const evaluator = AnswerEvaluator();
    final evaluated = evaluator.evaluate(
      PracticalItem(
        id: 'editor-run',
        type: 'code',
        prompt: 'Run the current task.',
        tests: [
          {'stdout': expected},
        ],
      ),
      source,
      runResult: CodeRunResult(
        stdout: actual,
        stderr: codeRun.stderr,
        timedOut: codeRun.timedOut,
        executionError: codeRun.executionError,
      ),
    );
    final correct = evaluated.isCorrect;
    setState(() {
      output = result.stdout;
      friendlyError =
          result.executionError ??
          (result.stderr.isEmpty ? null : result.stderr);
      passed = correct;
      running = false;
    });
    if (friendlyError != null || result.timedOut || !passed) {
      await widget.learner.recordFailure('${lessons[index].id}-EX');
    }
    widget.onChanged();
  }

  void _showHint() {
    if (hintCount >= 3) return;
    setState(() => hintCount++);
    final hints = [
      'Start by reading the example from top to bottom.',
      'Keep the quotes and parentheses balanced.',
      'Try running the starter code first, then edit one small part.',
    ];
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Hint $hintCount of 3'),
        content: Text(hints[hintCount - 1]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  void _showSolution() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Worked example',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: context.appText,
            ),
          ),
          const SizedBox(height: 12),
          SelectableText(
            lessons[index].example,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 15),
          ),
          const SizedBox(height: 16),
        ],
      ),
    ),
  );
  void _review(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) =>
        _ReviewSheet(learner: widget.learner, onChanged: widget.onChanged),
  );
}

class _TestRow extends StatelessWidget {
  const _TestRow({required this.label, required this.passed});
  final String label;
  final bool passed;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Icon(
          passed
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 19,
          color: passed ? success : const Color(0xFF9CA8B7),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(label, style: TextStyle(color: context.appText)),
        ),
      ],
    ),
  );
}

class _ReviewSheet extends StatefulWidget {
  const _ReviewSheet({required this.learner, required this.onChanged});
  final LearnerState learner;
  final VoidCallback onChanged;
  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  int cursor = 0;
  @override
  Widget build(BuildContext context) {
    final due = lessons
        .where(
          (l) =>
              widget.learner.completed.contains(l.id) &&
              !widget.learner.seenReviews.contains(l.id),
        )
        .toList();
    if (due.isEmpty) {
      return const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'You’re all caught up. Finish a lesson and it will appear here.',
          ),
        ),
      );
    }
    final lesson = due[cursor.clamp(0, due.length - 1).toInt()];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick review  ·  ${cursor + 1} of ${due.length}',
              style: const TextStyle(
                color: primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              lesson.title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: context.appText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              lesson.summary,
              style: TextStyle(height: 1.45, color: context.appMuted),
            ),
            const SizedBox(height: 14),
            _CodeCard(code: lesson.example),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  await widget.learner.completeReview(lesson.id);
                  widget.onChanged();
                  if (cursor + 1 >= due.length) {
                    if (context.mounted) Navigator.pop(context);
                  } else {
                    setState(() => cursor++);
                  }
                },
                child: const Text('I remember this · +5 XP'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TutorMessage {
  _TutorMessage(this.isUser, this.text, {this.loading = false, this.source});
  final bool isUser;
  String text;
  bool loading;
  String? source;
}

class TutorScreen extends StatefulWidget {
  const TutorScreen({
    super.key,
    required this.learner,
    required this.lessonIndex,
    this.initialQuestion,
  });
  final LearnerState learner;
  final int lessonIndex;
  final String? initialQuestion;

  @override
  State<TutorScreen> createState() => _TutorScreenState();
}

class _TutorScreenState extends State<TutorScreen> {
  final tutor = OnDeviceTutor();
  final input = TextEditingController();
  final scrollController = ScrollController();
  late final List<_TutorMessage> messages;
  bool enabled = true;
  bool preparing = false;
  bool generating = false;
  double progress = 0;
  String? statusMessage;
  late final AppLifecycleListener lifecycleListener;
  Timer? unloadTimer;

  @override
  void initState() {
    super.initState();
    lifecycleListener = AppLifecycleListener(onStateChange: _handleLifecycle);
    input.text = widget.initialQuestion ?? '';
    messages = [
      _TutorMessage(
        false,
        'Hey ${widget.learner.username}, I’m ${widget.learner.buddyName} — your 100% local Python assistant. Works completely offline & online with zero external API keys.',
        source: tutor.activeModeLabel,
      ),
    ];
    tutor.tryAutoLoadLocalModel().then((loaded) {
      if (!mounted) return;
      if (loaded) {
        setState(() {
          statusMessage = null;
          if (messages.isNotEmpty) {
            messages.first.source = tutor.activeModeLabel;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    lifecycleListener.dispose();
    unloadTimer?.cancel();
    input.dispose();
    scrollController.dispose();
    tutor.close();
    super.dispose();
  }

  void _handleLifecycle(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unloadTimer?.cancel();
      unloadTimer = null;
      return;
    }
    if (state == AppLifecycleState.paused) {
      unloadTimer?.cancel();
      unloadTimer = Timer(const Duration(minutes: 2), () async {
        await tutor.unload();
        if (!mounted) return;
        setState(() {
          statusMessage =
              'The on-device model is paused to save memory. Tap download icon to load it again.';
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lesson = lessons[widget.lessonIndex];
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [primary, Color(0xFF9A73F8)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Python tutor',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        actions: [
          if (!tutor.isReady && !preparing)
            IconButton(
              tooltip: 'Download offline AI model',
              onPressed: _enableTutor,
              icon: const Icon(Icons.download_rounded, color: AppColors.orange),
            ),
          IconButton(
            tooltip: 'Customize tutor',
            onPressed: _customizeTutor,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: context.isDarkMode
                  ? const Color(0xFF302B50)
                  : const Color(0xFFEDEBFF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  tutor.isReady
                      ? Icons.phonelink_lock_rounded
                      : Icons.auto_awesome_rounded,
                  color: tutor.isReady ? primary : AppColors.orange,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${widget.learner.buddyName} · ${tutor.activeModeLabel}',
                    style: TextStyle(
                      color: context.appText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const Icon(
                  Icons.check_circle_rounded,
                  color: success,
                  size: 17,
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: context.appSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.appBorder),
            ),
            child: Row(
              children: [
                const Icon(Icons.menu_book_rounded, size: 17, color: primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Learning: ${lesson.title}',
                    style: TextStyle(
                      color: context.appText,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                Icon(
                  Icons.edit_note_rounded,
                  size: 20,
                  color: context.appMuted,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              itemCount:
                  messages.length +
                  (messages.length == 1 && !preparing ? 1 : 0),
              itemBuilder: (context, index) {
                if (index < messages.length) {
                  return _TutorBubble(message: messages[index]);
                }
                return _suggestions();
              },
            ),
          ),
          if (preparing) _preparingStatus(),
          if (statusMessage != null && !preparing)
            _TutorStatus(message: statusMessage!, onRetry: _enableTutor),
          if (!tutor.isReady && !preparing && messages.length <= 2)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: InkWell(
                onTap: _enableTutor,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: context.isDarkMode
                        ? const Color(0xFF23253A)
                        : const Color(0xFFF1F3FB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: context.appBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.bolt_rounded,
                        color: AppColors.orange,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Optional: Download an on-device AI model',
                          style: TextStyle(
                            color: context.appMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 12),
                    ],
                  ),
                ),
              ),
            ),
          _composer(),
        ],
      ),
    );
  }

  Widget _suggestions() => Padding(
    padding: const EdgeInsets.only(left: 42, top: 10, bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Try asking',
          style: TextStyle(
            color: context.appMuted,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _SuggestionChip(
              label: 'Explain this simply',
              onTap: () => _sendPreset(
                'Explain ${lessons[widget.lessonIndex].title} in simple words with one short example.',
              ),
            ),
            _SuggestionChip(
              label: 'Give me a hint',
              onTap: () => _sendPreset(
                'Give me one small hint for ${lessons[widget.lessonIndex].title}. Do not show the full answer yet.',
              ),
            ),
            _SuggestionChip(
              label: 'Show a practice idea',
              onTap: () => _sendPreset(
                'Give me a tiny practice challenge about ${lessons[widget.lessonIndex].title}.',
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _preparingStatus() => Padding(
    padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
    child: Column(
      children: [
        Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                progress > 0
                    ? 'Downloading on-device tutor · ${(progress * 100).round()}%'
                    : 'Preparing ${widget.learner.buddyName}…',
                style: TextStyle(color: context.appMuted, fontSize: 13),
              ),
            ),
          ],
        ),
        if (progress > 0)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(
              value: progress,
              color: primary,
              backgroundColor: context.appSubtle,
            ),
          ),
      ],
    ),
  );

  Widget _composer() => SafeArea(
    top: false,
    child: Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: context.appSurface,
        border: Border(top: BorderSide(color: context.appBorder)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: input,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText:
                    'Ask ${widget.learner.buddyName} anything about Python…',
                filled: true,
                fillColor: context.isDarkMode
                    ? const Color(0xFF242844)
                    : const Color(0xFFF5F4FA),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: 'Send question',
            onPressed: enabled && !generating ? _send : null,
            icon: const Icon(Icons.arrow_upward_rounded),
            style: IconButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: context.isDarkMode
                  ? const Color(0xFF2E3352)
                  : const Color(0xFFD6D4E1),
              minimumSize: const Size(48, 48),
            ),
          ),
        ],
      ),
    ),
  );

  Future<void> _enableTutor() async {
    final consent = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.phonelink_lock_rounded,
          color: primary,
          size: 34,
        ),
        title: const Text('Set up your private AI tutor?'),
        content: const Text(
          'The app chooses a compact coding model for this phone, then downloads it once over Wi-Fi. Model questions and streamed replies run on-device. The model is checked with SHA-256 before it is opened.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Download model'),
          ),
        ],
      ),
    );
    if (consent != true || !mounted) return;
    setState(() {
      preparing = true;
      statusMessage = null;
      progress = 0;
    });
    try {
      await tutor.prepare(
        customInstructions: widget.learner.tutorInstructions,
        onProgress: (value) {
          if (mounted) setState(() => progress = value);
        },
      );
      if (!mounted) return;
      setState(() {
        enabled = true;
        preparing = false;
        statusMessage = null;
      });
    } catch (error) {
      if (!mounted) return;
      final cleanMsg = error
          .toString()
          .replaceAll('StateError: ', '')
          .replaceAll('Exception: ', '')
          .replaceAll('HttpException: ', '')
          .trim();
      setState(() {
        preparing = false;
        statusMessage = cleanMsg.isNotEmpty
            ? cleanMsg
            : 'Could not prepare the local AI model. Check your connection and free storage, confirm Android 11 or newer, then retry.';
      });
    }
  }

  void _sendPreset(String text) {
    input.text = text;
    _send();
  }

  Future<void> _send() async {
    final question = input.text.trim();
    if (!enabled || generating || question.isEmpty) return;
    final progressIndex = widget.lessonIndex
        .clamp(0, lessons.length - 1)
        .toInt();
    final progressLesson = lessons[progressIndex];
    final attempt = messages.where((message) => message.isUser).length + 1;
    final recentConversation = messages
        .skip(messages.length > 6 ? messages.length - 6 : 0)
        .map(
          (message) =>
              '${message.isUser ? 'Learner' : widget.learner.buddyName}: ${message.text}',
        )
        .toList(growable: false);
    final retrievedChunks = LessonRetriever.fromPack(
      activeContentPack,
      lessonGuides,
    ).retrieve(question, currentTaskId: progressLesson.id);
    final retrievedContext = retrievedChunks
        .map((chunk) => '${chunk.title}: ${chunk.text}')
        .join('\n\n');
    var preparedExample = progressLesson.example;
    for (final task in activeContentPack?.tasks ?? const <ContentTask>[]) {
      if (task.id == progressLesson.id && task.examples.isNotEmpty) {
        preparedExample = task.examples.first['code'] ?? preparedExample;
      }
    }
    final levelMatch = RegExp(r'^L(\d+)-').firstMatch(progressLesson.id);
    final level = int.tryParse(levelMatch?.group(1) ?? '') ?? 1;
    final unlockedConcepts = <String>{
      for (final lesson in lessons)
        if (widget.learner.completed.contains(lesson.id)) lesson.title,
      progressLesson.title,
    }.toList();
    input.clear();
    setState(() {
      generating = true;
      messages.add(_TutorMessage(true, question));
      messages.add(_TutorMessage(false, '', loading: true));
    });
    _scrollToBottom();
    final response = StringBuffer();
    try {
      await for (final token in tutor.ask(
        question: question,
        level: level,
        module: progressLesson.module,
        unlockedConcepts: unlockedConcepts,
        customInstructions: widget.learner.tutorInstructions,
        attempt: attempt,
        preparedExample: preparedExample,
        retrievedLessonContext: retrievedContext,
        recentConversation: recentConversation,
        learnerName: widget.learner.username,
        buddyName: widget.learner.buddyName,
        language: widget.learner.language,
        contentPack: activeContentPack,
        guides: lessonGuides,
        skillLevel: widget.learner.pythonLevel,
      )) {
        response.write(token);
        if (!mounted) return;
        setState(() {
          messages.last.text = response.toString();
          messages.last.source = tutor.lastAnswerSource;
          messages.last.loading = false;
        });
        _scrollToBottom();
      }
      if (response.isEmpty && mounted) {
        messages.last.text =
            'I couldn’t create a reply. Try asking in a different way.';
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          messages.last.text =
              'The on-device model could not answer that. You can retry or ask a shorter question.';
          messages.last.loading = false;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          generating = false;
          messages.last.loading = false;
        });
      }
      _scrollToBottom();
    }
  }

  Future<void> _customizeTutor() async {
    final controller = TextEditingController(
      text: widget.learner.tutorInstructions,
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Local AI Tutor Settings'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.appSubtle,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.appBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          tutor.isReady
                              ? Icons.memory_rounded
                              : Icons.offline_bolt_rounded,
                          size: 18,
                          color: tutor.isReady
                              ? AppColors.green
                              : AppColors.violet,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tutor.isReady
                                ? 'On-Device LLM Active'
                                : 'Local Python Engine Active',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tutor.isReady
                          ? 'Running locally via GGUF (${tutor.selectedModel?.fileName ?? 'cached'}). Works identically online & offline.'
                          : 'Runs locally with zero external API keys. Optionally download the on-device GGUF model from the top bar for open-ended LLM answers.',
                      style: TextStyle(fontSize: 11.5, color: context.appMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Teaching Style',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: controller,
                maxLines: 3,
                maxLength: 240,
                decoration: const InputDecoration(
                  hintText: 'e.g. Give short hints first, then an example.',
                  border: OutlineInputBorder(),
                ),
              ),
              Wrap(
                spacing: 6,
                children: [
                  _PreferenceChip(
                    label: 'Short answers',
                    onTap: () => controller.text =
                        'Keep answers short and use simple words.',
                  ),
                  _PreferenceChip(
                    label: 'More examples',
                    onTap: () => controller.text =
                        'Use extra everyday examples step by step.',
                  ),
                  _PreferenceChip(
                    label: 'Hints first',
                    onTap: () => controller.text =
                        'Give hints before showing a full solution.',
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      widget.learner.tutorInstructions = controller.text.trim();
      await widget.learner.save();
      if (mounted) setState(() {});
    }
    controller.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }
}

class _TutorBubble extends StatelessWidget {
  const _TutorBubble({required this.message});
  final _TutorMessage message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      mainAxisAlignment: message.isUser
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!message.isUser)
          Container(
            width: 30,
            height: 30,
            margin: const EdgeInsets.only(right: 8, top: 2),
            decoration: BoxDecoration(
              color: context.isDarkMode
                  ? const Color(0xFF302B50)
                  : const Color(0xFFEDEBFF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: primary,
              size: 17,
            ),
          ),
        Flexible(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 340),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: message.isUser ? primary : context.appSurface,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(17),
                topRight: const Radius.circular(17),
                bottomLeft: Radius.circular(message.isUser ? 17 : 5),
                bottomRight: Radius.circular(message.isUser ? 5 : 17),
              ),
              border: message.isUser
                  ? null
                  : Border.all(color: context.appBorder),
            ),
            child: message.loading && message.text.isEmpty
                ? SizedBox(
                    width: 38,
                    height: 18,
                    child: LinearProgressIndicator(
                      minHeight: 3,
                      color: primary,
                      backgroundColor: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHigh,
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!message.isUser &&
                          message.source != null &&
                          message.source!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            message.source!,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: message.source!.startsWith('Online')
                                  ? success
                                  : context.appMuted,
                            ),
                          ),
                        ),
                      SelectableText(
                        message.text,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: message.isUser ? Colors.white : context.appText,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    ),
  );
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ActionChip(
    label: Text(label),
    onPressed: onTap,
    backgroundColor: context.appSurface,
    side: BorderSide(color: context.appBorder),
    labelStyle: TextStyle(
      color: context.appText,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _PreferenceChip extends StatelessWidget {
  const _PreferenceChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ActionChip(
    label: Text(label),
    onPressed: onTap,
    backgroundColor: context.isDarkMode
        ? const Color(0xFF302B50)
        : const Color(0xFFEDEBFF),
    side: BorderSide.none,
    labelStyle: const TextStyle(
      color: primary,
      fontSize: 11,
      fontWeight: FontWeight.w700,
    ),
  );
}

class _TutorStatus extends StatelessWidget {
  const _TutorStatus({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: context.isDarkMode
          ? const Color(0xFF45262D)
          : const Color(0xFFFFF1EE),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        const Icon(Icons.info_outline_rounded, color: error, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: TextStyle(fontSize: 12, color: context.appText),
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.learner,
    required this.onChanged,
  });
  final LearnerState learner;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) {
    final days = List.generate(
      14,
      (i) => i < learner.streak && learner.streak > 0,
    );
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          Text(
            'Your profile',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: context.appText,
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: context.isDarkMode
                        ? const Color(0xFF263353)
                        : const Color(0xFFE6F0F9),
                    child: Text(
                      learner.username.isEmpty
                          ? 'P'
                          : learner.username[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        learner.username == 'friend'
                            ? 'Your name'
                            : learner.username,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: context.appText,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit your name',
                        onPressed: () => _editName(context),
                        icon: const Icon(Icons.edit_rounded, size: 18),
                      ),
                    ],
                  ),
                  Text(
                    learner.rank,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: context.appText,
                    ),
                  ),
                  Text(
                    '${learner.xp} XP earned',
                    style: TextStyle(color: context.appMuted),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _Stat(
                        value: '${learner.streak}',
                        label: 'day streak',
                        icon: Icons.local_fire_department_rounded,
                        color: streakColor,
                      ),
                      _Stat(
                        value: '${learner.completed.length}',
                        label: 'lessons',
                        icon: Icons.menu_book_rounded,
                        color: primary,
                      ),
                      _Stat(
                        value: '${learner.seenReviews.length}',
                        label: 'reviews',
                        icon: Icons.auto_awesome_rounded,
                        color: success,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const _SectionLabel('Streak calendar'),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: days
                    .map(
                      (active) => Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: active
                              ? (context.isDarkMode
                                    ? const Color(0xFF4D3319)
                                    : const Color(0xFFFFE5C8))
                              : (context.isDarkMode
                                    ? const Color(0xFF242844)
                                    : const Color(0xFFF0F3F7)),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(
                          active ? Icons.check_rounded : Icons.circle_outlined,
                          size: 17,
                          color: active
                              ? streakColor
                              : (context.isDarkMode
                                    ? const Color(0xFF4C5274)
                                    : const Color(0xFFCBD2DC)),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const _SectionLabel('Skills'),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(17),
              child: Column(
                children: [
                  _SkillBar(
                    name: 'Getting started',
                    value: (learner.completed.length / 3).clamp(0.0, 1.0),
                  ),
                  _SkillBar(
                    name: 'Variables and data',
                    value:
                        (learner.completed
                                    .where(
                                      (id) =>
                                          id.compareTo('L1-04') >= 0 &&
                                          id.compareTo('L1-07') <= 0,
                                    )
                                    .length /
                                4)
                            .clamp(0.0, 1.0),
                  ),
                  _SkillBar(
                    name: 'Decisions',
                    value:
                        (learner.completed
                                    .where(
                                      (id) =>
                                          id.compareTo('L1-08') >= 0 &&
                                          id.compareTo('L1-11') <= 0,
                                    )
                                    .length /
                                4)
                            .clamp(0.0, 1.0),
                  ),
                  _SkillBar(
                    name: 'Loops',
                    value:
                        (learner.completed
                                    .where((id) => id.compareTo('L1-12') >= 0)
                                    .length /
                                5)
                            .clamp(0.0, 1.0),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const _SectionLabel('Badges'),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Badge(
                    label: 'First steps',
                    earned: learner.completed.isNotEmpty,
                    icon: Icons.flag_rounded,
                  ),
                  _Badge(
                    label: 'Practice pal',
                    earned: learner.seenReviews.isNotEmpty,
                    icon: Icons.auto_awesome_rounded,
                  ),
                  _Badge(
                    label: 'Week streak',
                    earned: learner.streak >= 7,
                    icon: Icons.local_fire_department_rounded,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.tune_rounded, color: primary),
            title: const Text('Learning goal'),
            subtitle: Text('${learner.goal} · ${learner.dailyTime} a day'),
          ),
          ListTile(
            leading: const Icon(Icons.smart_toy_outlined, color: primary),
            title: const Text('Learning buddy'),
            subtitle: Text(learner.buddyName),
          ),
          ListTile(
            leading: const Icon(Icons.palette_outlined, color: primary),
            title: const Text('Appearance'),
            subtitle: const Text('Choose light, dark, or follow your device'),
            trailing: DropdownButton<ThemeMode>(
              value: learner.themeMode,
              dropdownColor: context.appSurface,
              onChanged: (mode) async {
                if (mode == null) return;
                learner.themeMode = mode;
                await learner.save();
                onChanged();
              },
              items: const [
                DropdownMenuItem(
                  value: ThemeMode.system,
                  child: Text('System'),
                ),
                DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editName(BuildContext context) async {
    final controller = TextEditingController(
      text: learner.username == 'friend' ? '' : learner.username,
    );
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('What should your tutor call you?'),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.words,
          maxLength: 24,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'First name or nickname',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) {
      learner.username = name.trim();
      await learner.save();
      onChanged();
    }
    controller.dispose();
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });
  final String value, label;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Icon(icon, color: color),
      const SizedBox(height: 5),
      Text(
        value,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: context.appText,
        ),
      ),
      Text(label, style: TextStyle(fontSize: 11, color: context.appMuted)),
    ],
  );
}

class _SkillBar extends StatelessWidget {
  const _SkillBar({required this.name, required this.value});
  final String name;
  final double value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: context.appText,
                ),
              ),
            ),
            Text(
              '${(value * 100).round()}%',
              style: TextStyle(color: context.appMuted),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 6,
            color: success,
            backgroundColor: context.appSubtle,
          ),
        ),
      ],
    ),
  );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.earned, required this.icon});
  final String label;
  final bool earned;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(
      icon,
      size: 17,
      color: earned
          ? streakColor
          : (context.isDarkMode ? const Color(0xFF7E86A6) : Colors.blueGrey),
    ),
    label: Text(label),
    backgroundColor: earned
        ? (context.isDarkMode
              ? const Color(0xFF3D2F1B)
              : const Color(0xFFFFF3E4))
        : (context.isDarkMode
              ? const Color(0xFF242844)
              : const Color(0xFFF0F3F6)),
    side: BorderSide(
      color: context.isDarkMode
          ? (earned ? const Color(0xFF5E492B) : context.appBorder)
          : (earned ? const Color(0xFFFFE0B8) : const Color(0xFFE2E7EE)),
    ),
    labelStyle: TextStyle(
      color: earned
          ? (context.isDarkMode ? const Color(0xFFFFD36A) : ink)
          : (context.isDarkMode ? const Color(0xFF9CA4C2) : Colors.blueGrey),
      fontWeight: FontWeight.w600,
    ),
  );
}
