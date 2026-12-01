import 'dart:async';
import 'content_pack.dart';
import 'answer_evaluator.dart';
import 'lesson_content.dart';
import 'lesson_retriever.dart';

/// Result produced by the built-in, rule-based Python teaching mode.
class TeachingFeedback {
  const TeachingFeedback({
    required this.isCorrect,
    required this.headline,
    required this.explanation,
    this.suggestedCode,
    this.tip,
    this.detectedError,
  });

  final bool isCorrect;
  final String headline;
  final String explanation;
  final String? suggestedCode;
  final String? tip;
  final String? detectedError;
}

/// Rule-based teaching support for Python practice and code diagnostics.
/// This is application logic, not a generative AI model. Optional model
/// inference is provided separately by the on-device tutor runtime.
class PythonTeachingMode {
  const PythonTeachingMode();

  /// Analyzes a practical answer or code submission with detailed diagnostics.
  TeachingFeedback analyzeSubmission({
    required PracticalItem question,
    required String userResponse,
    required String userName,
    CodeRunResult? runResult,
  }) {
    final cleanName = userName.trim().isEmpty ? 'friend' : userName.trim();
    final trimmed = userResponse.trim();

    // 1. Check Multiple Choice or Yes/No
    if (question.type == 'yesNo' || question.type == 'multipleChoice') {
      final expected = (question.answer ?? '').trim().toLowerCase();
      final actual = trimmed.toLowerCase();
      final correct = expected == actual;

      if (correct) {
        return TeachingFeedback(
          isCorrect: true,
          headline: 'Spot on, $cleanName! 🌟',
          explanation:
              question.aiExplanation ??
              'Great work! You correctly identified the right concept for this scenario.',
          tip:
              'Building rock-solid fundamentals makes advanced Python intuitive.',
        );
      } else {
        return TeachingFeedback(
          isCorrect: false,
          headline: 'Not quite, $cleanName — let’s break it down! 💡',
          explanation:
              question.aiExplanation ??
              'Review the question carefully. Think about how Python evaluates this condition or data structure.',
          tip:
              'Remember: Python syntax prioritizes readability and clear intent.',
        );
      }
    }

    // 2. Short Answer analysis
    if (question.type == 'shortAnswer') {
      final expected = (question.answer ?? '').trim().toLowerCase();
      final actual = trimmed.toLowerCase();
      final keywords = question.requiredKeywords
          .map((k) => k.toLowerCase())
          .toList();

      final hasKeywords =
          keywords.isEmpty || keywords.every((kw) => actual.contains(kw));
      final wordsExpected = expected.split(RegExp(r'\s+')).toSet();
      final wordsActual = actual.split(RegExp(r'\s+')).toSet();
      final overlap = wordsExpected.intersection(wordsActual).length;
      final similarity = wordsExpected.isEmpty
          ? 1.0
          : overlap / wordsExpected.length;

      final isCorrect =
          (similarity >= 0.5 || actual == expected) && hasKeywords;

      if (isCorrect) {
        return TeachingFeedback(
          isCorrect: true,
          headline: 'Excellent answer, $cleanName! 🚀',
          explanation:
              question.aiExplanation ??
              'You captured the core Python concept accurately.',
          tip:
              'Being able to explain code in plain English is the hallmark of a true Pythonista.',
        );
      } else {
        final missing = keywords.where((kw) => !actual.contains(kw)).toList();
        final hint = missing.isNotEmpty
            ? 'Make sure to mention "${missing.join('", "')}".'
            : 'Try focusing on the main purpose explained in the lesson.';
        return TeachingFeedback(
          isCorrect: false,
          headline: 'Almost there, $cleanName! 🔍',
          explanation: 'Your explanation is missing a key detail. $hint',
          tip:
              question.aiExplanation ??
              'Precision in terminology helps when reading official Python docs.',
        );
      }
    }

    // 3. Code & Fix-The-Bug Analysis
    if (question.type == 'code' || question.type == 'fixTheBug') {
      if (runResult == null) {
        return TeachingFeedback(
          isCorrect: false,
          headline: 'Awaiting execution, $cleanName! ⏳',
          explanation:
              'Tap "Run and check" to execute your Python code in our offline engine.',
        );
      }

      // Check for syntax or runtime errors
      if (runResult.timedOut) {
        return TeachingFeedback(
          isCorrect: false,
          headline: 'Execution Timed Out! ⏱️',
          explanation:
              'Your code took too long to run. Check for infinite loops (like `while True:` without a break condition).',
          tip:
              'Ensure every loop has a clear progression towards its exit condition.',
        );
      }

      final stderr = runResult.stderr.trim();
      final executionError = runResult.executionError ?? '';
      final fullError = '$stderr\n$executionError'.trim();

      if (fullError.isNotEmpty) {
        return _diagnosePythonError(
          code: trimmed,
          error: fullError,
          userName: cleanName,
          question: question,
        );
      }

      // Compare output with expected test cases
      final test = question.tests.isNotEmpty ? question.tests.first : null;
      final expectedStdout = (test?['stdout']?.toString() ?? '').trim();
      final actualStdout = runResult.stdout.trim();

      if (_normalizeOutput(expectedStdout) == _normalizeOutput(actualStdout)) {
        return TeachingFeedback(
          isCorrect: true,
          headline: 'Brilliant work, $cleanName! Code executed flawlessly! 🎉',
          explanation:
              'Your code produced the exact expected output:\n```\n$actualStdout\n```',
          tip:
              'Writing clean code that passes tests on the first try is fantastic discipline.',
        );
      } else {
        return _diagnoseMismatch(
          code: trimmed,
          actual: actualStdout,
          expected: expectedStdout,
          userName: cleanName,
          question: question,
        );
      }
    }

    return TeachingFeedback(
      isCorrect: false,
      headline: 'Review needed, $cleanName',
      explanation: 'Please check your submission and try again.',
    );
  }

  /// Diagnoses Python syntax and runtime errors with beginner-friendly advice.
  TeachingFeedback _diagnosePythonError({
    required String code,
    required String error,
    required String userName,
    PracticalItem? question,
  }) {
    String headline = 'Let’s fix this error, $userName! 🛠️';
    String explanation = '';
    String? tip;
    String? suggestedCode;

    if (error.contains('SyntaxError')) {
      headline = 'Syntax Alert, $userName! ⚠️';
      if (code.contains('def ') && !code.contains(':')) {
        explanation =
            'You declared a function with `def`, but forgot the trailing colon `:` at the end of the line.';
        tip =
            'In Python, header statements (`def`, `if`, `for`, `while`, `class`) always end with a colon `:`.';
      } else if (code.contains('if ') && !code.contains(':')) {
        explanation =
            'Your `if` statement is missing a colon `:` at the end of the condition.';
        tip = 'Conditionals in Python must end with `:`.';
      } else if (code.contains('for ') && !code.contains(':')) {
        explanation =
            'Your `for` loop statement needs a colon `:` before the indented block.';
      } else if (code.contains('=') &&
          !code.contains('==') &&
          (code.contains('if ') || code.contains('elif '))) {
        explanation =
            'You used a single `=` inside a condition. In Python, `=` assigns a variable, while `==` checks for equality.';
        tip = 'Use `x == y` to compare values in `if` checks.';
      } else {
        explanation =
            'Python encountered a SyntaxError. Check for missing parentheses, quotes, or colons on lines leading up to the error.';
      }
    } else if (error.contains('IndentationError')) {
      headline = 'Indentation Needs Attention, $userName! 📐';
      explanation =
          'Python relies strictly on indentation to structure code blocks. Make sure statements inside functions, loops, or `if` blocks are indented with 4 spaces.';
      tip =
          'Avoid mixing tabs and spaces; standard PEP 8 uses 4 spaces per indent level.';
    } else if (error.contains('NameError')) {
      final match = RegExp(r"name '(\w+)' is not defined").firstMatch(error);
      final varName = match != null ? match.group(1) : 'a variable';
      headline = 'Undefined Name: $varName 🔍';
      explanation =
          'Python cannot find `$varName`. Make sure it was created before this line, and check for typos or capitalization (Python is case-sensitive: `age` is different from `Age`).';
    } else if (error.contains('TypeError')) {
      if (error.contains('can only concatenate str') ||
          error.contains('unsupported operand type')) {
        headline = 'Type Mismatch, $userName! 🧩';
        explanation =
            'You tried to combine different data types (like adding a string and an integer directly). Convert numbers using `str()` or use an f-string: `f"Result: {val}"`.';
        tip =
            'Python does not automatically coerce integers to strings in concatenation.';
      } else {
        headline = 'TypeError Detected! 🧩';
        explanation =
            'A function or operator was called with an unexpected data type. Review the values being passed.';
      }
    } else if (error.contains('IndexError')) {
      headline = 'Index Out of Range! 📏';
      explanation =
          'You tried to access an element past the end of a list or string. Remember that Python uses 0-based indexing: a list with 3 items has indices 0, 1, and 2.';
      tip =
          'Use `len(my_list)` to verify how many elements exist before indexing.';
    } else if (error.contains('ZeroDivisionError')) {
      headline = 'Division by Zero! ⚡';
      explanation =
          'You divided a number by zero. Ensure your divisor variable is checked before performing division.';
    } else {
      explanation =
          'Python reported the following issue during execution:\n`$error`\nReview the line indicated in the traceback.';
    }

    return TeachingFeedback(
      isCorrect: false,
      headline: headline,
      explanation: explanation,
      suggestedCode: suggestedCode,
      tip:
          tip ??
          'Python tip: Read tracebacks from bottom to top to identify the root cause.',
      detectedError: error,
    );
  }

  /// Diagnoses output mismatches when code runs without crashing but output differs.
  TeachingFeedback _diagnoseMismatch({
    required String code,
    required String actual,
    required String expected,
    required String userName,
    PracticalItem? question,
  }) {
    String headline = 'Close, $userName! Check the output 🎯';
    String explanation =
        'Your code ran cleanly, but the output did not match what the challenge expects.\n\n'
        '• **Your Output:** `${actual.isEmpty ? "(empty / no output)" : actual}`\n'
        '• **Expected:** `$expected`';

    String tip =
        'Check whether extra spaces, uppercase letters, or formatting differed.';

    // Common scenario: user created a tuple instead of list
    if (code.contains('(') &&
        code.contains(')') &&
        !code.contains('[') &&
        (question?.prompt.toLowerCase().contains('list') ?? false)) {
      explanation +=
          '\n\n💡 *Notice:* Parentheses `()` create an immutable **Tuple**, whereas square brackets `[]` create a **List**.';
      tip =
          'Use square brackets `[item1, item2, ...]` to define a Python list.';
    }

    // Common scenario: missing print statement
    if (actual.isEmpty && !code.contains('print(')) {
      explanation +=
          '\n\n💡 *Notice:* You calculated or defined the result, but didn\'t print it. Call `print(...)` to display the output.';
      tip =
          'In Python scripts, use `print(variable)` to output results to the console.';
    }

    return TeachingFeedback(
      isCorrect: false,
      headline: headline,
      explanation: explanation,
      tip: tip,
    );
  }

  /// Normalizes whitespace and line breaks for comparing stdout.
  String _normalizeOutput(String text) {
    return text
        .replaceAll('\r\n', '\n')
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .join('\n')
        .toLowerCase();
  }

  /// Checks whether a question is related to Python programming or coding.
  bool isPythonRelated(String prompt) {
    final p = prompt.toLowerCase().trim();
    if (p.isEmpty) return true;
    // Always allow short conversational / IDE / lesson follow-ups
    if (p.length < 30 &&
        (p.contains('hint') ||
            p.contains('help') ||
            p.contains('explain') ||
            p.contains('example') ||
            p.contains('code') ||
            p.contains('debug') ||
            p.contains('fix') ||
            p.contains('why') ||
            p.contains('how'))) {
      return true;
    }

    const codingKeywords = [
      'python', 'py', 'def ', 'class ', 'import ', 'print', 'input', 'str',
      'int', 'float', 'bool', 'list', 'tuple', 'set', 'dict', 'dictionary',
      'loop', 'for ', 'while ', 'if ', 'elif', 'else', 'range', 'break',
      'continue', 'function', 'return', 'lambda', 'comprehension', 'yield',
      'generator', 'iterator', 'decorator', 'context manager', 'with ',
      'open(', 'file', 'csv', 'json', 'regex', 're.', 'datetime', 'sqlite',
      'sql', 'api', 'http', 'requests', 'scrape', 'scraping', 'async', 'await',
      'thread', 'multiprocess', 'gil', 'pytest', 'unittest', 'assert', 'test',
      'debug', 'pdb', 'logging', 'pep 8', 'pep8', 'git', 'pip', 'venv',
      'error', 'exception', 'traceback', 'try', 'except', 'finally', 'raise',
      'syntax', 'indent', 'variable', 'operator', 'slice', 'string', 'f-string',
      'method', 'attribute', 'inherit', 'super(', 'self', 'init', 'dataclass',
      'type hint', 'typing', 'module', 'package', 'algorithm', 'sort', 'search',
      'recursion', 'fibonacci', 'factorial', 'palindrome', 'prime', 'django',
      'flask', 'fastapi', 'pandas', 'numpy', 'matplotlib', 'pytorch', 'scipy',
      'selenium', 'beautifulsoup', 'code', 'program', 'script', 'bug', 'output',
      'ide', 'compile', 'interpret', 'memory', 'big o', 'complexity', 'data',
      'array', 'stack', 'queue', 'tree', 'graph', 'hash', 'key', 'value',
    ];
    for (final kw in codingKeywords) {
      if (p.contains(kw)) return true;
    }
    // Check for Python code symbols inside the message
    if (RegExp(r'[\(\)\[\]\{\}:=]|->|==|!=|\b\w+\.\w+\(').hasMatch(prompt)) {
      return true;
    }
    // Clearly non-programming queries
    const offTopicKeywords = [
      'recipe', 'cook', 'weather', 'cricket', 'football score', 'movie review',
      'horoscope', 'astrology', 'stock price', 'politics', 'election', 'celebrity',
    ];
    for (final kw in offTopicKeywords) {
      if (p.contains(kw)) return false;
    }
    return true;
  }

  /// Streams a response from the built-in Python teaching mode.
  Stream<String> streamChat({
    required String prompt,
    required String userName,
    String? currentTopic,
    String? editorCode,
    String? terminalOutput,
    List<String> conversationHistory = const [],
    ContentPack? contentPack,
    Map<String, LessonGuide>? guides,
    String? skillLevel,
  }) async* {
    final response = generateResponse(
      prompt: prompt,
      userName: userName,
      currentTopic: currentTopic,
      editorCode: editorCode,
      terminalOutput: terminalOutput,
      conversationHistory: conversationHistory,
      contentPack: contentPack,
      guides: guides,
      skillLevel: skillLevel,
    );

    // Stream out words with realistic, responsive pace
    final words = response.split(' ');
    for (var i = 0; i < words.length; i++) {
      final chunk = i == words.length - 1 ? words[i] : '${words[i]} ';
      yield chunk;
      if (i % 4 == 0) {
        await Future.delayed(const Duration(milliseconds: 12));
      }
    }
  }

  /// Generates a comprehensive offline Python response using error diagnostics,
  /// built-in Python concepts/algorithms, and the 216-subtopic curriculum pack.
  String generateResponse({
    required String prompt,
    required String userName,
    String? currentTopic,
    String? editorCode,
    String? terminalOutput,
    List<String> conversationHistory = const [],
    ContentPack? contentPack,
    Map<String, LessonGuide>? guides,
    String? skillLevel,
  }) {
    final name = userName.trim().isEmpty ? 'friend' : userName.trim();
    final pLower = prompt.toLowerCase();

    if (!isPythonRelated(prompt) && (editorCode == null || editorCode.trim().isEmpty)) {
      return 'Hey $name! I’m your dedicated **Python programming assistant**.\n\n'
          'I specialize in Python concepts, syntax, debugging errors, algorithms, and projects. '
          'Ask me any Python question (for example: *"How do loops work?"*, *"Explain OOP classes"*, or paste a Python error)!';
    }

    // 1. Debug IDE code if provided
    if ((editorCode != null && editorCode.trim().isNotEmpty) &&
        (pLower.contains('debug') ||
            pLower.contains('fix') ||
            pLower.contains('error') ||
            pLower.contains('check my code') ||
            (terminalOutput != null && terminalOutput.contains('Error')))) {
      return _generateCodeDebugResponse(
        userName: name,
        code: editorCode,
        error: terminalOutput,
        userQuery: prompt,
      );
    }

    // 2. Diagnose error types or pasted Python code directly inside chat
    final errorDiagnosis = _diagnoseChatError(name, pLower, prompt);
    if (errorDiagnosis != null) return errorDiagnosis;

    // 3. Explicit multi-concept / core Python encyclopedic topics
    if (pLower.contains('list') && pLower.contains('tuple')) {
      return 'Hey $name! Here is the key distinction between **Lists** and **Tuples**:\n\n'
          '1. **Lists `[ ]` (Mutable):**\n'
          '   - You can add, remove, and change items after creation.\n'
          '   - Syntax: `fruits = ["apple", "banana"]`\n'
          '   - Add item: `fruits.append("cherry")`\n\n'
          '2. **Tuples `( )` (Immutable):**\n'
          '   - Locked upon creation; cannot be modified or resized.\n'
          '   - Syntax: `coordinates = (10, 20)`\n'
          '   - Great for fixed data, dictionary keys, and memory efficiency.\n\n'
          '💡 **Mental model:** Use lists for collections of things that change; use tuples for records whose shape never changes!';
    }

    if (pLower.contains('decorator') || pLower.contains('@wraps')) {
      return 'Hey $name! A **Decorator** in Python is simply a function that takes another function as an argument, extends or wraps its behavior, and returns a new function — without permanently modifying the original function.\n\n'
          '```python\n'
          'def my_decorator(func):\n'
          '    def wrapper():\n'
          '        print("🌟 Before function runs")\n'
          '        func()\n'
          '        print("🚀 After function runs")\n'
          '    return wrapper\n\n'
          '@my_decorator\n'
          'def greet():\n'
          '    print("Hello from $name!")\n\n'
          'greet()\n'
          '```\n'
          'The `@my_decorator` syntax is elegant syntactic sugar for `greet = my_decorator(greet)`. Common uses include logging, authentication, and execution timing!';
    }

    if (pLower.contains('dictionary') || RegExp(r'\bdicts?\b').hasMatch(pLower)) {
      return 'Hey $name! In Python, a **Dictionary (`dict`)** stores data in key-value pairs, like a real dictionary where words map to definitions:\n\n'
          '```python\n'
          'user = {\n'
          '    "name": "$name",\n'
          '    "level": "${skillLevel ?? "Beginner"}",\n'
          '    "xp": 120\n'
          '}\n\n'
          '# Accessing values safely\n'
          'print(user["name"])\n'
          'print(user.get("role", "learner"))  # Safe default if missing\n'
          '```\n'
          '⚡ Keys must be immutable (like strings, numbers, or tuples), and lookup is O(1) instant!';
    }

    if (pLower.contains('comprehension')) {
      return 'Hey $name! **List Comprehensions** provide a clean, readable one-liner to create lists from existing iterables:\n\n'
          '```python\n'
          '# Traditional loop:\n'
          'squares = []\n'
          'for x in range(5):\n'
          '    squares.append(x ** 2)\n\n'
          '# List comprehension:\n'
          'squares = [x ** 2 for x in range(5)]\n'
          '# [0, 1, 4, 9, 16]\n'
          '```\n'
          'Add an `if` filter at the end: `[x for x in nums if x % 2 == 0]`.';
    }

    final encyclopedic = _matchBuiltInTopic(name, pLower);
    if (encyclopedic != null) return encyclopedic;

    // 4. Search all 216 W3Schools Sub-Topics & 18 Subjects in the local ContentPack
    if (contentPack != null) {
      final retriever = LessonRetriever.fromPack(
        contentPack,
        guides ?? lessonGuides,
      );
      final subMatches = retriever.findSubTopics(prompt, limit: 2);
      if (subMatches.isNotEmpty) {
        final top = subMatches.first.subTopic;
        final buf = StringBuffer()
          ..writeln('Hey $name! Here is how **${top.title}** works (${subMatches.first.taskTitle}):\n')
          ..writeln('**Concept:** ${top.concept}\n')
          ..writeln('**How it works:**\n${top.workings}\n')
          ..writeln('```python\n${top.demoCode}\n```')
          ..writeln('**Output:** `${top.demoOutput}`');
        if (subMatches.length > 1) {
          buf.writeln('\nRelated sub-topic: **${subMatches[1].subTopic.title}** — ${subMatches[1].subTopic.concept}');
        }
        return buf.toString().trim();
      }

      final chunkMatches = retriever.retrieve(prompt, limit: 2);
      if (chunkMatches.isNotEmpty) {
        final best = chunkMatches.first;
        return 'Hey $name! From **${best.title}**:\n\n${best.text}\n\nAsk a follow-up or paste code if you want to test this step by step!';
      }
    }

    // 5. Hint / Challenge / General Study Guidance
    if (pLower.contains('hint') || pLower.contains('give me a hint')) {
      final topic = currentTopic ?? 'the current Python concept';
      return 'Hey $name! Here is a hint for **$topic**:\n\n'
          '• Break the problem into **Input**, **Process**, and **Output**.\n'
          '• Write out the steps in `#` comments first.\n'
          '• Test with one tiny value before adding loops or conditions.\n\n'
          'Paste your code line here and I will walk through it with you!';
    }

    if (pLower.contains('practice idea') || pLower.contains('challenge')) {
      return 'Hey $name! Ready for a short Python challenge?\n\n'
          '**Mission:** Write a 4-line script that:\n'
          '1. Stores a word in a variable.\n'
          '2. Counts its letters with `len()`.\n'
          '3. Prints `"Word has N letters!"` using an f-string.\n\n'
          'Try it in the **IDE tab** and run it!';
    }

    if (pLower.contains('explain') ||
        pLower.contains('simply') ||
        pLower.contains('what is')) {
      final topic = currentTopic ?? 'Python';
      return 'Hey $name! Let’s break down **$topic** step by step:\n\n'
          '1. **Store data:** Variables (`x = 10`, `name = "$name"`)\n'
          '2. **Decide:** Conditions (`if`, `elif`, `else`)\n'
          '3. **Repeat:** Loops (`for`, `while`)\n'
          '4. **Reuse:** Functions (`def solve():`)\n\n'
          'Ask me about any keyword or error message (e.g. `"How does for loop work?"` or `"Why TypeError?"`).';
    }

    // Check if the prompt itself contains raw Python code pasted by user
    if (prompt.contains('\n') &&
        (prompt.contains('def ') ||
            prompt.contains('for ') ||
            prompt.contains('if ') ||
            prompt.contains('print(') ||
            prompt.contains('class '))) {
      return _generateCodeDebugResponse(
        userName: name,
        code: prompt,
        userQuery: prompt,
      );
    }

    final topicContext = currentTopic != null
        ? ' in **$currentTopic**'
        : '';
    return 'Hey $name! Regarding your Python question$topicContext:\n\n'
        '• Use `print(f"{var=}")` to inspect values at any line.\n'
        '• Use `type(var)` whenever you suspect a string vs number mismatch.\n'
        '• Paste your code or error message here, or ask specifically about any topic (loops, functions, classes, lists, regex, async, etc.) — or toggle **Online Lookup** for broader ecosystem answers!';
  }

  String? _diagnoseChatError(String name, String pLower, String rawPrompt) {
    final errorHelp = <String, String>{
      'syntaxerror':
          '**SyntaxError** means Python could not parse a line.\nCommon fixes:\n• Add missing `:` at the end of `if`, `elif`, `else`, `for`, `while`, `def`, `class`.\n• Match every `(` `)` and quote `"` `\'`.\n• Use `==` instead of `=` inside `if` conditions.',
      'indentationerror':
          '**IndentationError** happens when spaces don\'t align.\nFix:\n• Indent blocks inside `if`/`for`/`def` consistently by **4 spaces**.\n• Never mix tabs and spaces.',
      'nameerror':
          '**NameError** means Python does not recognize a variable or function name.\nFix:\n• Define the variable BEFORE using it.\n• Check exact spelling and capitalization (`score` != `Score`).\n• Strings need quotes: `name = "Asha"`, not `name = Asha`.',
      'typeerror':
          '**TypeError** means an operation was applied to incompatible types (e.g. `"Age: " + 20`).\nFix:\n• Use an f-string: `f"Age: {age}"` or convert with `str(age)`.\n• Make sure you aren\'t calling a non-function like `my_list(0)` instead of `my_list[0]`.',
      'valueerror':
          '**ValueError** means the type is right (e.g. `str`), but the content is invalid (e.g. `int("abc")`).\nFix:\n• Validate input or wrap conversion in `try: ... except ValueError:`.',
      'indexerror':
          '**IndexError** means you accessed a list/string index past its end.\nFix:\n• Remember 0-based indexing: a 3-item list has indices `0, 1, 2`.\n• Check `len(items)` or use negative index `items[-1]` for the last item.',
      'keyerror':
          '**KeyError** happens when reading a missing dictionary key (`d["missing"]`).\nFix:\n• Use `d.get("key", default_value)` instead of `d["key"]`.',
      'zerodivisionerror':
          '**ZeroDivisionError** happens when dividing by `0` (`x / 0`).\nFix:\n• Guard with `if divisor != 0:` before dividing.',
      'attributeerror':
          '**AttributeError** means that object type doesn\'t have that method/attribute (e.g. calling `.append()` on a tuple or `None`).\nFix:\n• Print `type(obj)` — often an earlier function returned `None` unexpectedly!',
      'modulenotfounderror':
          '**ModuleNotFoundError / ImportError** means Python cannot find the package.\nFix:\n• Check spelling of `import ...`.\n• Verify you installed it in your active virtual environment (`pip install package_name`).',
      'unboundlocalerror':
          '**UnboundLocalError** happens when assigning to a variable inside a function before reading its global value.\nFix:\n• Pass the value as a parameter and `return` the updated result instead of mutating globals.',
      'recursionerror':
          '**RecursionError** means a recursive function called itself without hitting a base case.\nFix:\n• Ensure every recursive function has a reachable `if` base case that returns without recursing.',
    };

    for (final entry in errorHelp.entries) {
      if (pLower.contains(entry.key)) {
        return 'Hey $name! Here is how to fix that error:\n\n${entry.value}';
      }
    }
    return null;
  }

  String? _matchBuiltInTopic(String name, String p) {
    if (p.contains('for loop') || p.contains('while loop') || p.contains('loop') || p.contains('range(')) {
      return 'Hey $name! Python has two simple loops:\n\n'
          '1. **`for` loop** (when looping over items or a fixed count):\n'
          '```python\nfor i in range(1, 4):\n    print("Step", i)\n```\n'
          '2. **`while` loop** (repeats while a condition stays `True`):\n'
          '```python\ncount = 3\nwhile count > 0:\n    print(count)\n    count -= 1\n```\n'
          'Use `break` to stop early and `continue` to skip to the next turn.';
    }
    if (p.contains('function') || p.contains('def ') || p.contains('*args') || p.contains('return')) {
      return 'Hey $name! Functions bundle reusable code with `def`:\n\n'
          '```python\ndef add(a: int, b: int = 0) -> int:\n    return a + b\n\nresult = add(4, 6)\nprint(result)  # 10\n```\n'
          '• `return` sends a value back to your code (unlike `print()`, which only displays text).\n'
          '• Use `*args` for any number of positional arguments and `**kwargs` for keyword arguments.';
    }
    if (p.contains('class') || p.contains('oop') || p.contains('object') || p.contains('inherit') || p.contains('super(') || p.contains('__init__')) {
      return 'Hey $name! **Object-Oriented Programming (OOP)** organizes data + behavior into blueprints called classes:\n\n'
          '```python\nclass Animal:\n    def __init__(self, name):\n        self.name = name\n\nclass Dog(Animal):\n    def speak(self):\n        return f"{self.name} says Woof!"\n\npet = Dog("Buddy")\nprint(pet.speak())\n```\n'
          '• `__init__` initializes each new instance.\n'
          '• `self` points to that specific object.\n'
          '• `super().__init__(...)` reuses the parent setup.';
    }
    if (p.contains('lambda')) {
      return 'Hey $name! A **`lambda`** is a compact single-expression anonymous function:\n\n'
          '```python\npairs = [("b", 2), ("a", 1)]\nprint(sorted(pairs, key=lambda item: item[1]))\n# [(\'a\', 1), (\'b\', 2)]\n```\n'
          'Great for short sorting keys or quick inline transforms; use `def` for multi-line logic.';
    }
    if (p.contains('async') || p.contains('await') || p.contains('thread') || p.contains('multiprocess') || p.contains('gil')) {
      return 'Hey $name! Choose Python concurrency by task type:\n\n'
          '• **`asyncio` (`async def` / `await`)**: Best for many concurrent network/API waits.\n'
          '• **`threading`**: Good for blocking I/O libraries (threads share RAM; GIL restricts pure CPU math).\n'
          '• **`multiprocessing`**: True parallel CPU cores, bypassing the GIL.\n\n'
          '```python\nimport asyncio\nasync def task():\n    await asyncio.sleep(0.1)\n    return "Done!"\nprint(asyncio.run(task()))\n```';
    }
    if (p.contains('generator') || p.contains('yield') || p.contains('iterator')) {
      return 'Hey $name! **Generators** use `yield` to produce one value at a time lazily, saving memory:\n\n'
          '```python\ndef count_up(n):\n    for i in range(1, n + 1):\n        yield i\n\nprint(list(count_up(4)))  # [1, 2, 3, 4]\n```';
    }
    if (p.contains('try') || p.contains('except') || p.contains('exception')) {
      return 'Hey $name! Handle runtime errors gracefully with **`try / except / finally`**:\n\n'
          '```python\ntry:\n    num = int("42")\nexcept ValueError:\n    print("Invalid number!")\nelse:\n    print("Parsed:", num)\nfinally:\n    print("Always runs")\n```';
    }
    if (p.contains('file') || p.contains('open(') || p.contains('read') && p.contains('write')) {
      return 'Hey $name! Always use `with open(...)` so files close automatically:\n\n'
          '```python\nwith open("notes.txt", "w") as f:\n    f.write("Hello Python!\\n")\n\nwith open("notes.txt", "r") as f:\n    print(f.read())\n```\n'
          'Modes: `"r"` read, `"w"` overwrite, `"a"` append.';
    }
    if (p.contains('json') || p.contains('csv') || p.contains('regex')) {
      return 'Hey $name! Python\'s standard library handles `json`, `csv`, and `re` (regex) cleanly:\n\n'
          '```python\nimport json, re\ndata = json.loads(\'{"xp": 50}\')\ndigits = re.findall(r"\\d+", "Room 204")\nprint(data["xp"], digits)  # 50 [\'204\']\n```';
    }
    if (p.contains('sqlite') || p.contains('database') || p.contains('sql')) {
      return 'Hey $name! Python includes **`sqlite3`** built in — always use `?` placeholders to stay safe from SQL injection:\n\n'
          '```python\nimport sqlite3\nconn = sqlite3.connect(":memory:")\nconn.execute("CREATE TABLE users (name TEXT)")\nconn.execute("INSERT INTO users VALUES (?)", ("Asha",))\nprint(conn.execute("SELECT * FROM users").fetchall())\n```';
    }
    if (p.contains('f-string') || p.contains('format') || p.contains('slice') || p.contains('reverse') && p.contains('string')) {
      return 'Hey $name! Clean Python string tricks:\n\n'
          '```python\nword = "Python"\nprint(f"Hello, {word}!")  # f-string\nprint(word[0:3])          # Slice: Pyt\nprint(word[::-1])         # Reverse: nohtyP\n```';
    }
    if (p.contains('fibonacci') || p.contains('factorial') || p.contains('palindrome') || p.contains('prime')) {
      if (p.contains('fibonacci')) {
        return 'Hey $name! Clean iterative **Fibonacci** in Python:\n\n```python\ndef fib(n):\n    a, b = 0, 1\n    for _ in range(n):\n        print(a, end=" ")\n        a, b = b, a + b\nfib(6)  # 0 1 1 2 3 5\n```';
      }
      if (p.contains('factorial')) {
        return 'Hey $name! Clean **Factorial** in Python:\n\n```python\ndef factorial(n):\n    res = 1\n    for i in range(2, n + 1):\n        res *= i\n    return res\nprint(factorial(5))  # 120\n```';
      }
      if (p.contains('palindrome')) {
        return 'Hey $name! Clean **Palindrome** check using slicing `[::-1]`:\n\n```python\ndef is_palindrome(s):\n    s = s.lower().strip()\n    return s == s[::-1]\nprint(is_palindrome("Level"))  # True\n```';
      }
      if (p.contains('prime')) {
        return 'Hey $name! Efficient **Prime Number** check in Python:\n\n```python\ndef is_prime(n):\n    if n < 2: return False\n    for i in range(2, int(n ** 0.5) + 1):\n        if n % i == 0: return False\n    return True\nprint(is_prime(17))  # True\n```';
      }
    }
    if (p.contains('sort') || p.contains('sorted')) {
      return 'Hey $name! Sorting in Python:\n\n'
          '• `sorted(items)` returns a **new** sorted list without changing the original.\n'
          '• `items.sort()` modifies the list in place.\n'
          '```python\nnums = [5, 2, 9]\nprint(sorted(nums, reverse=True))  # [9, 5, 2]\n```';
    }
    if (p.contains('pip') || p.contains('venv') || p.contains('virtual env')) {
      return 'Hey $name! Isolate project dependencies with **`venv`** and **`pip`**:\n\n'
          '```bash\npython -m venv .venv\n# Activate, then install packages:\npip install requests\npip freeze > requirements.txt\n```';
    }
    if (p.contains('pytest') || p.contains('unittest') || p.contains('assert')) {
      return 'Hey $name! Write clean automated tests with **`assert`** and **`pytest`**:\n\n'
          '```python\ndef double(x): return x * 2\n\ndef test_double():\n    assert double(4) == 8\n```';
    }
    return null;
  }

  /// Analyzes arbitrary code and returns a debug breakdown with suggested fix.
  String _generateCodeDebugResponse({
    required String userName,
    required String code,
    String? error,
    required String userQuery,
  }) {
    final buffer = StringBuffer();
    buffer.writeln(
      'Hey $userName! I analyzed your Python code and execution output:\n',
    );

    final lines = code.split('\n');
    var foundIssue = false;

    // Check missing colons
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if ((line.startsWith('def ') ||
              line.startsWith('if ') ||
              line.startsWith('elif ') ||
              line.startsWith('else') ||
              line.startsWith('for ') ||
              line.startsWith('while ') ||
              line.startsWith('class ')) &&
          !line.endsWith(':')) {
        buffer.writeln(
          '🔍 **Line ${i + 1} Issue:** Missing colon `:` at end of statement:',
        );
        buffer.writeln(
          '```python\n${lines[i]} : # <-- Missing colon here\n```\n',
        );
        foundIssue = true;
      }
    }

    // Check single '=' in if statement
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if ((line.startsWith('if ') || line.startsWith('elif ')) &&
          line.contains('=') &&
          !line.contains('==') &&
          !line.contains('!=') &&
          !line.contains('<=') &&
          !line.contains('>=')) {
        buffer.writeln(
          '🔍 **Line ${i + 1} Issue:** Assignment operator `=` used instead of equality check `==`:',
        );
        buffer.writeln('Change `=` to `==` for comparison in conditionals.\n');
        foundIssue = true;
      }
    }

    if (error != null && error.trim().isNotEmpty) {
      buffer.writeln('⚠️ **Runtime Diagnostics:**');
      buffer.writeln('```\n${error.trim()}\n```\n');
      buffer.writeln(
        '💡 **Root Cause Analysis:** Python stopped execution because of this error. ',
      );
    } else if (!foundIssue) {
      buffer.writeln(
        '✨ **Code Structure:** Your syntax appears valid! If your program isn\'t behaving as expected, check your logic flow, print intermediate variables with `print(f"{var=}")`, or verify loop boundary conditions.',
      );
    }

    buffer.writeln(
      '\n🚀 **Python tip:** Keep your functions small and focused on a single responsibility. Try testing in the IDE with sample inputs!',
    );
    return buffer.toString();
  }
}
