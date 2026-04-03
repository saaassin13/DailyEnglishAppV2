import 'package:isar/isar.dart';
import '../models/word_progress.dart';

class ProgressRepository {
  final Isar _isar;

  ProgressRepository(this._isar);

  Future<List<WordProgress>> getByBookId(String bookId) async {
    return await _isar.wordProgress
        .where()
        .bookIdEqualTo(bookId)
        .findAll();
  }

  Future<WordProgress?> getByWordId(String wordId) async {
    return await _isar.wordProgress
        .where()
        .wordIdEqualTo(wordId)
        .findFirst();
  }

  Future<List<WordProgress>> getDueForReview(String bookId) async {
    final now = DateTime.now();
    return await _isar.wordProgress
        .where()
        .bookIdEqualTo(bookId)
        .filter()
        .isNewEqualTo(false)
        .and()
        .nextReviewAtIsNotNull()
        .and()
        .nextReviewAtLessThan(now)
        .findAll();
  }

  Future<List<WordProgress>> getNewWords(String bookId) async {
    return await _isar.wordProgress
        .where()
        .bookIdEqualTo(bookId)
        .filter()
        .isNewEqualTo(true)
        .findAll();
  }

  Future<void> update(WordProgress progress) async {
    await _isar.writeTxn(() async {
      await _isar.wordProgress.put(progress);
    });
  }

  Future<void> updateAll(List<WordProgress> progressList) async {
    await _isar.writeTxn(() async {
      await _isar.wordProgress.putAll(progressList);
    });
  }

  Future<Map<String, int>> getStats(String bookId) async {
    final all = await getByBookId(bookId);
    final newCount = all.where((p) => p.isNew).length;
    final masteredCount = all.where((p) => p.isMastered).length;
    final learningCount = all.length - newCount - masteredCount;
    return {
      'total': all.length,
      'new': newCount,
      'learning': learningCount,
      'mastered': masteredCount,
    };
  }
}
