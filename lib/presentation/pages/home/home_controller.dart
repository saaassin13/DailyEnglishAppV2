import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../data/models/book.dart';
import '../../../data/repositories/book_repository.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../data/repositories/record_repository.dart';
import '../../../data/services/book_settings.dart';
import '../../../core/utils/date_helper.dart';

class HomeController extends GetxController {
  final _bookRepo = Get.find<BookRepository>();
  final _progressRepo = Get.find<ProgressRepository>();
  final _recordRepo = Get.find<RecordRepository>();
  final _bookSettings = Get.find<BookSettings>();

  final currentBook = Rx<Book?>(null);
  final todayNewWords = 0.obs;
  final todayReviewed = 0.obs;
  final totalLearned = 0.obs;
  final streakDays = 0.obs;
  final accuracy = 0.0.obs;
  final newWordsProgress = 0.0.obs;
  final reviewProgress = 0.0.obs;
  final newWordsDone = 0.obs;
  final newWordsTotal = 20.obs;
  final reviewDone = 0.obs;
  final reviewTotal = 0.obs;
  final needsRefresh = true.obs;

  @override
  void onInit() {
    super.onInit();
    _initData();
  }

  Future<void> _initData() async {
    await _loadDailyWordsSetting();
    await loadData();
  }

  Future<void> _loadDailyWordsSetting() async {
    final prefs = await SharedPreferences.getInstance();
    final count = prefs.getInt('daily_words_count') ?? 20;
    newWordsTotal.value = count;
  }

  Future<void> loadData() async {
    await _loadDailyWordsSetting();
    final book = await _bookSettings.getCurrentBook();
    if (book == null) return;

    currentBook.value = book;
    final bookId = book.bookId;

    final stats = await _progressRepo.getStats(bookId);
    totalLearned.value = (stats['learning'] ?? 0) + (stats['mastered'] ?? 0);

    final dueForReview = await _progressRepo.getDueForReview(bookId);
    reviewTotal.value = dueForReview.length;

    final newWords = await _progressRepo.getNewWords(bookId);
    final availableNew = newWords.length.clamp(0, newWordsTotal.value);

    // 今日计划：读取当前词库的记录
    final bookRecord = await _recordRepo.getTodayForBook(bookId);
    newWordsDone.value = bookRecord.newWordsLearned;
    reviewDone.value = bookRecord.wordsReviewed;

    newWordsProgress.value =
        newWordsTotal.value > 0 ? newWordsDone.value / newWordsTotal.value : 0;
    reviewProgress.value =
        reviewTotal.value > 0 ? reviewDone.value / reviewTotal.value : 0;

    // 正确率：使用全局记录
    final globalRecord = await _recordRepo.getToday();
    if (globalRecord.totalCount > 0) {
      accuracy.value = globalRecord.correctCount / globalRecord.totalCount;
    } else {
      accuracy.value = 0;
    }

    final studyDays = await _recordRepo.getStudyDays();
    streakDays.value = DateHelper.calculateStreak(studyDays);

    needsRefresh.value = false;
  }

  void navigateToLearn() {
    Get.toNamed('/learn', arguments: {'bookId': currentBook.value?.bookId});
  }

  void navigateToReview() {
    Get.toNamed('/review', arguments: {'bookId': currentBook.value?.bookId});
  }

  void navigateToVocabulary() {
    Get.toNamed('/book-list');
  }

  void navigateToStatistics() {
    Get.toNamed('/statistics');
  }

  void navigateToBookList() {
    Get.toNamed('/book-list');
  }
}
