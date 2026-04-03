import 'package:get/get.dart';
import '../../../data/models/word.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../data/repositories/record_repository.dart';
import '../../../data/services/timer_service.dart';
import '../../../data/services/audio_service.dart';
import '../../../core/srs/srs_engine.dart';
import '../home/home_controller.dart';

enum ReviewMode { flashcard, quiz }

class ReviewController extends GetxController {
  final _wordRepo = Get.find<WordRepository>();
  final _progressRepo = Get.find<ProgressRepository>();
  final _recordRepo = Get.find<RecordRepository>();
  final _timer = Get.find<TimerService>();
  final _audio = Get.find<AudioService>();

  final mode = ReviewMode.flashcard.obs;
  final words = <Word>[].obs;
  final currentIndex = 0.obs;
  final isCompleted = false.obs;

  final sessionWordCount = 0.obs;
  final correctCount = 0.obs;
  final totalCount = 0.obs;

  bool get isFlashcardMode => mode.value == ReviewMode.flashcard;

  final quizWords = <Word>[].obs;
  final quizIndex = 0.obs;
  final favoriteWords = <String>{}.obs;

  String _bookId = '';

  @override
  void onInit() {
    super.onInit();
    _bookId = Get.arguments?['bookId'] ?? '';
    _timer.start();
    loadReviewWords();
  }

  Future<void> loadReviewWords() async {
    if (_bookId.isEmpty) return;

    final dueProgress = await _progressRepo.getDueForReview(_bookId);
    final wordIds = dueProgress.map((p) => p.wordId).toList();

    final allWords = await _wordRepo.getByBookId(_bookId);
    words.value = allWords.where((w) => wordIds.contains(w.wordId)).toList();

    // 没有待复习的单词，直接返回
    if (words.isEmpty) {
      Get.back();
      return;
    }

    sessionWordCount.value = words.length;
    currentIndex.value = 0;
    mode.value = ReviewMode.flashcard;

    // Load favorite state
    final allProgress = await _progressRepo.getByBookId(_bookId);
    favoriteWords.clear();
    for (final p in allProgress) {
      if (p.isFavorite) favoriteWords.add(p.wordId);
    }
  }

  Word? get currentWord {
    if (mode.value == ReviewMode.flashcard) {
      if (words.isEmpty || currentIndex.value >= words.length) return null;
      return words[currentIndex.value];
    } else {
      if (quizWords.isEmpty || quizIndex.value >= quizWords.length) return null;
      return quizWords[quizIndex.value];
    }
  }

  int get progress {
    if (mode.value == ReviewMode.flashcard) {
      if (words.isEmpty) return 0;
      return ((currentIndex.value + 1) / words.length * 100).toInt();
    } else {
      if (quizWords.isEmpty) return 0;
      return ((quizIndex.value + 1) / quizWords.length * 100).toInt();
    }
  }

  String get progressText {
    if (mode.value == ReviewMode.flashcard) {
      return '${currentIndex.value + 1}/${words.length}';
    } else {
      return '${quizIndex.value + 1}/${quizWords.length}';
    }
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
    } else {
      quizWords.add(word);
    }

    if (currentIndex.value < words.length - 1) {
      currentIndex.value++;
    } else {
      if (quizWords.isNotEmpty) {
        mode.value = ReviewMode.quiz;
        quizIndex.value = 0;
      } else {
        _completeReview();
      }
    }
  }

  Future<void> onQuizAnswer(bool isCorrect) async {
    final word = currentWord;
    if (word == null) return;

    totalCount.value++;
    if (isCorrect) correctCount.value++;

    final progress = await _progressRepo.getByWordId(word.wordId);
    if (progress != null) {
      final level =
          isCorrect ? FamiliarityLevel.known : FamiliarityLevel.unknown;
      SrsEngine.updateProgress(progress, level);
      await _progressRepo.update(progress);
    }
  }

  void moveToNextQuizWord() {
    if (quizIndex.value < quizWords.length - 1) {
      quizIndex.value++;
    } else {
      _completeReview();
    }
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

  void viewWordDetail() {
    if (currentWord != null) {
      Get.toNamed('/word-detail', arguments: {
        'word': currentWord,
        'onNext': mode.value == ReviewMode.quiz ? moveToNextQuizWord : null,
      });
    }
  }

  Future<void> _completeReview() async {
    isCompleted.value = true;
    _timer.stop();

    await _recordRepo.saveToBoth(
      _bookId,
      wordsReviewed: totalCount.value,
      correctCount: correctCount.value,
      totalCount: totalCount.value,
    );
  }

  void goBack() {
    _timer.stop();
    if (totalCount.value > 0 && !isCompleted.value) {
      _savePartialReview();
    }
    Get.back();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().needsRefresh.value = true;
        Get.find<HomeController>().loadData();
      }
    });
  }

  Future<void> _savePartialReview() async {
    await _recordRepo.saveToBoth(
      _bookId,
      wordsReviewed: totalCount.value,
      correctCount: correctCount.value,
      totalCount: totalCount.value,
    );
  }

  String get timerText => _timer.formattedTime;
}
