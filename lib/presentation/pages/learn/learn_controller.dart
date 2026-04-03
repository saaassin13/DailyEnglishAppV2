import 'dart:math';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../data/models/word.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../data/repositories/record_repository.dart';
import '../../../data/services/timer_service.dart';
import '../../../data/services/audio_service.dart';
import '../../../core/srs/srs_engine.dart';
import '../home/home_controller.dart';

enum LearnMode { flashcard, quiz }

enum LearnOrder { sequential, random }

class LearnController extends GetxController {
  final _wordRepo = Get.find<WordRepository>();
  final _progressRepo = Get.find<ProgressRepository>();
  final _recordRepo = Get.find<RecordRepository>();
  final _timer = Get.find<TimerService>();
  final _audio = Get.find<AudioService>();

  final mode = LearnMode.flashcard.obs;
  final words = <Word>[].obs;
  final currentIndex = 0.obs;
  final isCompleted = false.obs;

  final sessionWordCount = 0.obs;
  final correctCount = 0.obs;

  bool get isFlashcardMode => mode.value == LearnMode.flashcard;
  final totalCount = 0.obs;

  final quizWords = <Word>[].obs;
  final quizIndex = 0.obs;

  final dailyWordsCount = 20.obs;
  final favoriteWords = <String>{}.obs;

  String _bookId = '';

  @override
  void onInit() {
    super.onInit();
    _bookId = Get.arguments?['bookId'] ?? '';
    _timer.start();
    _loadSettings().then((_) => loadNewWords());
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    dailyWordsCount.value = prefs.getInt('daily_words_count') ?? 20;
  }

  Future<void> loadNewWords() async {
    if (_bookId.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final orderIndex = prefs.getInt('learn_order') ?? 1;
    final order = LearnOrder.values[orderIndex];

    final progressList = await _progressRepo.getNewWords(_bookId);

    // 根据设置的顺序挑选单词
    if (order == LearnOrder.sequential) {
      // 顺序：按 wordRank 排序后取前 N 个
      final allWords = await _wordRepo.getByBookId(_bookId);
      final newWords = allWords.where((w) => progressList.any((p) => p.wordId == w.wordId)).toList();
      newWords.sort((a, b) => a.wordRank.compareTo(b.wordRank));
      words.value = newWords.take(dailyWordsCount.value).toList();
    } else {
      // 随机：从未学单词中随机挑选 N 个
      final shuffled = progressList.toList()..shuffle(Random());
      final wordIds = shuffled.take(dailyWordsCount.value).map((p) => p.wordId).toList();
      final allWords = await _wordRepo.getByBookId(_bookId);
      words.value = allWords.where((w) => wordIds.contains(w.wordId)).toList();
      words.shuffle(Random());
    }

    sessionWordCount.value = words.length;
    currentIndex.value = 0;
    mode.value = LearnMode.flashcard;

    // Load favorite state
    final allProgress = await _progressRepo.getByBookId(_bookId);
    favoriteWords.clear();
    for (final p in allProgress) {
      if (p.isFavorite) favoriteWords.add(p.wordId);
    }
  }

  Word? get currentWord {
    if (mode.value == LearnMode.flashcard) {
      if (words.isEmpty || currentIndex.value >= words.length) return null;
      return words[currentIndex.value];
    } else {
      if (quizWords.isEmpty || quizIndex.value >= quizWords.length) return null;
      return quizWords[quizIndex.value];
    }
  }

  int get progress {
    if (mode.value == LearnMode.flashcard) {
      if (words.isEmpty) return 0;
      return ((currentIndex.value + 1) / words.length * 100).toInt();
    } else {
      if (quizWords.isEmpty) return 0;
      return ((quizIndex.value + 1) / quizWords.length * 100).toInt();
    }
  }

  String get progressText {
    if (mode.value == LearnMode.flashcard) {
      return '${currentIndex.value + 1}/${words.length}';
    } else {
      return '${quizIndex.value + 1}/${quizWords.length}';
    }
  }

  Future<void> _recordWordLearned() async {
    await _recordRepo.saveToBoth(_bookId, newWordsLearned: 1, totalCount: 1);
  }

  Future<void> _recordCorrect() async {
    await _recordRepo.saveToBoth(_bookId, correctCount: 1);
  }

  Future<void> onFlashcardResponse(FamiliarityLevel level) async {
    final word = currentWord;
    if (word == null) return;

    totalCount.value++;

    final progress = await _progressRepo.getByWordId(word.wordId);
    if (progress != null) {
      SrsEngine.updateProgress(progress, level);
      await _progressRepo.update(progress);
    }

    if (level == FamiliarityLevel.known) {
      correctCount.value++;
      await _recordCorrect();
    } else {
      quizWords.add(word);
    }

    // 每学一个单词就记录统计
    await _recordWordLearned();

    if (currentIndex.value < words.length - 1) {
      currentIndex.value++;
    } else {
      if (quizWords.isNotEmpty) {
        mode.value = LearnMode.quiz;
        quizIndex.value = 0;
      } else {
        await _completeLearning();
      }
    }
  }

  void viewWordDetail() {
    if (currentWord != null) {
      Get.toNamed('/word-detail', arguments: {
        'word': currentWord,
        'onNext': mode.value == LearnMode.quiz ? moveToNextQuizWord : null,
      });
    }
  }

  Future<void> onQuizAnswer(bool isCorrect) async {
    final word = currentWord;
    if (word == null) return;

    totalCount.value++;
    if (isCorrect) {
      correctCount.value++;
      await _recordCorrect();
    }

    final progress = await _progressRepo.getByWordId(word.wordId);
    if (progress != null) {
      final level =
          isCorrect ? FamiliarityLevel.known : FamiliarityLevel.unknown;
      SrsEngine.updateProgress(progress, level);
      await _progressRepo.update(progress);
    }

    // 答对了自动进入下一个（由 QuizWidget 处理）
    // 答错了停留，等待用户点击"下一条"
  }

  void moveToNextQuizWord() {
    if (quizIndex.value < quizWords.length - 1) {
      quizIndex.value++;
    } else {
      _completeLearning();
    }
  }

  Future<void> _completeLearning() async {
    isCompleted.value = true;
    _timer.stop();
  }

  void onSpeakUs() {
    if (currentWord != null) _audio.playWord(currentWord!.headWord, us: true);
  }

  void onSpeakUk() {
    if (currentWord != null) _audio.playWord(currentWord!.headWord, us: false);
  }

  Future<void> onFavorite() async {
    final word = currentWord;
    if (word == null) return;
    final progress = await _progressRepo.getByWordId(word.wordId);
    if (progress != null) {
      progress.isFavorite = !progress.isFavorite;
      await _progressRepo.update(progress);
      if (progress.isFavorite) {
        favoriteWords.add(word.wordId);
      } else {
        favoriteWords.remove(word.wordId);
      }
    }
  }

  void goBack() {
    _timer.stop();
    Get.back();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().needsRefresh.value = true;
        Get.find<HomeController>().loadData();
      }
    });
  }

  String get timerText => _timer.formattedTime;
}
