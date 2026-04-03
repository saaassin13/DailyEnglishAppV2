import 'package:get/get.dart';
import '../../../data/models/study_record.dart';
import '../../../data/repositories/record_repository.dart';
import '../../../data/repositories/book_repository.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../data/services/book_settings.dart';
import '../../../core/utils/date_helper.dart';

enum StatsPeriod { weekly, monthly }

enum ChartType { bar, line }

class StatisticsController extends GetxController {
  final _recordRepo = Get.find<RecordRepository>();
  final _bookRepo = Get.find<BookRepository>();
  final _progressRepo = Get.find<ProgressRepository>();
  final _bookSettings = Get.find<BookSettings>();

  final currentPeriod = StatsPeriod.weekly.obs;
  final chartType = ChartType.bar.obs;
  final streakDays = 0.obs;
  final maxStreak = 0.obs;

  final newWordsCount = 0.obs;
  final reviewedCount = 0.obs;
  final accuracy = 0.0.obs;
  final totalDuration = 0.obs;

  final trendNewWords = <int>[].obs;
  final trendReviewed = <int>[].obs;
  final trendLabels = <String>[].obs;

  final masteryNew = 0.obs;
  final masteryLearning = 0.obs;
  final masteryMastered = 0.obs;
  final needsRefresh = true.obs;

  @override
  void onInit() {
    super.onInit();
    loadStats();
  }

  Future<void> loadStats() async {
    final days = currentPeriod.value == StatsPeriod.weekly ? 7 : 30;
    final records = await _recordRepo.getLastNDays(days);
    await _loadOverview(records);
    await _loadTrend(records);
    await _loadMastery();
    await _loadStreak();

    needsRefresh.value = false;
  }

  void setPeriod(StatsPeriod period) {
    currentPeriod.value = period;
    loadStats();
  }

  void setChartType(ChartType type) {
    chartType.value = type;
  }

  Future<void> _loadOverview(List<StudyRecord> records) async {
    newWordsCount.value = records.fold(0, (sum, r) => sum + r.newWordsLearned);
    reviewedCount.value = records.fold(0, (sum, r) => sum + r.wordsReviewed);

    final totalCorrect = records.fold(0, (sum, r) => sum + r.correctCount);
    final totalAttempts = records.fold(0, (sum, r) => sum + r.totalCount);
    accuracy.value = totalAttempts > 0 ? totalCorrect / totalAttempts : 0;

    totalDuration.value = records.fold(0, (sum, r) => sum + r.studySeconds);
  }

  Future<void> _loadTrend(List<StudyRecord> records) async {
    final days = currentPeriod.value == StatsPeriod.weekly ? 7 : 30;
    final now = DateHelper.today();

    trendNewWords.clear();
    trendReviewed.clear();
    trendLabels.clear();

    for (int i = days - 1; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final record = records.cast<StudyRecord?>().firstWhere(
            (r) => DateHelper.isSameDay(r!.date, date),
            orElse: () => null,
          );

      trendNewWords.add(record?.newWordsLearned ?? 0);
      trendReviewed.add(record?.wordsReviewed ?? 0);

      if (days == 7) {
        final weekday = ['一', '二', '三', '四', '五', '六', '日'];
        trendLabels.add(weekday[date.weekday - 1]);
      } else {
        // 月视图：每5天显示一个标签
        if (i % 5 == 0 || i == days - 1) {
          trendLabels.add('${date.day}');
        } else {
          trendLabels.add('');
        }
      }
    }
  }

  Future<void> _loadMastery() async {
    final currentBook = await _bookSettings.getCurrentBook();
    if (currentBook == null) return;

    final stats = await _progressRepo.getStats(currentBook.bookId);
    masteryNew.value = stats['new'] ?? 0;
    masteryLearning.value = stats['learning'] ?? 0;
    masteryMastered.value = stats['mastered'] ?? 0;
  }

  Future<void> _loadStreak() async {
    final days = await _recordRepo.getStudyDays();
    streakDays.value = DateHelper.calculateStreak(days);
    maxStreak.value = DateHelper.calculateMaxStreak(days);
  }
}
