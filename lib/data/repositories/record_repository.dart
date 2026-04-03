import 'package:isar/isar.dart';
import '../models/study_record.dart';
import '../../core/utils/date_helper.dart';

class RecordRepository {
  final Isar _isar;

  RecordRepository(this._isar);

  /// 获取今日全局记录（所有词库汇总，用于学习时长、签到等）
  Future<StudyRecord> getToday() async {
    final today = DateHelper.today();
    var record = await _isar.studyRecords
        .where()
        .dateEqualTo(today)
        .filter()
        .bookIdEqualTo('')
        .findFirst();

    record ??= StudyRecord()
      ..date = today
      ..bookId = '';
    return record;
  }

  /// 获取今日指定词库的记录
  Future<StudyRecord> getTodayForBook(String bookId) async {
    final today = DateHelper.today();
    var record = await _isar.studyRecords
        .where()
        .dateEqualTo(today)
        .filter()
        .bookIdEqualTo(bookId)
        .findFirst();

    record ??= StudyRecord()
      ..date = today
      ..bookId = bookId;
    return record;
  }

  Future<void> save(StudyRecord record) async {
    await _isar.writeTxn(() async {
      await _isar.studyRecords.put(record);
    });
  }

  /// 同时保存到词库记录和全局记录（单次事务）
  /// 当 bookId 为空时只写全局记录，避免重复写入
  Future<void> saveToBoth(String bookId, {
    int newWordsLearned = 0,
    int correctCount = 0,
    int totalCount = 0,
    int wordsReviewed = 0,
    int studySeconds = 0,
  }) async {
    await _isar.writeTxn(() async {
      // Global record（始终写）
      final globalRecord = await getToday();
      globalRecord.newWordsLearned += newWordsLearned;
      globalRecord.correctCount += correctCount;
      globalRecord.totalCount += totalCount;
      globalRecord.wordsReviewed += wordsReviewed;
      globalRecord.studySeconds += studySeconds;
      await _isar.studyRecords.put(globalRecord);

      // Book record（仅当 bookId 非空时写）
      if (bookId.isNotEmpty) {
        final bookRecord = await getTodayForBook(bookId);
        bookRecord.newWordsLearned += newWordsLearned;
        bookRecord.correctCount += correctCount;
        bookRecord.totalCount += totalCount;
        bookRecord.wordsReviewed += wordsReviewed;
        bookRecord.studySeconds += studySeconds;
        await _isar.studyRecords.put(bookRecord);
      }
    });
  }

  /// 获取时间范围内的全局记录（bookId=''，统计页面用）
  Future<List<StudyRecord>> getInRange(DateTime start, DateTime end) async {
    return await _isar.studyRecords
        .where()
        .dateBetween(start, end)
        .filter()
        .bookIdEqualTo('')
        .sortByDate()
        .findAll();
  }

  /// 获取最近N天的全局记录
  Future<List<StudyRecord>> getLastNDays(int days) async {
    final end = DateHelper.today();
    final start = end.subtract(Duration(days: days - 1));
    return getInRange(start, end);
  }

  /// 获取最近N天指定词库的记录
  Future<List<StudyRecord>> getLastNDaysForBook(String bookId, int days) async {
    final end = DateHelper.today();
    final start = end.subtract(Duration(days: days - 1));
    return await _isar.studyRecords
        .where()
        .dateBetween(start, end)
        .filter()
        .bookIdEqualTo(bookId)
        .sortByDate()
        .findAll();
  }

  /// 获取有学习记录的日期（全局）
  Future<List<DateTime>> getStudyDays() async {
    final records = await _isar.studyRecords
        .where()
        .filter()
        .bookIdEqualTo('')
        .totalCountGreaterThan(0)
        .findAll();
    return records.map((r) => r.date).toList();
  }
}
