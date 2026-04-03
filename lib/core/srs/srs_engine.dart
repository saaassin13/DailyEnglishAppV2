import '../../data/models/word_progress.dart';
import '../utils/date_helper.dart';

enum FamiliarityLevel {
  unknown,
  fuzzy,
  known,
}

class SrsEngine {
  static const int unknownDelta = -30;
  static const int fuzzyDelta = 5;
  static const int knownDelta = 20;
  static const int masteredThreshold = 80;

  static void updateProgress(WordProgress progress, FamiliarityLevel level) {
    final now = DateTime.now();

    switch (level) {
      case FamiliarityLevel.unknown:
        progress.familiarity = (progress.familiarity + unknownDelta).clamp(0, 100);
        // 不认识：立即加入复习队列
        progress.nextReviewAt = now;
      case FamiliarityLevel.fuzzy:
        progress.familiarity = (progress.familiarity + fuzzyDelta).clamp(0, 100);
        // 模糊：1小时后复习
        progress.nextReviewAt = now.add(const Duration(hours: 1));
      case FamiliarityLevel.known:
        progress.familiarity = (progress.familiarity + knownDelta).clamp(0, 100);
        // 认识：根据熟悉度计算下次复习时间
        progress.nextReviewAt = now.add(_getInterval(progress.familiarity));
    }

    progress.reviewCount++;
    if (level == FamiliarityLevel.known) {
      progress.correctCount++;
    }

    progress.isNew = false;
    progress.isMastered = progress.familiarity >= masteredThreshold;

    progress.lastReviewAt = now;
  }

  static Duration _getInterval(int familiarity) {
    if (familiarity < 20) return const Duration(days: 1);
    if (familiarity < 40) return const Duration(days: 2);
    if (familiarity < 60) return const Duration(days: 4);
    if (familiarity < 80) return const Duration(days: 7);
    return const Duration(days: 15);
  }

  static int getReviewCount(List<WordProgress> allProgress) {
    final now = DateTime.now();
    return allProgress.where((p) {
      if (p.isNew) return false;
      if (p.nextReviewAt == null) return false;
      return !p.nextReviewAt!.isAfter(now);
    }).length;
  }

  static List<String> getReviewWordIds(List<WordProgress> allProgress) {
    final now = DateTime.now();
    return allProgress
        .where((p) {
          if (p.isNew) return false;
          if (p.nextReviewAt == null) return false;
          return !p.nextReviewAt!.isAfter(now);
        })
        .map((p) => p.wordId)
        .toList();
  }
}
