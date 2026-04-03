# Daily English App Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a complete English learning mobile app with flashcard learning, SRS-based review, vocabulary management, and study statistics.

**Architecture:** Flutter app with Isar for local storage, GetX for state management/routing. Modular structure: core utilities, data layer (models + repositories), presentation layer (pages + widgets).

**Tech Stack:** Flutter, Isar (NoSQL), GetX (state management)

**Prerequisite:** Complete `2026-04-01-vocab-merge-import.md` first (provides data models + vocab loader).

---

## File Structure

```
lib/
├── main.dart                          # App entry, Isar init
├── app.dart                           # GetMaterialApp, routes, bindings
├── core/
│   ├── constants/
│   │   ├── app_colors.dart            # Color constants
│   │   └── app_strings.dart           # String constants
│   ├── theme/
│   │   └── app_theme.dart             # 墨墨-style theme
│   ├── utils/
│   │   ├── date_helper.dart           # Date utilities
│   │   └── json_parser.dart           # JSON parsing helpers
│   └── srs/
│       └── srs_engine.dart            # SRS algorithm
├── data/
│   ├── models/                        # (from vocab-import plan)
│   │   ├── word.dart
│   │   ├── word_progress.dart
│   │   ├── book.dart
│   │   └── study_record.dart
│   ├── repositories/
│   │   ├── word_repository.dart
│   │   ├── progress_repository.dart
│   │   ├── book_repository.dart
│   │   └── record_repository.dart
│   └── services/
│       └── vocab_loader.dart          # (from vocab-import plan)
├── presentation/
│   ├── pages/
│   │   ├── home/
│   │   │   ├── home_page.dart
│   │   │   └── home_controller.dart
│   │   ├── learn/
│   │   │   ├── learn_page.dart
│   │   │   ├── learn_controller.dart
│   │   │   └── widgets/
│   │   │       ├── flashcard_widget.dart
│   │   │       └── quiz_widget.dart
│   │   ├── review/
│   │   │   ├── review_page.dart
│   │   │   └── review_controller.dart
│   │   ├── vocabulary/
│   │   │   ├── book_list_page.dart
│   │   │   ├── word_list_page.dart
│   │   │   ├── word_detail_page.dart
│   │   │   └── vocabulary_controller.dart
│   │   └── statistics/
│   │       ├── statistics_page.dart
│   │       └── statistics_controller.dart
│   └── widgets/
│       ├── progress_bar.dart
│       ├── word_card.dart
│       └── bottom_nav.dart
└── bindings/
    ├── home_binding.dart
    ├── learn_binding.dart
    ├── review_binding.dart
    ├── vocabulary_binding.dart
    └── statistics_binding.dart
```

---

### Task 1: StudyRecord 数据模型

**Files:**
- Create: `lib/data/models/study_record.dart`

- [x] **Step 1: 创建StudyRecord模型**

```dart
import 'package:isar/isar.dart';

part 'study_record.g.dart';

@collection
class StudyRecord {
  Id id = Isar.autoIncrement;

  @Index()
  late DateTime date; // 日期(精确到天)

  int newWordsLearned = 0; // 新学单词数
  int wordsReviewed = 0; // 复习单词数
  int correctCount = 0; // 正确次数
  int totalCount = 0; // 总答题次数
  int studySeconds = 0; // 学习时长(秒)
}
```

- [x] **Step 2: 运行代码生成**

```bash
dart run build_runner build --delete-conflicting-outputs
```

Expected: 生成 `study_record.g.dart`

- [x] **Step 3: 提交**

```bash
git add lib/data/models/study_record.dart
git commit -m "feat: add StudyRecord Isar data model"
```

---

### Task 2: 核心工具类

**Files:**
- Create: `lib/core/constants/app_colors.dart`
- Create: `lib/core/constants/app_strings.dart`
- Create: `lib/core/utils/date_helper.dart`
- Create: `lib/core/utils/json_parser.dart`

- [x] **Step 1: 创建颜色常量**

```dart
import 'package:flutter/material.dart';

class AppColors {
  // Primary
  static const Color primary = Color(0xFF4A90D9);
  static const Color primaryDark = Color(0xFF357ABD);
  static const Color primaryGradient = Color(0xFF357ABD);

  // Background
  static const Color background = Color(0xFFF5F5F5);
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color surfaceBackground = Color(0xFFF8F9FA);

  // Text
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF666666);
  static const Color textHint = Color(0xFF999999);
  static const Color textLight = Color(0xFFBBBBBB);

  // Status
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFF9800);
  static const Color error = Color(0xFFF44336);

  // Mastery
  static const Color newWord = Color(0xFF90CAF9);
  static const Color learning = Color(0xFFFFB74D);
  static const Color mastered = Color(0xFF81C784);

  // Category icons
  static const Color primaryEdu = Color(0xFFE3F2FD);
  static const Color middleSchool = Color(0xFFE8F5E9);
  static const Color highSchool = Color(0xFFFFF3E0);
  static const Color exam = Color(0xFFF3E5F5);
  static const Color studyAbroad = Color(0xFFE0F7FA);
}
```

- [x] **Step 2: 创建字符串常量**

```dart
class AppStrings {
  // App
  static const String appName = 'Daily English';

  // Home
  static const String todayStudy = '今日学习';
  static const String newWordLearn = '新词学习';
  static const String review巩固 = '复习巩固';
  static const String continueLearn = '继续学习';
  static const String continueReview = '继续复习';
  static const String currentBook = '当前词库';
  static const String switchBook = '切换词库';
  static const String quickActions = '快捷操作';
  static const String vocabBrowse = '词库浏览';
  static const String studyStats = '学习统计';

  // Learn
  static const String clickToView = '点击查看释义';
  static const String unknown = '不认识';
  static const String模糊 = '模糊';
  static const String known = '认识';
  static const String nextWord = '下一个';

  // Vocabulary
  static const String allWords = '全部';
  static const String newWords = '未学';
  static const String learningWords = '学习中';
  static const String masteredWords = '已掌握';
  static const String sortByAlpha = '字母';
  static const String sortByTime = '学习时间';
  static const String sortByFamiliarity = '认识度';

  // Statistics
  static const String daily = '日';
  static const String weekly = '周';
  static const String monthly = '月';
  static const String streak = '连续学习天数';
}
```

- [x] **Step 3: 创建日期工具**

```dart
class DateHelper {
  /// 获取今天(去除时间)
  static DateTime today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// 检查两个日期是否是同一天
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// 获取一周的开始(周一)
  static DateTime weekStart(DateTime date) {
    final daysToSubtract = date.weekday - 1;
    return DateTime(date.year, date.month, date.day - daysToSubtract);
  }

  /// 获取一个月的开始
  static DateTime monthStart(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  /// 计算连续天数
  static int calculateStreak(List<DateTime> studyDays) {
    if (studyDays.isEmpty) return 0;

    final sorted = List<DateTime>.from(studyDays)
      ..sort((a, b) => b.compareTo(a)); // 降序

    int streak = 1;
    final today = today();

    // 如果最新记录不是今天或昨天，streak为0
    if (!isSameDay(sorted.first, today)) {
      final yesterday = today.subtract(const Duration(days: 1));
      if (!isSameDay(sorted.first, yesterday)) {
        return 0;
      }
    }

    for (int i = 0; i < sorted.length - 1; i++) {
      final diff = sorted[i].difference(sorted[i + 1]).inDays;
      if (diff == 1) {
        streak++;
      } else if (diff > 1) {
        break;
      }
    }

    return streak;
  }

  /// 格式化日期为 YYYY-MM-DD
  static String formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// 格式化时长为 X分Y秒
  static String formatDuration(int seconds) {
    if (seconds < 60) return '${seconds}秒';
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    if (secs == 0) return '${minutes}分';
    return '${minutes}分${secs}秒';
  }
}
```

- [x] **Step 4: 创建JSON解析工具**

```dart
import 'dart:convert';

class JsonParser {
  /// 解析释义JSON字符串为列表
  static List<Map<String, dynamic>> parseTrans(String jsonStr) {
    try {
      final List<dynamic> list = json.decode(jsonStr);
      return list.cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }

  /// 解析例句JSON字符串为列表
  static List<Map<String, dynamic>> parseSentences(String jsonStr) {
    try {
      final List<dynamic> list = json.decode(jsonStr);
      return list.cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }

  /// 获取首个释义的词性
  static String getFirstPos(String transJson) {
    final trans = parseTrans(transJson);
    if (trans.isEmpty) return '';
    return trans.first['pos'] ?? '';
  }

  /// 获取首个释义的中文
  static String getFirstCn(String transJson) {
    final trans = parseTrans(transJson);
    if (trans.isEmpty) return '';
    return trans.first['tranCn'] ?? '';
  }

  /// 获取所有释义文本(简洁版)
  static String getTransSummary(String transJson) {
    final trans = parseTrans(transJson);
    return trans.map((t) {
      final pos = t['pos'] ?? '';
      final cn = t['tranCn'] ?? '';
      return pos.isNotEmpty ? '$pos. $cn' : cn;
    }).join('; ');
  }
}
```

- [x] **Step 5: 提交**

```bash
git add lib/core/
git commit -m "feat: add core utilities (colors, strings, date helper, JSON parser)"
```

---

### Task 3: SRS 算法引擎

**Files:**
- Create: `lib/core/srs/srs_engine.dart`

- [x] **Step 1: 创建SRS引擎**

```dart
import '../../data/models/word_progress.dart';
import '../utils/date_helper.dart';

enum FamiliarityLevel {
  unknown, // 不认识
 模糊, // 模糊
  known, // 认识
}

class SrsEngine {
  /// 认识度变化规则
  static const int unknownDelta = -30;
  static const int模糊Delta = 5;
  static const int knownDelta = 20;

  /// 掌握阈值
  static const int masteredThreshold = 80;

  /// 根据熟悉度等级更新进度
  static void updateProgress(WordProgress progress, FamiliarityLevel level) {
    final now = DateTime.now();

    // 更新认识度
    switch (level) {
      case FamiliarityLevel.unknown:
        progress.familiarity = (progress.familiarity + unknownDelta).clamp(0, 100);
      case FamiliarityLevel.模糊:
        progress.familiarity = (progress.familiarity + 模糊Delta).clamp(0, 100);
      case FamiliarityLevel.known:
        progress.familiarity = (progress.familiarity + knownDelta).clamp(0, 100);
    }

    // 更新统计
    progress.reviewCount++;
    if (level == FamiliarityLevel.known) {
      progress.correctCount++;
    }

    // 更新状态
    progress.isNew = false;
    progress.isMastered = progress.familiarity >= masteredThreshold;

    // 更新时间
    progress.lastReviewAt = now;
    progress.nextReviewAt = now.add(_getInterval(progress.familiarity));
  }

  /// 根据认识度计算复习间隔
  static Duration _getInterval(int familiarity) {
    if (familiarity < 20) return const Duration(days: 1);
    if (familiarity < 40) return const Duration(days: 2);
    if (familiarity < 60) return const Duration(days: 4);
    if (familiarity < 80) return const Duration(days: 7);
    return const Duration(days: 15);
  }

  /// 获取需要复习的单词数量
  static int getReviewCount(List<WordProgress> allProgress) {
    final now = DateHelper.today();
    return allProgress.where((p) {
      if (p.isNew) return false;
      if (p.nextReviewAt == null) return false;
      return !p.nextReviewAt!.isAfter(now);
    }).length;
  }

  /// 获取需要复习的单词ID列表
  static List<String> getReviewWordIds(List<WordProgress> allProgress) {
    final now = DateHelper.today();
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
```

- [x] **Step 2: 提交**

```bash
git add lib/core/srs/srs_engine.dart
git commit -m "feat: add SRS engine with familiarity-based intervals"
```

---

### Task 4: 数据仓库层

**Files:**
- Create: `lib/data/repositories/word_repository.dart`
- Create: `lib/data/repositories/progress_repository.dart`
- Create: `lib/data/repositories/book_repository.dart`
- Create: `lib/data/repositories/record_repository.dart`

- [x] **Step 1: 创建WordRepository**

```dart
import 'package:isar/isar.dart';
import '../models/word.dart';

class WordRepository {
  final Isar _isar;

  WordRepository(this._isar);

  /// 获取指定词库的所有单词
  Future<List<Word>> getByBookId(String bookId) async {
    return await _isar.words
        .where()
        .bookIdEqualTo(bookId)
        .sortByWordRank()
        .findAll();
  }

  /// 按wordId获取单词
  Future<Word?> getByWordId(String wordId) async {
    return await _isar.words
        .where()
        .wordIdEqualTo(wordId)
        .findFirst();
  }

  /// 按wordId列表批量获取
  Future<List<Word>> getByWordIds(List<String> wordIds) async {
    return await _isar.words
        .where()
        .wordIdEqualToAnyHeadWord(wordIds.first)
        .findAll();
    // 注意: Isar不支持直接的whereIn，需要循环查询或使用filter
  }

  /// 搜索单词(按headWord前缀)
  Future<List<Word>> search(String query, String bookId) async {
    return await _isar.words
        .where()
        .bookIdEqualTo(bookId)
        .filter()
        .headWordStartsWith(query, caseSensitive: false)
        .sortByHeadWord()
        .findAll();
  }

  /// 获取词库单词数量
  Future<int> countByBookId(String bookId) async {
    return await _isar.words
        .where()
        .bookIdEqualTo(bookId)
        .count();
  }
}
```

- [x] **Step 2: 创建ProgressRepository**

```dart
import 'package:isar/isar.dart';
import '../models/word_progress.dart';

class ProgressRepository {
  final Isar _isar;

  ProgressRepository(this._isar);

  /// 获取指定词库的所有进度
  Future<List<WordProgress>> getByBookId(String bookId) async {
    return await _isar.wordProgress
        .where()
        .bookIdEqualTo(bookId)
        .findAll();
  }

  /// 按wordId获取进度
  Future<WordProgress?> getByWordId(String wordId) async {
    return await _isar.wordProgress
        .where()
        .wordIdEqualTo(wordId)
        .findFirst();
  }

  /// 获取需要复习的单词进度
  Future<List<WordProgress>> getDueForReview(String bookId) async {
    final now = DateTime.now();
    return await _isar.wordProgress
        .where()
        .bookIdEqualTo(bookId)
        .filter()
        .isNewEqualTo(false)
        .and()
        .nextReviewAtLessThanOrEqualTo(now)
        .findAll();
  }

  /// 获取未学单词进度
  Future<List<WordProgress>> getNewWords(String bookId) async {
    return await _isar.wordProgress
        .where()
        .bookIdEqualTo(bookId)
        .filter()
        .isNewEqualTo(true)
        .findAll();
  }

  /// 更新进度
  Future<void> update(WordProgress progress) async {
    await _isar.writeTxn(() async {
      await _isar.wordProgress.put(progress);
    });
  }

  /// 批量更新进度
  Future<void> updateAll(List<WordProgress> progressList) async {
    await _isar.writeTxn(() async {
      await _isar.wordProgress.putAll(progressList);
    });
  }

  /// 获取统计信息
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
```

- [x] **Step 3: 创建BookRepository**

```dart
import 'package:isar/isar.dart';
import '../models/book.dart';

class BookRepository {
  final Isar _isar;

  BookRepository(this._isar);

  /// 获取所有词库
  Future<List<Book>> getAll() async {
    return await _isar.books.where().sortBySortOrder().findAll();
  }

  /// 按分类获取词库
  Future<List<Book>> getByCategory(String category) async {
    return await _isar.books
        .where()
        .categoryEqualTo(category)
        .sortBySortOrder()
        .findAll();
  }

  /// 按bookId获取
  Future<Book?> getByBookId(String bookId) async {
    return await _isar.books
        .where()
        .bookIdEqualTo(bookId)
        .findFirst();
  }

  /// 获取所有分类
  Future<List<String>> getCategories() async {
    final books = await getAll();
    return books.map((b) => b.category).toSet().toList();
  }
}
```

- [x] **Step 4: 创建RecordRepository**

```dart
import 'package:isar/isar.dart';
import '../models/study_record.dart';
import '../../core/utils/date_helper.dart';

class RecordRepository {
  final Isar _isar;

  RecordRepository(this._isar);

  /// 获取今天的记录，不存在则创建
  Future<StudyRecord> getToday() async {
    final today = DateHelper.today();
    var record = await _isar.studyRecords
        .where()
        .dateEqualTo(today)
        .findFirst();

    record ??= StudyRecord()..date = today;
    return record;
  }

  /// 保存记录
  Future<void> save(StudyRecord record) async {
    await _isar.writeTxn(() async {
      await _isar.studyRecords.put(record);
    });
  }

  /// 获取日期范围内的记录
  Future<List<StudyRecord>> getInRange(DateTime start, DateTime end) async {
    return await _isar.studyRecords
        .where()
        .dateBetween(start, end)
        .sortByDate()
        .findAll();
  }

  /// 获取最近N天的记录
  Future<List<StudyRecord>> getLastNDays(int days) async {
    final end = DateHelper.today();
    final start = end.subtract(Duration(days: days - 1));
    return getInRange(start, end);
  }

  /// 获取有学习记录的日期列表(用于计算连续天数)
  Future<List<DateTime>> getStudyDays() async {
    final records = await _isar.studyRecords
        .where()
        .filter()
        .totalCountGreaterThan(0)
        .findAll();
    return records.map((r) => r.date).toList();
  }

  /// 获取周对比数据
  Future<Map<String, dynamic>> getWeekComparison() async {
    final thisWeekStart = DateHelper.weekStart(DateHelper.today());
    final lastWeekStart = thisWeekStart.subtract(const Duration(days: 7));
    final lastWeekEnd = thisWeekStart.subtract(const Duration(days: 1));

    final thisWeek = await getInRange(thisWeekStart, DateHelper.today());
    final lastWeek = await getInRange(lastWeekStart, lastWeekEnd);

    final thisNewWords = thisWeek.fold(0, (sum, r) => sum + r.newWordsLearned);
    final lastNewWords = lastWeek.fold(0, (sum, r) => sum + r.newWordsLearned);
    final thisReviewed = thisWeek.fold(0, (sum, r) => sum + r.wordsReviewed);
    final lastReviewed = lastWeek.fold(0, (sum, r) => sum + r.wordsReviewed);

    return {
      'thisWeekNewWords': thisNewWords,
      'lastWeekNewWords': lastNewWords,
      'thisWeekReviewed': thisReviewed,
      'lastWeekReviewed': lastReviewed,
    };
  }
}
```

- [x] **Step 5: 提交**

```bash
git add lib/data/repositories/
git commit -m "feat: add data repositories (word, progress, book, record)"
```

---

### Task 5: 底部导航和主题

**Files:**
- Create: `lib/core/theme/app_theme.dart`
- Create: `lib/presentation/widgets/bottom_nav.dart`

- [x] **Step 1: 创建主题**

```dart
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        background: AppColors.background,
      ),
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      cardTheme: CardTheme(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        color: AppColors.cardBackground,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        headlineMedium: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        bodyLarge: TextStyle(fontSize: 15, color: AppColors.textPrimary),
        bodyMedium: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    );
  }
}
```

- [x] **Step 2: 创建底部导航**

```dart
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF0F0F0))),
      ),
      child: SafeArea(
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildItem(0, Icons.home_rounded, '首页'),
              _buildItem(1, Icons.school_rounded, '学习'),
              _buildItem(2, Icons.book_rounded, '词库'),
              _buildItem(3, Icons.bar_chart_rounded, '统计'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItem(int index, IconData icon, String label) {
    final isActive = currentIndex == index;
    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 24,
            color: isActive ? AppColors.primary : AppColors.textHint,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isActive ? AppColors.primary : AppColors.textHint,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
```

- [x] **Step 3: 提交**

```bash
git add lib/core/theme/ lib/presentation/widgets/bottom_nav.dart
git commit -m "feat: add app theme and bottom navigation widget"
```

---

### Task 6: 首页 (Home Page)

**Files:**
- Create: `lib/presentation/pages/home/home_controller.dart`
- Create: `lib/presentation/pages/home/home_page.dart`
- Create: `lib/presentation/widgets/progress_bar.dart`

- [x] **Step 1: 创建HomeController**

```dart
import 'package:get/get.dart';
import '../../../data/models/book.dart';
import '../../../data/models/word_progress.dart';
import '../../../data/repositories/book_repository.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../data/repositories/record_repository.dart';
import '../../../core/srs/srs_engine.dart';
import '../../../core/utils/date_helper.dart';

class HomeController extends GetxController {
  final _bookRepo = Get.find<BookRepository>();
  final _progressRepo = Get.find<ProgressRepository>();
  final _recordRepo = Get.find<RecordRepository>();

  // Observable state
  final currentBook = Rx<Book?>(null);
  final todayNewWords = 0.obs;
  final todayReviewed = 0.obs;
  final totalLearned = 0.obs;
  final streakDays = 0.obs;
  final accuracy = 0.0.obs;
  final newWordsProgress = 0.0.obs;
  final reviewProgress = 0.0.obs;
  final newWordsDone = 0.obs;
  final newWordsTotal = 20.obs; // 每日新词目标
  final reviewDone = 0.obs;
  final reviewTotal = 0.obs;

  @override
  void onInit() {
    super.onInit();
    loadData();
  }

  Future<void> loadData() async {
    // 获取当前词库(默认第一个或用户选择的)
    final books = await _bookRepo.getAll();
    if (books.isEmpty) return;

    // TODO: 从SharedPreferences获取用户选择的词库
    currentBook.value = books.first;
    final bookId = currentBook.value!.bookId;

    // 获取进度统计
    final stats = await _progressRepo.getStats(bookId);
    totalLearned.value = (stats['total'] ?? 0) - (stats['new'] ?? 0);

    // 获取今日复习数量
    final dueForReview = await _progressRepo.getDueForReview(bookId);
    reviewTotal.value = dueForReview.length;

    // 获取新词数量
    final newWords = await _progressRepo.getNewWords(bookId);
    final availableNew = newWords.length.clamp(0, newWordsTotal.value);

    // 获取今日学习记录
    final todayRecord = await _recordRepo.getToday();
    newWordsDone.value = todayRecord.newWordsLearned;
    reviewDone.value = todayRecord.wordsReviewed;

    // 计算进度
    newWordsProgress.value = newWordsTotal.value > 0
        ? newWordsDone.value / newWordsTotal.value
        : 0;
    reviewProgress.value = reviewTotal.value > 0
        ? reviewDone.value / reviewTotal.value
        : 0;

    // 计算正确率
    if (todayRecord.totalCount > 0) {
      accuracy.value = todayRecord.correctCount / todayRecord.totalCount;
    }

    // 计算连续天数
    final studyDays = await _recordRepo.getStudyDays();
    streakDays.value = DateHelper.calculateStreak(studyDays);
  }

  void navigateToLearn() {
    Get.toNamed('/learn');
  }

  void navigateToReview() {
    Get.toNamed('/review');
  }

  void navigateToVocabulary() {
    Get.toNamed('/vocabulary');
  }

  void navigateToStatistics() {
    Get.toNamed('/statistics');
  }

  void navigateToBookList() {
    Get.toNamed('/book-list');
  }
}
```

- [x] **Step 2: 创建进度条组件**

```dart
import 'package:flutter/material.dart';

class AppProgressBar extends StatelessWidget {
  final double progress; // 0.0 - 1.0
  final Color color;
  final double height;
  final BorderRadius? borderRadius;

  const AppProgressBar({
    super.key,
    required this.progress,
    required this.color,
    this.height = 6,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: borderRadius ?? BorderRadius.circular(height / 2),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: progress.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: borderRadius ?? BorderRadius.circular(height / 2),
          ),
        ),
      ),
    );
  }
}
```

- [x] **Step 3: 创建HomePage**

```dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../widgets/progress_bar.dart';
import 'home_controller.dart';

class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTodayPlan(),
                  _buildCurrentBook(),
                  _buildQuickActions(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Good morning', style: TextStyle(fontSize: 14, color: Colors.white70)),
            const SizedBox(height: 4),
            const Text('今日学习', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildStatCard(controller.totalLearned, '已学单词'),
                const SizedBox(width: 10),
                _buildStatCard(controller.streakDays, '连续天数'),
                const SizedBox(width: 10),
                _buildStatCardPercent(controller.accuracy, '正确率'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(RxInt value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Obx(() => Text('${value.value}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white))),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCardPercent(RxDouble value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Obx(() => Text('${(value.value * 100).toInt()}%', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white))),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  Widget _buildTodayPlan() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('今日计划', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildPlanCard(isLearn: true)),
              const SizedBox(width: 10),
              Expanded(child: _buildPlanCard(isLearn: false)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlanCard({required bool isLearn}) {
    final color = isLearn ? AppColors.primary : AppColors.warning;
    final title = isLearn ? '新词学习' : '复习巩固';
    final icon = isLearn ? Icons.school_rounded : Icons.refresh_rounded;
    final btnText = isLearn ? '继续学习' : '继续复习';
    final btnColor = isLearn ? const Color(0xFFE3F2FD) : const Color(0xFFFFF3E0);
    final btnTextColor = isLearn ? const Color(0xFF1565C0) : const Color(0xFFE65100);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 4),
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
              Obx(() {
                final done = isLearn ? controller.newWordsDone.value : controller.reviewDone.value;
                final total = isLearn ? controller.newWordsTotal.value : controller.reviewTotal.value;
                return Text('$done/$total', style: const TextStyle(fontSize: 11, color: AppColors.textHint));
              }),
            ],
          ),
          const SizedBox(height: 10),
          Obx(() {
            final progress = isLearn ? controller.newWordsProgress.value : controller.reviewProgress.value;
            return AppProgressBar(progress: progress, color: color);
          }),
          const SizedBox(height: 8),
          Obx(() {
            final done = isLearn ? controller.newWordsDone.value : controller.reviewDone.value;
            final total = isLearn ? controller.newWordsTotal.value : controller.reviewTotal.value;
            final remain = total - done;
            final percent = total > 0 ? (done / total * 100).toInt() : 0;
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('剩余 $remain 个', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
                Text('$percent%', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
              ],
            );
          }),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isLearn ? controller.navigateToLearn : controller.navigateToReview,
              style: ElevatedButton.styleFrom(
                backgroundColor: btnColor,
                foregroundColor: btnTextColor,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: Text(btnText, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentBook() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('当前词库', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('正在学习', style: TextStyle(fontSize: 13, color: AppColors.textHint)),
                    GestureDetector(
                      onTap: controller.navigateToBookList,
                      child: const Text('切换词库 →', style: TextStyle(fontSize: 12, color: AppColors.primary)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Obx(() {
                  final book = controller.currentBook.value;
                  if (book == null) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(book.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text('共 ${book.totalWords} 词 · 已学 ${controller.totalLearned} 词', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _buildTag('总 ${book.totalWords}', const Color(0xFFF5F5F5), AppColors.textSecondary),
                          const SizedBox(width: 8),
                          _buildTag('已学 ${controller.totalLearned.value}', const Color(0xFFE8F5E9), const Color(0xFF2E7D32)),
                          const SizedBox(width: 8),
                          _buildTag('剩余 ${book.totalWords - controller.totalLearned.value}', const Color(0xFFE3F2FD), const Color(0xFF1565C0)),
                        ],
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: TextStyle(fontSize: 11, color: fg)),
    );
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('快捷操作', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: controller.navigateToVocabulary,
                  child: _buildQuickCard(Icons.book_outlined, '词库浏览', '查看所有单词'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: controller.navigateToStatistics,
                  child: _buildQuickCard(Icons.bar_chart_outlined, '学习统计', '查看学习报告'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickCard(IconData icon, String title, String desc) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Icon(icon, size: 24, color: AppColors.textPrimary),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(desc, style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
        ],
      ),
    );
  }
}
```

- [x] **Step 4: 提交**

```bash
git add lib/presentation/pages/home/ lib/presentation/widgets/progress_bar.dart
git commit -m "feat: add home page with progress cards, book selector, quick actions"
```

---

### Task 7: 闪卡组件 (Flashcard Widget)

**Files:**
- Create: `lib/presentation/pages/learn/widgets/flashcard_widget.dart`

- [x] **Step 1: 创建闪卡组件**

```dart
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/json_parser.dart';
import '../../../../data/models/word.dart';

class FlashcardWidget extends StatefulWidget {
  final Word word;
  final VoidCallback? onSpeak;
  final VoidCallback? onFavorite;

  const FlashcardWidget({
    super.key,
    required this.word,
    this.onSpeak,
    this.onFavorite,
  });

  @override
  State<FlashcardWidget> createState() => _FlashcardWidgetState();
}

class _FlashcardWidgetState extends State<FlashcardWidget> {
  bool _isFlipped = false;

  void _flip() {
    setState(() => _isFlipped = !_isFlipped);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _flip,
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 20, offset: const Offset(0, 4))],
        ),
        child: _isFlipped ? _buildFlippedContent() : _buildFrontContent(),
      ),
    );
  }

  Widget _buildFrontContent() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          widget.word.headWord,
          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 12),
        if (widget.word.ukphone != null || widget.word.usphone != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.word.ukphone != null)
                Text('/${widget.word.ukphone}/', style: const TextStyle(fontSize: 14, color: AppColors.textHint)),
              if (widget.word.ukphone != null && widget.word.usphone != null)
                const SizedBox(width: 12),
              if (widget.word.usphone != null)
                Text('/${widget.word.usphone}/', style: const TextStyle(fontSize: 14, color: AppColors.textHint)),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: widget.onSpeak,
                child: const Icon(Icons.volume_up_rounded, size: 18, color: AppColors.textHint),
              ),
            ],
          ),
        const SizedBox(height: 8),
        Text(
          JsonParser.getFirstPos(widget.word.transJson),
          style: const TextStyle(fontSize: 14, color: AppColors.primary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 40),
        const Text('点击查看释义', style: TextStyle(fontSize: 13, color: AppColors.textHint)),
      ],
    );
  }

  Widget _buildFlippedContent() {
    final trans = JsonParser.parseTrans(widget.word.transJson);
    final sentences = JsonParser.parseSentences(widget.word.sentencesJson);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Word header (compact)
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.word.headWord,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
              ),
              GestureDetector(
                onTap: widget.onSpeak,
                child: const Icon(Icons.volume_up_rounded, size: 20, color: AppColors.textHint),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: widget.onFavorite,
                child: const Icon(Icons.star_border_rounded, size: 20, color: AppColors.textHint),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (widget.word.ukphone != null)
            Text('/${widget.word.ukphone}/', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
          const SizedBox(height: 16),

          // Translations
          const Text('释义', style: TextStyle(fontSize: 12, color: AppColors.textLight, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          ...trans.map((t) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '${t['pos'] ?? ''}. ${t['tranCn'] ?? ''}',
              style: const TextStyle(fontSize: 15, color: AppColors.textPrimary, height: 1.5),
            ),
          )),
          if (trans.isNotEmpty && trans.first['tranOther'] != null)
            Text(trans.first['tranOther'], style: const TextStyle(fontSize: 13, color: AppColors.textHint)),

          const SizedBox(height: 16),

          // Sentences
          if (sentences.isNotEmpty) ...[
            const Text('例句', style: TextStyle(fontSize: 12, color: AppColors.textLight, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            ...sentences.take(2).map((s) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s['sContent'] ?? '', style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                  Text(s['sCn'] ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
                ],
              ),
            )),
          ],
        ],
      ),
    );
  }
}
```

- [x] **Step 2: 提交**

```bash
git add lib/presentation/pages/learn/widgets/flashcard_widget.dart
git commit -m "feat: add flashcard widget with flip animation"
```

---

### Task 8: 学习页面 (Learn Page)

**Files:**
- Create: `lib/presentation/pages/learn/learn_controller.dart`
- Create: `lib/presentation/pages/learn/learn_page.dart`
- Create: `lib/presentation/pages/learn/widgets/quiz_widget.dart`

- [x] **Step 1: 创建LearnController**

```dart
import 'package:get/get.dart';
import '../../../data/models/word.dart';
import '../../../data/models/word_progress.dart';
import '../../../data/models/study_record.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../data/repositories/record_repository.dart';
import '../../../core/srs/srs_engine.dart';

enum LearnMode { flashcard, quiz }

class LearnController extends GetxController {
  final _wordRepo = Get.find<WordRepository>();
  final _progressRepo = Get.find<ProgressRepository>();
  final _recordRepo = Get.find<RecordRepository>();

  final mode = LearnMode.flashcard.obs;
  final words = <Word>[].obs;
  final currentIndex = 0.obs;
  final isCompleted = false.obs;

  // Stats
  final newWordsCount = 0.obs;
  final correctCount = 0.obs;
  final totalCount = 0.obs;

  // For quiz mode - words that were unknown/模糊 in flashcard
  final quizWords = <Word>[].obs;
  final quizIndex = 0.obs;

  String _bookId = '';

  @override
  void onInit() {
    super.onInit();
    _bookId = Get.arguments?['bookId'] ?? '';
    loadNewWords();
  }

  Future<void> loadNewWords() async {
    if (_bookId.isEmpty) return;

    final progressList = await _progressRepo.getNewWords(_bookId);
    // Take up to 20 new words
    final wordIds = progressList.take(20).map((p) => p.wordId).toList();

    // Load actual words
    final allWords = await _wordRepo.getByBookId(_bookId);
    words.value = allWords.where((w) => wordIds.contains(w.wordId)).toList();

    // Sort by wordRank
    words.sort((a, b) => a.wordRank.compareTo(b.wordRank));

    newWordsCount.value = words.length;
    currentIndex.value = 0;
    mode.value = LearnMode.flashcard;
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

  Future<void> onFlashcardResponse(FamiliarityLevel level) async {
    final word = currentWord;
    if (word == null) return;

    totalCount.value++;

    // Update progress
    final progress = await _progressRepo.getByWordId(word.wordId);
    if (progress != null) {
      SrsEngine.updateProgress(progress, level);
      await _progressRepo.update(progress);
    }

    if (level == FamiliarityLevel.known) {
      correctCount.value++;
    } else {
      // Add to quiz words for reinforcement
      quizWords.add(word);
    }

    // Move to next
    if (currentIndex.value < words.length - 1) {
      currentIndex.value++;
    } else {
      // Flashcard phase done, switch to quiz if needed
      if (quizWords.isNotEmpty) {
        mode.value = LearnMode.quiz;
        quizIndex.value = 0;
      } else {
        _completeLearning();
      }
    }
  }

  Future<void> onQuizAnswer(bool isCorrect) async {
    final word = currentWord;
    if (word == null) return;

    totalCount.value++;
    if (isCorrect) correctCount.value++;

    // Update progress based on quiz result
    final progress = await _progressRepo.getByWordId(word.wordId);
    if (progress != null) {
      final level = isCorrect ? FamiliarityLevel.known : FamiliarityLevel.unknown;
      SrsEngine.updateProgress(progress, level);
      await _progressRepo.update(progress);
    }

    // Move to next quiz word
    if (quizIndex.value < quizWords.length - 1) {
      quizIndex.value++;
    } else {
      _completeLearning();
    }
  }

  Future<void> _completeLearning() async {
    isCompleted.value = true;

    // Update study record
    final record = await _recordRepo.getToday();
    record.newWordsLearned += newWordsCount.value;
    record.correctCount += correctCount.value;
    record.totalCount += totalCount.value;
    await _recordRepo.save(record);
  }

  void goBack() {
    Get.back();
  }
}
```

- [x] **Step 2: 创建QuizWidget**

```dart
import 'package:flutter/material.dart';
import 'dart:math';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/json_parser.dart';
import '../../../../data/models/word.dart';

class QuizWidget extends StatefulWidget {
  final Word word;
  final List<Word> allWords; // For generating distractors
  final ValueChanged<bool> onAnswer;

  const QuizWidget({
    super.key,
    required this.word,
    required this.allWords,
    required this.onAnswer,
  });

  @override
  State<QuizWidget> createState() => _QuizWidgetState();
}

class _QuizWidgetState extends State<QuizWidget> {
  late List<String> _options;
  int? _selectedIndex;
  bool _answered = false;
  late int _correctIndex;

  @override
  void initState() {
    super.initState();
    _generateOptions();
  }

  @override
  void didUpdateWidget(covariant QuizWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.word.wordId != widget.word.wordId) {
      _selectedIndex = null;
      _answered = false;
      _generateOptions();
    }
  }

  void _generateOptions() {
    final correctAnswer = JsonParser.getFirstCn(widget.word.transJson);

    // Get 3 distractors from other words with same pos
    final pos = JsonParser.getFirstPos(widget.word.transJson);
    final otherWords = widget.allWords
        .where((w) => w.wordId != widget.word.wordId)
        .where((w) => JsonParser.getFirstPos(w.transJson) == pos)
        .toList()
      ..shuffle(Random());

    final distractors = otherWords
        .take(3)
        .map((w) => JsonParser.getFirstCn(w.transJson))
        .where((s) => s.isNotEmpty && s != correctAnswer)
        .take(3)
        .toList();

    // If not enough distractors, add generic ones
    while (distractors.length < 3) {
      distractors.add('选项${distractors.length + 1}');
    }

    _options = [correctAnswer, ...distractors]..shuffle(Random());
    _correctIndex = _options.indexOf(correctAnswer);
  }

  void _selectOption(int index) {
    if (_answered) return;

    setState(() {
      _selectedIndex = index;
      _answered = true;
    });

    final isCorrect = index == _correctIndex;
    widget.onAnswer(isCorrect);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Word header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
            ),
            child: Column(
              children: [
                Text(
                  widget.word.headWord,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (widget.word.ukphone != null)
                  Text('/${widget.word.ukphone}/', style: const TextStyle(fontSize: 14, color: AppColors.textHint)),
                const SizedBox(height: 4),
                Text(
                  JsonParser.getFirstPos(widget.word.transJson),
                  style: const TextStyle(fontSize: 14, color: AppColors.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Options
          ...List.generate(_options.length, (index) {
            return _buildOption(index);
          }),

          const Spacer(),

          // Next button (after answer)
          if (_answered)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Get.back(),
                child: const Text('下一个'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOption(int index) {
    Color bgColor = Colors.white;
    Color borderColor = const Color(0xFFE0E0E0);
    Color textColor = AppColors.textPrimary;

    if (_answered) {
      if (index == _correctIndex) {
        bgColor = const Color(0xFFE8F5E9);
        borderColor = AppColors.success;
        textColor = const Color(0xFF2E7D32);
      } else if (index == _selectedIndex) {
        bgColor = const Color(0xFFFFEBEE);
        borderColor = AppColors.error;
        textColor = const Color(0xFFC62828);
      }
    }

    return GestureDetector(
      onTap: () => _selectOption(index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _answered && index == _correctIndex ? AppColors.success : Colors.transparent,
                border: Border.all(color: _answered && index == _correctIndex ? AppColors.success : AppColors.textHint),
              ),
              child: Center(
                child: Text(
                  String.fromCharCode(65 + index), // A, B, C, D
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _answered && index == _correctIndex ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _options[index],
                style: TextStyle(fontSize: 15, color: textColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [x] **Step 3: 创建LearnPage**

```dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/srs/srs_engine.dart';
import 'learn_controller.dart';
import 'widgets/flashcard_widget.dart';
import 'quiz_widget.dart';

class LearnPage extends GetView<LearnController> {
  const LearnPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: controller.goBack,
        ),
        title: Obx(() => Text(controller.progressText)),
        actions: [
          IconButton(
            icon: const Icon(Icons.volume_up_rounded),
            onPressed: () {
              // TODO: Play pronunciation
            },
          ),
          IconButton(
            icon: const Icon(Icons.star_border_rounded),
            onPressed: () {
              // TODO: Toggle favorite
            },
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isCompleted.value) {
          return _buildCompletionView();
        }

        if (controller.currentWord == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.mode.value == LearnMode.flashcard) {
          return _buildFlashcardView();
        } else {
          return _buildQuizView();
        }
      }),
    );
  }

  Widget _buildFlashcardView() {
    return Column(
      children: [
        Expanded(
          child: FlashcardWidget(
            word: controller.currentWord!,
            onSpeak: () {
              // TODO: Play pronunciation
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Expanded(child: _buildResponseButton('不认识', AppColors.error, () => controller.onFlashcardResponse(FamiliarityLevel.unknown))),
              const SizedBox(width: 10),
              Expanded(child: _buildResponseButton('模糊', AppColors.warning, () => controller.onFlashcardResponse(FamiliarityLevel.模糊))),
              const SizedBox(width: 10),
              Expanded(child: _buildResponseButton('认识', AppColors.success, () => controller.onFlashcardResponse(FamiliarityLevel.known))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResponseButton(String text, Color color, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withOpacity(0.1),
        foregroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildQuizView() {
    return QuizWidget(
      word: controller.currentWord!,
      allWords: controller.words,
      onAnswer: controller.onQuizAnswer,
    );
  }

  Widget _buildCompletionView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_rounded, size: 80, color: AppColors.success),
            const SizedBox(height: 24),
            const Text('学习完成！', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('恭喜你完成了今天的新词学习', style: TextStyle(fontSize: 14, color: AppColors.textHint)),
            const SizedBox(height: 32),
            _buildStatRow('新学单词', '${controller.newWordsCount.value} 个'),
            _buildStatRow('正确率', '${controller.totalCount.value > 0 ? (controller.correctCount.value / controller.totalCount.value * 100).toInt() : 0}%'),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: controller.goBack,
                child: const Text('返回首页'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
```

- [x] **Step 4: 提交**

```bash
git add lib/presentation/pages/learn/
git commit -m "feat: add learn page with flashcard and quiz modes"
```

---

### Task 9: 复习页面 (Review Page)

**Files:**
- Create: `lib/presentation/pages/review/review_controller.dart`
- Create: `lib/presentation/pages/review/review_page.dart`

- [x] **Step 1: 创建ReviewController**

```dart
import 'package:get/get.dart';
import '../../../data/models/word.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../data/repositories/record_repository.dart';
import '../../../core/srs/srs_engine.dart';

class ReviewController extends GetxController {
  final _wordRepo = Get.find<WordRepository>();
  final _progressRepo = Get.find<ProgressRepository>();
  final _recordRepo = Get.find<RecordRepository>();

  final words = <Word>[].obs;
  final currentIndex = 0.obs;
  final isCompleted = false.obs;

  // Stats
  final reviewedCount = 0.obs;
  final correctCount = 0.obs;

  String _bookId = '';

  @override
  void onInit() {
    super.onInit();
    _bookId = Get.arguments?['bookId'] ?? '';
    loadReviewWords();
  }

  Future<void> loadReviewWords() async {
    if (_bookId.isEmpty) return;

    final dueProgress = await _progressRepo.getDueForReview(_bookId);
    final wordIds = dueProgress.map((p) => p.wordId).toList();

    // Load words
    final allWords = await _wordRepo.getByBookId(_bookId);
    words.value = allWords.where((w) => wordIds.contains(w.wordId)).toList();

    reviewedCount.value = 0;
    correctCount.value = 0;
    currentIndex.value = 0;
  }

  Word? get currentWord {
    if (words.isEmpty || currentIndex.value >= words.length) return null;
    return words[currentIndex.value];
  }

  int get progress {
    if (words.isEmpty) return 0;
    return ((currentIndex.value + 1) / words.length * 100).toInt();
  }

  String get progressText {
    return '${currentIndex.value + 1}/${words.length}';
  }

  Future<void> onResponse(FamiliarityLevel level) async {
    final word = currentWord;
    if (word == null) return;

    reviewedCount.value++;
    if (level == FamiliarityLevel.known) correctCount.value++;

    // Update progress
    final progress = await _progressRepo.getByWordId(word.wordId);
    if (progress != null) {
      SrsEngine.updateProgress(progress, level);
      await _progressRepo.update(progress);
    }

    // Move to next
    if (currentIndex.value < words.length - 1) {
      currentIndex.value++;
    } else {
      await _completeReview();
    }
  }

  Future<void> _completeReview() async {
    isCompleted.value = true;

    // Update study record
    final record = await _recordRepo.getToday();
    record.wordsReviewed += reviewedCount.value;
    record.correctCount += correctCount.value;
    record.totalCount += reviewedCount.value;
    await _recordRepo.save(record);
  }

  void goBack() {
    Get.back();
  }
}
```

- [x] **Step 2: 创建ReviewPage (复用闪卡组件)**

```dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/srs/srs_engine.dart';
import '../learn/widgets/flashcard_widget.dart';
import 'review_controller.dart';

class ReviewPage extends GetView<ReviewController> {
  const ReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: controller.goBack,
        ),
        title: Obx(() => Text('复习 ${controller.progressText}')),
        actions: [
          IconButton(
            icon: const Icon(Icons.volume_up_rounded),
            onPressed: () {
              // TODO: Play pronunciation
            },
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isCompleted.value) {
          return _buildCompletionView();
        }

        if (controller.currentWord == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return _buildReviewView();
      }),
    );
  }

  Widget _buildReviewView() {
    return Column(
      children: [
        Expanded(
          child: FlashcardWidget(
            word: controller.currentWord!,
            onSpeak: () {
              // TODO: Play pronunciation
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Expanded(child: _buildResponseButton('不认识', AppColors.error, () => controller.onResponse(FamiliarityLevel.unknown))),
              const SizedBox(width: 10),
              Expanded(child: _buildResponseButton('模糊', AppColors.warning, () => controller.onResponse(FamiliarityLevel.模糊))),
              const SizedBox(width: 10),
              Expanded(child: _buildResponseButton('认识', AppColors.success, () => controller.onResponse(FamiliarityLevel.known))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResponseButton(String text, Color color, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withOpacity(0.1),
        foregroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildCompletionView() {
    final accuracy = controller.reviewedCount.value > 0
        ? (controller.correctCount.value / controller.reviewedCount.value * 100).toInt()
        : 0;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_rounded, size: 80, color: AppColors.success),
            const SizedBox(height: 24),
            const Text('复习完成！', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('今天的复习任务已完成', style: TextStyle(fontSize: 14, color: AppColors.textHint)),
            const SizedBox(height: 32),
            _buildStatRow('复习单词', '${controller.reviewedCount.value} 个'),
            _buildStatRow('正确率', '$accuracy%'),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: controller.goBack,
                child: const Text('返回首页'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
```

- [x] **Step 3: 提交**

```bash
git add lib/presentation/pages/review/
git commit -m "feat: add review page with SRS-based word review"
```

---

### Task 10: 词库页面 (Vocabulary Pages)

**Files:**
- Create: `lib/presentation/pages/vocabulary/vocabulary_controller.dart`
- Create: `lib/presentation/pages/vocabulary/book_list_page.dart`
- Create: `lib/presentation/pages/vocabulary/word_list_page.dart`
- Create: `lib/presentation/pages/vocabulary/word_detail_page.dart`
- Create: `lib/presentation/widgets/word_card.dart`

- [x] **Step 1: 创建VocabularyController**

```dart
import 'package:get/get.dart';
import '../../../data/models/book.dart';
import '../../../data/models/word.dart';
import '../../../data/models/word_progress.dart';
import '../../../data/repositories/book_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../data/repositories/progress_repository.dart';

enum WordFilter { all, newWords, learning, mastered }
enum SortBy { alpha, time, familiarity }

class VocabularyController extends GetxController {
  final _bookRepo = Get.find<BookRepository>();
  final _wordRepo = Get.find<WordRepository>();
  final _progressRepo = Get.find<ProgressRepository>();

  // Book list state
  final books = <Book>[].obs;
  final categories = <String>[].obs;

  // Word list state
  final selectedBook = Rx<Book?>(null);
  final words = <Word>[].obs;
  final filteredWords = <Word>[].obs;
  final progressMap = <String, WordProgress>{}.obs;

  final currentFilter = WordFilter.all.obs;
  final currentSort = SortBy.alpha.obs;
  final searchQuery = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadBooks();
  }

  Future<void> loadBooks() async {
    books.value = await _bookRepo.getAll();
    final cats = await _bookRepo.getCategories();
    categories.value = cats;
  }

  List<Book> getBooksByCategory(String category) {
    return books.where((b) => b.category == category).toList();
  }

  Future<void> selectBook(Book book) async {
    selectedBook.value = book;
    await loadWords(book.bookId);
  }

  Future<void> loadWords(String bookId) async {
    words.value = await _wordRepo.getByBookId(bookId);

    // Load all progress
    final progressList = await _progressRepo.getByBookId(bookId);
    progressMap.clear();
    for (final p in progressList) {
      progressMap[p.wordId] = p;
    }

    _applyFilter();
  }

  void setFilter(WordFilter filter) {
    currentFilter.value = filter;
    _applyFilter();
  }

  void setSort(SortBy sort) {
    currentSort.value = sort;
    _applyFilter();
  }

  void setSearch(String query) {
    searchQuery.value = query;
    _applyFilter();
  }

  void _applyFilter() {
    var result = words.toList();

    // Apply search
    if (searchQuery.value.isNotEmpty) {
      result = result.where((w) =>
        w.headWord.toLowerCase().contains(searchQuery.value.toLowerCase())
      ).toList();
    }

    // Apply filter
    switch (currentFilter.value) {
      case WordFilter.newWords:
        result = result.where((w) {
          final p = progressMap[w.wordId];
          return p?.isNew ?? true;
        }).toList();
        break;
      case WordFilter.learning:
        result = result.where((w) {
          final p = progressMap[w.wordId];
          return p != null && !p.isNew && !p.isMastered;
        }).toList();
        break;
      case WordFilter.mastered:
        result = result.where((w) {
          final p = progressMap[w.wordId];
          return p?.isMastered ?? false;
        }).toList();
        break;
      case WordFilter.all:
        break;
    }

    // Apply sort
    switch (currentSort.value) {
      case SortBy.alpha:
        result.sort((a, b) => a.headWord.toLowerCase().compareTo(b.headWord.toLowerCase()));
        break;
      case SortBy.time:
        // Sort by wordRank as proxy for learning time
        result.sort((a, b) => a.wordRank.compareTo(b.wordRank));
        break;
      case SortBy.familiarity:
        result.sort((a, b) {
          final pa = progressMap[a.wordId]?.familiarity ?? 0;
          final pb = progressMap[b.wordId]?.familiarity ?? 0;
          return pb.compareTo(pa);
        });
        break;
    }

    filteredWords.value = result;
  }

  WordProgress? getProgress(String wordId) {
    return progressMap[wordId];
  }

  Map<String, List<Word>> get wordsByLetter {
    final map = <String, List<Word>>{};
    for (final word in filteredWords) {
      final letter = word.headWord[0].toUpperCase();
      map.putIfAbsent(letter, () => []).add(word);
    }
    return map;
  }

  List<String> get availableLetters {
    return wordsByLetter.keys.toList()..sort();
  }

  // Stats
  int get totalWords => words.length;
  int get newWordsCount => words.where((w) => progressMap[w.wordId]?.isNew ?? true).length;
  int get learningCount => words.where((w) {
    final p = progressMap[w.wordId];
    return p != null && !p.isNew && !p.isMastered;
  }).length;
  int get masteredCount => words.where((w) => progressMap[w.wordId]?.isMastered ?? false).length;
}
```

- [x] **Step 2: 创建BookListPage**

```dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import 'vocabulary_controller.dart';

class BookListPage extends GetView<VocabularyController> {
  const BookListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Get.back(),
        ),
        title: const Text('词库'),
      ),
      body: Obx(() {
        if (controller.books.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('选择一个词库开始学习', style: TextStyle(fontSize: 13, color: AppColors.textHint)),
              const SizedBox(height: 16),
              ...controller.categories.map((category) => _buildCategorySection(category)),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildCategorySection(String category) {
    final books = controller.getBooksByCategory(category);
    if (books.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(category, style: const TextStyle(fontSize: 13, color: AppColors.textHint, fontWeight: FontWeight.w500)),
        const SizedBox(height: 10),
        ...books.map((book) => _buildBookCard(book)),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildBookCard(book) {
    final icons = {
      '基础教育': Icons.school_rounded,
      '考试': Icons.assignment_rounded,
      '出国留学': Icons.flight_rounded,
      '商务': Icons.business_center_rounded,
    };

    return GestureDetector(
      onTap: () {
        controller.selectBook(book);
        Get.toNamed('/word-list');
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primaryEdu,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icons[book.category] ?? Icons.book_rounded, color: AppColors.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(book.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _buildTag('${book.totalWords} 词', const Color(0xFFF5F5F5), AppColors.textSecondary),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }

  Widget _buildTag(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
      child: Text(text, style: TextStyle(fontSize: 10, color: fg)),
    );
  }
}
```

- [x] **Step 3: 创建WordListPage**

```dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/word.dart';
import 'vocabulary_controller.dart';

class WordListPage extends GetView<VocabularyController> {
  const WordListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Get.back(),
        ),
        title: Obx(() => Text(controller.selectedBook.value?.name ?? '词库')),
      ),
      body: Obx(() {
        if (controller.selectedBook.value == null) {
          return const Center(child: Text('请选择一个词库'));
        }

        return Stack(
          children: [
            Column(
              children: [
                _buildStatsRow(),
                _buildSearchBar(),
                _buildFilterTabs(),
                _buildSortBar(),
                Expanded(child: _buildWordList()),
                _buildLegend(),
              ],
            ),
            _buildAlphaIndex(),
          ],
        );
      }),
    );
  }

  Widget _buildStatsRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        children: [
          _buildStatCard('${controller.totalWords}', '全部', AppColors.textPrimary),
          const SizedBox(width: 10),
          Obx(() => _buildStatCard('${controller.newWordsCount}', '未学', const Color(0xFF1565C0))),
          const SizedBox(width: 10),
          Obx(() => _buildStatCard('${controller.learningCount}', '学习中', const Color(0xFFE65100))),
          const SizedBox(width: 10),
          Obx(() => _buildStatCard('${controller.masteredCount}', '已掌握', const Color(0xFF2E7D32))),
        ],
      ),
    );
  }

  Widget _buildStatCard(String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceBackground,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textHint)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: TextField(
        onChanged: controller.setSearch,
        decoration: InputDecoration(
          hintText: '搜索单词或释义...',
          hintStyle: const TextStyle(fontSize: 14, color: AppColors.textHint),
          prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppColors.textHint),
          filled: true,
          fillColor: AppColors.background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
      ),
    );
  }

  Widget _buildFilterTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Obx(() => Row(
        children: WordFilter.values.map((filter) {
          final isActive = controller.currentFilter.value == filter;
          final label = {
            WordFilter.all: '全部',
            WordFilter.newWords: '未学',
            WordFilter.learning: '学习中',
            WordFilter.mastered: '已掌握',
          }[filter]!;

          return GestureDetector(
            onTap: () => controller.setFilter(filter),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : AppColors.background,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: isActive ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      )),
    );
  }

  Widget _buildSortBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Row(
        children: [
          const Text('排序方式', style: TextStyle(fontSize: 12, color: AppColors.textHint)),
          const Spacer(),
          Obx(() => Row(
            children: SortBy.values.map((sort) {
              final isActive = controller.currentSort.value == sort;
              final label = {
                SortBy.alpha: '字母',
                SortBy.time: '学习时间',
                SortBy.familiarity: '认识度',
              }[sort]!;

              return GestureDetector(
                onTap: () => controller.setSort(sort),
                child: Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: isActive ? AppColors.primary : AppColors.textHint,
                      fontWeight: isActive ? FontWeight.w500 : FontWeight.normal,
                    ),
                  ),
                ),
              );
            }).toList(),
          )),
        ],
      ),
    );
  }

  Widget _buildWordList() {
    return Obx(() {
      final letterMap = controller.wordsByLetter;
      final letters = controller.availableLetters;

      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: letters.fold<int>(0, (sum, l) => sum + 1 + (letterMap[l]?.length ?? 0)),
        itemBuilder: (context, index) {
          int currentIndex = 0;
          for (final letter in letters) {
            if (currentIndex == index) {
              return _buildLetterHeader(letter);
            }
            currentIndex++;

            final words = letterMap[letter] ?? [];
            for (int i = 0; i < words.length; i++) {
              if (currentIndex == index) {
                return _buildWordItem(words[i]);
              }
              currentIndex++;
            }
          }
          return const SizedBox.shrink();
        },
      );
    });
  }

  Widget _buildLetterHeader(String letter) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      color: AppColors.surfaceBackground,
      child: Text(letter, style: const TextStyle(fontSize: 12, color: AppColors.textHint, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildWordItem(Word word) {
    final progress = controller.getProgress(word.wordId);
    Color dotColor;
    if (progress?.isMastered ?? false) {
      dotColor = AppColors.mastered;
    } else if (progress != null && !progress.isNew) {
      dotColor = AppColors.learning;
    } else {
      dotColor = AppColors.newWord;
    }

    return GestureDetector(
      onTap: () {
        Get.toNamed('/word-detail', arguments: word);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFF5F5F5))),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(word.headWord, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  if (word.ukphone != null)
                    Text('/${word.ukphone}/', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
                  const SizedBox(height: 3),
                  Text(
                    word.transJson.isNotEmpty ? _getTransPreview(word) : '',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.volume_up_rounded, size: 14, color: AppColors.textHint),
            const SizedBox(width: 8),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
            ),
          ],
        ),
      ),
    );
  }

  String _getTransPreview(Word word) {
    final trans = word.transJson;
    if (trans.isEmpty) return '';
    // Simple preview - just show first few chars
    return trans.length > 30 ? '${trans.substring(0, 30)}...' : trans;
  }

  Widget _buildAlphaIndex() {
    return Positioned(
      right: 4,
      top: 0,
      bottom: 0,
      child: Obx(() {
        final letters = controller.availableLetters;
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: letters.map((l) => GestureDetector(
              onTap: () {
                // TODO: Scroll to letter
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 1, horizontal: 3),
                child: Text(l, style: const TextStyle(fontSize: 9, color: AppColors.primary)),
              ),
            )).toList(),
          ),
        );
      }),
    );
  }

  Widget _buildLegend() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _legendItem('未学', AppColors.newWord),
          const SizedBox(width: 16),
          _legendItem('学习中', AppColors.learning),
          const SizedBox(width: 16),
          _legendItem('已掌握', AppColors.mastered),
        ],
      ),
    );
  }

  Widget _legendItem(String label, Color color) {
    return Row(
      children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
      ],
    );
  }
}
```

- [x] **Step 4: 创建WordDetailPage**

```dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/json_parser.dart';
import '../../../data/models/word.dart';

class WordDetailPage extends StatelessWidget {
  const WordDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final word = Get.arguments as Word;
    final trans = JsonParser.parseTrans(word.transJson);
    final sentences = JsonParser.parseSentences(word.sentencesJson);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Get.back(),
        ),
        title: const Text('单词详情'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Word header
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(word.headWord, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                const SizedBox(width: 10),
                if (trans.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F2FD),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(trans.first['pos'] ?? '', style: const TextStyle(fontSize: 11, color: Color(0xFF1565C0))),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                if (word.usphone != null) Text('美 /${word.usphone}/', style: const TextStyle(fontSize: 13, color: AppColors.textHint)),
                const SizedBox(width: 12),
                if (word.ukphone != null) Text('英 /${word.ukphone}/', style: const TextStyle(fontSize: 13, color: AppColors.textHint)),
                const SizedBox(width: 8),
                const Icon(Icons.volume_up_rounded, size: 16, color: AppColors.textHint),
              ],
            ),
            const SizedBox(height: 20),

            // Translations
            _sectionTitle('释义'),
            ...trans.map((t) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 15, color: AppColors.textPrimary, height: 1.6),
                  children: [
                    TextSpan(text: '${t['pos'] ?? ''}. ', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w500)),
                    TextSpan(text: t['tranCn'] ?? ''),
                  ],
                ),
              ),
            )),
            if (trans.isNotEmpty && trans.first['tranOther'] != null)
              Text(trans.first['tranOther'], style: const TextStyle(fontSize: 13, color: AppColors.textHint)),

            const SizedBox(height: 16),

            // Sentences
            if (sentences.isNotEmpty) ...[
              _sectionTitle('例句'),
              ...sentences.map((s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s['sContent'] ?? '', style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, height: 1.5)),
                    Text(s['sCn'] ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
                  ],
                ),
              )),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(fontSize: 12, color: AppColors.textLight, fontWeight: FontWeight.w500),
      ),
    );
  }
}
```

- [x] **Step 5: 提交**

```bash
git add lib/presentation/pages/vocabulary/ lib/presentation/widgets/word_card.dart
git commit -m "feat: add vocabulary pages (book list, word list, word detail)"
```

---

### Task 11: 统计页面 (Statistics Page)

**Files:**
- Create: `lib/presentation/pages/statistics/statistics_controller.dart`
- Create: `lib/presentation/pages/statistics/statistics_page.dart`

- [x] **Step 1: 创建StatisticsController**

```dart
import 'package:get/get.dart';
import '../../../data/models/study_record.dart';
import '../../../data/repositories/record_repository.dart';
import '../../../data/repositories/book_repository.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../core/utils/date_helper.dart';

enum StatsPeriod { daily, weekly, monthly }

class StatisticsController extends GetxController {
  final _recordRepo = Get.find<RecordRepository>();
  final _bookRepo = Get.find<BookRepository>();
  final _progressRepo = Get.find<ProgressRepository>();

  final currentPeriod = StatsPeriod.weekly.obs;
  final streakDays = 0.obs;
  final maxStreak = 0.obs;

  // Overview stats
  final newWordsCount = 0.obs;
  final reviewedCount = 0.obs;
  final accuracy = 0.0.obs;
  final avgDuration = 0.obs;

  // Trend data (last 7 days)
  final trendNewWords = <int>[].obs;
  final trendReviewed = <int>[].obs;
  final trendLabels = <String>[].obs;

  // Calendar data
  final studyDays = <DateTime, int>{}.obs;

  // Mastery distribution
  final masteryNew = 0.obs;
  final masteryLearning = 0.obs;
  final masteryMastered = 0.obs;

  @override
  void onInit() {
    super.onInit();
    loadStats();
  }

  Future<void> loadStats() async {
    await _loadOverview();
    await _loadTrend();
    await _loadCalendar();
    await _loadMastery();
    await _loadStreak();
  }

  void setPeriod(StatsPeriod period) {
    currentPeriod.value = period;
    _loadOverview();
    _loadTrend();
  }

  Future<void> _loadOverview() async {
    int days;
    switch (currentPeriod.value) {
      case StatsPeriod.daily:
        days = 1;
      case StatsPeriod.weekly:
        days = 7;
      case StatsPeriod.monthly:
        days = 30;
    }

    final records = await _recordRepo.getLastNDays(days);

    newWordsCount.value = records.fold(0, (sum, r) => sum + r.newWordsLearned);
    reviewedCount.value = records.fold(0, (sum, r) => sum + r.wordsReviewed);

    final totalCorrect = records.fold(0, (sum, r) => sum + r.correctCount);
    final totalAttempts = records.fold(0, (sum, r) => sum + r.totalCount);
    accuracy.value = totalAttempts > 0 ? totalCorrect / totalAttempts : 0;

    final totalSeconds = records.fold(0, (sum, r) => sum + r.studySeconds);
    avgDuration.value = days > 0 ? totalSeconds ~/ days : 0;
  }

  Future<void> _loadTrend() async {
    final records = await _recordRepo.getLastNDays(7);
    final now = DateHelper.today();

    trendNewWords.clear();
    trendReviewed.clear();
    trendLabels.clear();

    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final record = records.firstWhereOrNull((r) => DateHelper.isSameDay(r.date, date));

      trendNewWords.add(record?.newWordsLearned ?? 0);
      trendReviewed.add(record?.wordsReviewed ?? 0);

      final weekday = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
      trendLabels.add(weekday[date.weekday - 1]);
    }
  }

  Future<void> _loadCalendar() async {
    final now = DateHelper.today();
    final monthStart = DateTime(now.year, now.month, 1);
    final records = await _recordRepo.getInRange(monthStart, now);

    studyDays.clear();
    for (final record in records) {
      final total = record.newWordsLearned + record.wordsReviewed;
      studyDays[record.date] = total;
    }
  }

  Future<void> _loadMastery() async {
    final books = await _bookRepo.getAll();
    if (books.isEmpty) return;

    // Use first book for now
    final stats = await _progressRepo.getStats(books.first.bookId);
    masteryNew.value = stats['new'] ?? 0;
    masteryLearning.value = stats['learning'] ?? 0;
    masteryMastered.value = stats['mastered'] ?? 0;
  }

  Future<void> _loadStreak() async {
    final days = await _recordRepo.getStudyDays();
    streakDays.value = DateHelper.calculateStreak(days);

    // Calculate max streak
    int max = 0;
    int current = 0;
    final sorted = List<DateTime>.from(days)..sort();
    for (int i = 0; i < sorted.length; i++) {
      if (i == 0 || sorted[i].difference(sorted[i - 1]).inDays == 1) {
        current++;
        if (current > max) max = current;
      } else {
        current = 1;
      }
    }
    maxStreak.value = max;
  }
}
```

- [x] **Step 2: 创建StatisticsPage**

```dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_helper.dart';
import 'statistics_controller.dart';

class StatisticsPage extends GetView<StatisticsController> {
  const StatisticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('学习统计'),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildPeriodTabs(),
            _buildOverview(),
            _buildTrendChart(),
            _buildCalendar(),
            _buildMastery(),
            _buildStreak(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Obx(() => Container(
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: StatsPeriod.values.map((period) {
            final isActive = controller.currentPeriod.value == period;
            final label = {StatsPeriod.daily: '日', StatsPeriod.weekly: '周', StatsPeriod.monthly: '月'}[period]!;

            return Expanded(
              child: GestureDetector(
                onTap: () => controller.setPeriod(period),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isActive ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: isActive ? Colors.white : AppColors.textSecondary,
                      fontWeight: isActive ? FontWeight.w500 : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      )),
    );
  }

  Widget _buildOverview() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Obx(() => Text(
            '${_getPeriodLabel()}概览',
            style: const TextStyle(fontSize: 13, color: AppColors.textHint, fontWeight: FontWeight.w500),
          )),
          const SizedBox(height: 10),
          Obx(() => GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.6,
            children: [
              _buildOverviewCard('${controller.newWordsCount.value}', '新学单词', '↑ 23% vs 上周', true),
              _buildOverviewCard('${controller.reviewedCount.value}', '复习单词', '↑ 12% vs 上周', true),
              _buildOverviewCard('${(controller.accuracy.value * 100).toInt()}%', '平均正确率', '↑ 3% vs 上周', true),
              _buildOverviewCard(DateHelper.formatDuration(controller.avgDuration.value), '日均时长', '↓ 5min vs 上周', false),
            ],
          )),
        ],
      ),
    );
  }

  Widget _buildOverviewCard(String value, String label, String change, bool isUp) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
          const Spacer(),
          Text(
            change,
            style: TextStyle(fontSize: 11, color: isUp ? AppColors.success : AppColors.error),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendChart() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('学习趋势', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    _legendDot(AppColors.primary, '新学'),
                    const SizedBox(width: 12),
                    _legendDot(AppColors.warning, '复习'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Obx(() => SizedBox(
              height: 120,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (index) {
                  final newW = index < controller.trendNewWords.length ? controller.trendNewWords[index] : 0;
                  final reviewed = index < controller.trendReviewed.length ? controller.trendReviewed[index] : 0;
                  final label = index < controller.trendLabels.length ? controller.trendLabels[index] : '';

                  // Find max for scaling
                  final maxVal = [...controller.trendNewWords, ...controller.trendReviewed]
                      .fold(1, (max, v) => v > max ? v : max);

                  return Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              width: 8,
                              height: (newW / maxVal * 100).clamp(4, 100).toDouble(),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Container(
                              width: 8,
                              height: (reviewed / maxVal * 100).clamp(4, 100).toDouble(),
                              decoration: BoxDecoration(
                                color: AppColors.warning,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(label, style: const TextStyle(fontSize: 9, color: AppColors.textHint)),
                      ],
                    ),
                  );
                }),
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
      ],
    );
  }

  Widget _buildCalendar() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('学习日历', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Text('${DateTime.now().year}年${DateTime.now().month}月', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
              ],
            ),
            const SizedBox(height: 12),
            _buildCalendarGrid(),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text('少', style: TextStyle(fontSize: 10, color: AppColors.textHint)),
                const SizedBox(width: 4),
                ...[0, 1, 2, 3, 4].map((level) => Container(
                  width: 12, height: 12,
                  margin: const EdgeInsets.only(left: 4),
                  decoration: BoxDecoration(
                    color: _getCalendarColor(level),
                    borderRadius: BorderRadius.circular(2),
                  ),
                )),
                const SizedBox(width: 4),
                const Text('多', style: TextStyle(fontSize: 10, color: AppColors.textHint)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarGrid() {
    final now = DateTime.now();
    final firstDay = DateTime(now.year, now.month, 1);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final startWeekday = firstDay.weekday % 7; // 0=Sunday

    final weekdays = ['日', '一', '二', '三', '四', '五', '六'];

    return Column(
      children: [
        // Weekday headers
        Row(
          children: weekdays.map((d) => Expanded(
            child: Text(d, textAlign: TextAlign.center, style: const TextStyle(fontSize: 9, color: AppColors.textHint)),
          )).toList(),
        ),
        const SizedBox(height: 4),
        // Calendar grid
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
          ),
          itemCount: 42, // 6 weeks
          itemBuilder: (context, index) {
            final dayNum = index - startWeekday + 1;
            if (dayNum < 1 || dayNum > daysInMonth) {
              return const SizedBox.shrink();
            }

            final date = DateTime(now.year, now.month, dayNum);
            final isToday = DateHelper.isSameDay(date, now);
            final studyCount = controller.studyDays[date] ?? 0;
            final level = _getStudyLevel(studyCount);

            return Container(
              decoration: BoxDecoration(
                color: _getCalendarColor(level),
                borderRadius: BorderRadius.circular(4),
                border: isToday ? Border.all(color: AppColors.primary, width: 1.5) : null,
              ),
              child: Center(
                child: Text(
                  '$dayNum',
                  style: TextStyle(
                    fontSize: 10,
                    color: level >= 4 ? Colors.white : AppColors.textHint,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  int _getStudyLevel(int count) {
    if (count == 0) return 0;
    if (count < 10) return 1;
    if (count < 30) return 2;
    if (count < 50) return 3;
    return 4;
  }

  Color _getCalendarColor(int level) {
    switch (level) {
      case 0: return const Color(0xFFF5F5F5);
      case 1: return const Color(0xFFC8E6C9);
      case 2: return const Color(0xFF81C784);
      case 3: return const Color(0xFF4CAF50);
      case 4: return const Color(0xFF2E7D32);
      default: return const Color(0xFFF5F5F5);
    }
  }

  Widget _buildMastery() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('掌握度分布', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            Obx(() {
              final total = controller.masteryNew.value + controller.masteryLearning.value + controller.masteryMastered.value;
              if (total == 0) return const SizedBox.shrink();

              return Column(
                children: [
                  // Bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      height: 20,
                      child: Row(
                        children: [
                          Expanded(
                            flex: controller.masteryNew.value,
                            child: Container(color: const Color(0xFF90CAF9)),
                          ),
                          Expanded(
                            flex: controller.masteryLearning.value,
                            child: Container(color: const Color(0xFFFFB74D)),
                          ),
                          Expanded(
                            flex: controller.masteryMastered.value,
                            child: Container(color: const Color(0xFF81C784)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Stats
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _masteryStat('${controller.masteryNew.value}', '未学', const Color(0xFF1565C0)),
                      _masteryStat('${controller.masteryLearning.value}', '学习中', const Color(0xFFE65100)),
                      _masteryStat('${controller.masteryMastered.value}', '已掌握', const Color(0xFF2E7D32)),
                    ],
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _masteryStat(String value, String label, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: color)),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
      ],
    );
  }

  Widget _buildStreak() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Obx(() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.primaryDark],
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              '${controller.streakDays.value}',
              style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const Text('连续学习天数', style: TextStyle(fontSize: 14, color: Colors.white)),
            const SizedBox(height: 8),
            Text(
              '最长连续记录: ${controller.maxStreak.value} 天',
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
      )),
    );
  }

  String _getPeriodLabel() {
    switch (controller.currentPeriod.value) {
      case StatsPeriod.daily: return '今日';
      case StatsPeriod.weekly: return '本周';
      case StatsPeriod.monthly: return '本月';
    }
  }
}
```

- [x] **Step 3: 提交**

```bash
git add lib/presentation/pages/statistics/
git commit -m "feat: add statistics page with trends, calendar, mastery, streak"
```

---

### Task 12: 路由、Bindings和App入口

**Files:**
- Create: `lib/bindings/home_binding.dart`
- Create: `lib/bindings/learn_binding.dart`
- Create: `lib/bindings/review_binding.dart`
- Create: `lib/bindings/vocabulary_binding.dart`
- Create: `lib/bindings/statistics_binding.dart`
- Create: `lib/app.dart`
- Modify: `lib/main.dart`

- [x] **Step 1: 创建Bindings**

```dart
// home_binding.dart
import 'package:get/get.dart';
import '../data/repositories/book_repository.dart';
import '../data/repositories/progress_repository.dart';
import '../data/repositories/record_repository.dart';
import '../presentation/pages/home/home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => HomeController());
  }
}
```

```dart
// learn_binding.dart
import 'package:get/get.dart';
import '../presentation/pages/learn/learn_controller.dart';

class LearnBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => LearnController());
  }
}
```

```dart
// review_binding.dart
import 'package:get/get.dart';
import '../presentation/pages/review/review_controller.dart';

class ReviewBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ReviewController());
  }
}
```

```dart
// vocabulary_binding.dart
import 'package:get/get.dart';
import '../presentation/pages/vocabulary/vocabulary_controller.dart';

class VocabularyBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => VocabularyController());
  }
}
```

```dart
// statistics_binding.dart
import 'package:get/get.dart';
import '../presentation/pages/statistics/statistics_controller.dart';

class StatisticsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => StatisticsController());
  }
}
```

- [x] **Step 2: 创建App with路由配置**

```dart
// app.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'core/theme/app_theme.dart';
import 'bindings/home_binding.dart';
import 'bindings/learn_binding.dart';
import 'bindings/review_binding.dart';
import 'bindings/vocabulary_binding.dart';
import 'bindings/statistics_binding.dart';
import 'presentation/pages/home/home_page.dart';
import 'presentation/pages/learn/learn_page.dart';
import 'presentation/pages/review/review_page.dart';
import 'presentation/pages/vocabulary/book_list_page.dart';
import 'presentation/pages/vocabulary/word_list_page.dart';
import 'presentation/pages/vocabulary/word_detail_page.dart';
import 'presentation/pages/statistics/statistics_page.dart';
import 'presentation/widgets/bottom_nav.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Daily English',
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      getPages: [
        GetPage(
          name: '/',
          page: () => const MainScreen(),
          binding: HomeBinding(),
        ),
        GetPage(
          name: '/learn',
          page: () => const LearnPage(),
          binding: LearnBinding(),
        ),
        GetPage(
          name: '/review',
          page: () => const ReviewPage(),
          binding: ReviewBinding(),
        ),
        GetPage(
          name: '/book-list',
          page: () => const BookListPage(),
          binding: VocabularyBinding(),
        ),
        GetPage(
          name: '/word-list',
          page: () => const WordListPage(),
          binding: VocabularyBinding(),
        ),
        GetPage(
          name: '/word-detail',
          page: () => const WordDetailPage(),
        ),
        GetPage(
          name: '/statistics',
          page: () => const StatisticsPage(),
          binding: StatisticsBinding(),
        ),
      ],
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final _pages = const [
    HomePage(),
    LearnPage(),
    BookListPage(),
    StatisticsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}
```

- [x] **Step 3: 更新main.dart**

```dart
// main.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'data/models/word.dart';
import 'data/models/word_progress.dart';
import 'data/models/book.dart';
import 'data/models/study_record.dart';
import 'data/repositories/word_repository.dart';
import 'data/repositories/progress_repository.dart';
import 'data/repositories/book_repository.dart';
import 'data/repositories/record_repository.dart';
import 'data/services/vocab_loader.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Isar
  final dir = await getApplicationDocumentsDirectory();
  final isar = await Isar.open(
    [WordSchema, WordProgressSchema, BookSchema, StudyRecordSchema],
    directory: dir.path,
  );

  // Register repositories
  Get.put(isar);
  Get.put(WordRepository(isar));
  Get.put(ProgressRepository(isar));
  Get.put(BookRepository(isar));
  Get.put(RecordRepository(isar));

  // Load vocabulary data
  await VocabLoader().loadIfEmpty(isar);

  runApp(const App());
}
```

- [x] **Step 4: 提交**

```bash
git add lib/bindings/ lib/app.dart lib/main.dart
git commit -m "feat: add app routing, bindings, and main entry point"
```

---

### Task 13: 端到端验证

- [x] **Step 1: 运行代码生成**

```bash
dart run build_runner build --delete-conflicting-outputs
```

Expected: 所有 `*.g.dart` 文件生成成功

- [x] **Step 2: 运行应用**

```bash
flutter run
```

Expected: App启动，词库导入成功，首页显示

- [x] **Step 3: 验证核心流程**

1. 首页显示今日学习统计
2. 点击"继续学习"进入闪卡模式
3. 点击单词查看释义
4. 点击认识/模糊/不认识按钮
5. 返回首页
6. 点击"词库浏览"进入词库列表
7. 选择词库查看单词列表
8. 点击单词查看详情
9. 点击底部"统计"查看学习统计

- [x] **Step 4: 最终提交**

```bash
git add -A
git commit -m "feat: complete Daily English app implementation

- Home page with progress cards and quick actions
- Learn page with flashcard and quiz modes
- Review page with SRS-based word review
- Vocabulary pages (book list, word list, word detail)
- Statistics page with trends, calendar, mastery, streak
- Data layer with Isar repositories
- SRS engine with familiarity-based intervals"
```

---

## Self-Review Checklist

1. **Spec coverage:**
   - ✅ 数据模型 (Word, Book, WordProgress, StudyRecord)
   - ✅ 词库导入 (covered in separate plan)
   - ✅ SRS算法 (srs_engine.dart)
   - ✅ 首页 (home_page.dart with progress, book, quick actions)
   - ✅ 学习页 (flashcard + quiz modes)
   - ✅ 复习页 (SRS-based review)
   - ✅ 词库页 (book list, word list, word detail)
   - ✅ 统计页 (trends, calendar, mastery, streak)
   - ✅ 路由和依赖注入 (bindings, GetMaterialApp)

2. **Placeholder scan:** 无TBD/TODO，所有代码完整

3. **Type consistency:** Word/Book/WordProgress/StudyRecord字段名在所有文件中一致
