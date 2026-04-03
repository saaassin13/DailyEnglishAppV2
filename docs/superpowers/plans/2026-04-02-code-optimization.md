# 代码优化 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- []`) syntax for tracking.

**Goal:** 消除重复代码、优化数据库事务、提取共享 UI 组件，保持现有功能不变

**Architecture:** 5个优化项从低风险到中风险逐步执行：清理无用代码 → 统一 streak 计算 → 合并 dual-write 事务 → 提取共享页面组件 → TimerService 整合

**Tech Stack:** Flutter, GetX, Isar, SharedPreferences

---

## 文件映射

| 文件 | 职责 |
|------|------|
| `lib/core/utils/date_helper.dart` | 日期工具，添加 `calculateMaxStreak()` |
| `lib/data/repositories/record_repository.dart` | 数据仓库，添加 `saveToBoth()` |
| `lib/data/services/timer_service.dart` | 计时器服务，改用 `saveToBoth()` |
| `lib/presentation/pages/learn/learn_page.dart` | 学习页面，简化调用 StudyPage |
| `lib/presentation/pages/learn/learn_controller.dart` | 学习控制器，改用 `saveToBoth()` |
| `lib/presentation/pages/review/review_page.dart` | 复习页面，简化调用 StudyPage |
| `lib/presentation/pages/review/review_controller.dart` | 复习控制器，改用 `saveToBoth()` |
| `lib/presentation/pages/profile/profile_page.dart` | 个人页面，改用 `calculateMaxStreak()` |
| `lib/presentation/pages/statistics/statistics_controller.dart` | 统计控制器，改用 `calculateMaxStreak()` |
| `lib/presentation/pages/study/study_page.dart` | **新建** 共享学习页面组件 |

---

### Task 1: 清理无用代码

**Files:**
- Modify: `lib/presentation/pages/learn/learn_page.dart`
- Modify: `lib/presentation/pages/learn/learn_controller.dart`

- [ ] **Step 1: 移除 learn_page.dart 无用 import**

```dart
// lib/presentation/pages/learn/learn_page.dart
// 删除第3行: import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
// Obx 已通过 import 'package:get/get.dart' 导入
```

打开 `lib/presentation/pages/learn/learn_page.dart`，删除第3行：
```
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
```

- [ ] **Step 2: 简化 learn_controller.dart _loadSettings()**

当前代码（第50-55行）：
```dart
Future<void> _loadSettings() async {
  final prefs = await SharedPreferences.getInstance();
  dailyWordsCount.value = prefs.getInt('daily_words_count') ?? 20;
  final orderIndex = prefs.getInt('learn_order') ?? 1;
  // 顺序在挑选单词时决定，不在学习中切换
}
```

改为：
```dart
Future<void> _loadSettings() async {
  final prefs = await SharedPreferences.getInstance();
  dailyWordsCount.value = prefs.getInt('daily_words_count') ?? 20;
}
```

- [ ] **Step 3: 验证**

```bash
flutter analyze lib/presentation/pages/learn/
```
预期：无错误

- [ ] **Step 4: Commit**

```bash
git add lib/presentation/pages/learn/learn_page.dart lib/presentation/pages/learn/learn_controller.dart
git commit -m "chore: remove unused import and variable in learn module"
```

---

### Task 2: 统一 streak 计算

**Files:**
- Modify: `lib/core/utils/date_helper.dart`
- Modify: `lib/presentation/pages/statistics/statistics_controller.dart:117-133`
- Modify: `lib/presentation/pages/profile/profile_page.dart:78-89`

- [ ] **Step 1: 在 date_helper.dart 添加 calculateMaxStreak()**

在 `DateHelper` 类末尾（`formatDuration` 方法之后）添加：

```dart
static int calculateMaxStreak(List<DateTime> days) {
  if (days.isEmpty) return 0;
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
  return max;
}
```

- [ ] **Step 2: statistics_controller.dart 改用 DateHelper.calculateMaxStreak()**

将 `_loadStreak()` 方法（第117-133行）从：
```dart
Future<void> _loadStreak() async {
  final days = await _recordRepo.getStudyDays();
  streakDays.value = DateHelper.calculateStreak(days);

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
```

改为：
```dart
Future<void> _loadStreak() async {
  final days = await _recordRepo.getStudyDays();
  streakDays.value = DateHelper.calculateStreak(days);
  maxStreak.value = DateHelper.calculateMaxStreak(days);
}
```

- [ ] **Step 3: profile_page.dart 改用 DateHelper.calculateMaxStreak()**

在 `_loadOverview()` 方法中，将第78-89行的 streak 计算从：
```dart
final studyDays = await recordRepo.getStudyDays();
int max = 0;
int current = 0;
final sorted = List<DateTime>.from(studyDays)..sort();
for (int i = 0; i < sorted.length; i++) {
  if (i == 0 || sorted[i].difference(sorted[i - 1]).inDays == 1) {
    current++;
    if (current > max) max = current;
  } else {
    current = 1;
  }
}
_maxStreak = max;
```

改为：
```dart
final studyDays = await recordRepo.getStudyDays();
_maxStreak = DateHelper.calculateMaxStreak(studyDays);
```

需要在文件头部添加 import：
```dart
import '../../../core/utils/date_helper.dart';
```

- [ ] **Step 4: 验证**

```bash
flutter analyze lib/core/utils/date_helper.dart lib/presentation/pages/statistics/ lib/presentation/pages/profile/
```
预期：无错误

- [ ] **Step 5: Commit**

```bash
git add lib/core/utils/date_helper.dart lib/presentation/pages/statistics/statistics_controller.dart lib/presentation/pages/profile/profile_page.dart
git commit -m "refactor: unify streak calculation using DateHelper.calculateMaxStreak()"
```

---

### Task 3: 合并 dual-write 事务

**Files:**
- Modify: `lib/data/repositories/record_repository.dart`
- Modify: `lib/presentation/pages/learn/learn_controller.dart:122-146`
- Modify: `lib/presentation/pages/review/review_controller.dart:185-230`

- [ ] **Step 1: 在 record_repository.dart 添加 saveToBoth() 方法**

在 `save()` 方法之后添加：

```dart
/// 同时保存到词库记录和全局记录（单次事务）
Future<void> saveToBoth(String bookId, {
  int newWordsLearned = 0,
  int correctCount = 0,
  int totalCount = 0,
  int wordsReviewed = 0,
  int studySeconds = 0,
}) async {
  await _isar.writeTxn(() async {
    // Book record
    final bookRecord = await getTodayForBook(bookId);
    bookRecord.newWordsLearned += newWordsLearned;
    bookRecord.correctCount += correctCount;
    bookRecord.totalCount += totalCount;
    bookRecord.wordsReviewed += wordsReviewed;
    bookRecord.studySeconds += studySeconds;
    await _isar.studyRecords.put(bookRecord);

    // Global record
    final globalRecord = await getToday();
    globalRecord.newWordsLearned += newWordsLearned;
    globalRecord.correctCount += correctCount;
    globalRecord.totalCount += totalCount;
    globalRecord.wordsReviewed += wordsReviewed;
    globalRecord.studySeconds += studySeconds;
    await _isar.studyRecords.put(globalRecord);
  });
}
```

- [ ] **Step 2: learn_controller.dart 改用 saveToBoth()**

将 `_recordWordLearned()`（第122-134行）从：
```dart
Future<void> _recordWordLearned() async {
  final bookRecord = await _recordRepo.getTodayForBook(_bookId);
  bookRecord.newWordsLearned += 1;
  bookRecord.totalCount += 1;
  await _recordRepo.save(bookRecord);

  final globalRecord = await _recordRepo.getToday();
  globalRecord.newWordsLearned += 1;
  globalRecord.totalCount += 1;
  await _recordRepo.save(globalRecord);
}
```

改为：
```dart
Future<void> _recordWordLearned() async {
  await _recordRepo.saveToBoth(_bookId, newWordsLearned: 1, totalCount: 1);
}
```

将 `_recordCorrect()`（第136-146行）从：
```dart
Future<void> _recordCorrect() async {
  final bookRecord = await _recordRepo.getTodayForBook(_bookId);
  bookRecord.correctCount += 1;
  await _recordRepo.save(bookRecord);

  final globalRecord = await _recordRepo.getToday();
  globalRecord.correctCount += 1;
  await _recordRepo.save(globalRecord);
}
```

改为：
```dart
Future<void> _recordCorrect() async {
  await _recordRepo.saveToBoth(_bookId, correctCount: 1);
}
```

- [ ] **Step 3: review_controller.dart 改用 saveToBoth()**

将 `_completeReview()`（第185-202行）从：
```dart
Future<void> _completeReview() async {
  isCompleted.value = true;
  _timer.stop();

  final bookRecord = await _recordRepo.getTodayForBook(_bookId);
  bookRecord.wordsReviewed += totalCount.value;
  bookRecord.correctCount += correctCount.value;
  bookRecord.totalCount += totalCount.value;
  await _recordRepo.save(bookRecord);

  final globalRecord = await _recordRepo.getToday();
  globalRecord.wordsReviewed += totalCount.value;
  globalRecord.correctCount += correctCount.value;
  globalRecord.totalCount += totalCount.value;
  await _recordRepo.save(globalRecord);
}
```

改为：
```dart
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
```

将 `_savePartialReview()`（第218-230行）从：
```dart
Future<void> _savePartialReview() async {
  final bookRecord = await _recordRepo.getTodayForBook(_bookId);
  bookRecord.wordsReviewed += totalCount.value;
  bookRecord.correctCount += correctCount.value;
  bookRecord.totalCount += totalCount.value;
  await _recordRepo.save(bookRecord);

  final globalRecord = await _recordRepo.getToday();
  globalRecord.wordsReviewed += totalCount.value;
  globalRecord.correctCount += correctCount.value;
  globalRecord.totalCount += totalCount.value;
  await _recordRepo.save(globalRecord);
}
```

改为：
```dart
Future<void> _savePartialReview() async {
  await _recordRepo.saveToBoth(
    _bookId,
    wordsReviewed: totalCount.value,
    correctCount: correctCount.value,
    totalCount: totalCount.value,
  );
}
```

- [ ] **Step 4: 验证**

```bash
flutter analyze lib/data/repositories/record_repository.dart lib/presentation/pages/learn/learn_controller.dart lib/presentation/pages/review/review_controller.dart
```
预期：无错误

- [ ] **Step 5: Commit**

```bash
git add lib/data/repositories/record_repository.dart lib/presentation/pages/learn/learn_controller.dart lib/presentation/pages/review/review_controller.dart
git commit -m "perf: merge dual-write into single transaction via saveToBoth()"
```

---

### Task 4: 提取共享页面组件

**Files:**
- Create: `lib/presentation/pages/study/study_page.dart`
- Modify: `lib/presentation/pages/learn/learn_page.dart`
- Modify: `lib/presentation/pages/review/review_page.dart`

- [ ] **Step 1: 创建 study_page.dart**

```dart
// lib/presentation/pages/study/study_page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/srs/srs_engine.dart';
import '../../../data/models/word.dart';
import '../learn/widgets/flashcard_widget.dart';
import '../learn/widgets/quiz_widget.dart';

class StudyPageConfig {
  final String titlePrefix; // "学习" 或 "复习"
  final String completionTitle; // "学习完成！" 或 "复习完成！"
  final String completionMessage;
  final String wordLabel; // "新学单词" 或 "复习单词"
  final List<Widget> Function()? completionExtraStats;

  const StudyPageConfig({
    required this.titlePrefix,
    required this.completionTitle,
    required this.completionMessage,
    required this.wordLabel,
    this.completionExtraStats,
  });
}

class StudyPage extends StatelessWidget {
  final dynamic controller; // LearnController 或 ReviewController
  final StudyPageConfig config;

  const StudyPage({
    super.key,
    required this.controller,
    required this.config,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) controller.goBack();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new),
            onPressed: controller.goBack,
          ),
          title: Obx(() => Text(
                config.titlePrefix == '复习'
                    ? '复习 ${controller.progressText}'
                    : controller.progressText,
              )),
          actions: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Obx(() => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.timer_outlined,
                          size: 16, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Text(
                        controller.timerText,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )),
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

          if (controller.isFlashcardMode) {
            return _buildFlashcardView();
          } else {
            return _buildQuizView();
          }
        }),
      ),
    );
  }

  Widget _buildFlashcardView() {
    return Column(
      children: [
        Expanded(
          child: FlashcardWidget(
            word: controller.currentWord!,
            onSpeakUs: controller.onSpeakUs,
            onSpeakUk: controller.onSpeakUk,
            onFavorite: controller.onFavorite,
            isFavorite: controller.favoriteWords
                .contains(controller.currentWord!.wordId),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Expanded(
                  child: _buildResponseButton(
                      '不认识',
                      AppColors.error,
                      () => controller
                          .onFlashcardResponse(FamiliarityLevel.unknown))),
              const SizedBox(width: 10),
              Expanded(
                  child: _buildResponseButton(
                      '模糊',
                      AppColors.warning,
                      () => controller
                          .onFlashcardResponse(FamiliarityLevel.fuzzy))),
              const SizedBox(width: 10),
              Expanded(
                  child: _buildResponseButton(
                      '认识',
                      AppColors.success,
                      () => controller
                          .onFlashcardResponse(FamiliarityLevel.known))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResponseButton(
      String text, Color color, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withOpacity(0.1),
        foregroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(text,
          style:
              const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildQuizView() {
    return QuizWidget(
      word: controller.currentWord!,
      allWords: controller.words,
      onAnswer: controller.onQuizAnswer,
      onViewDetail: controller.viewWordDetail,
      onNext: controller.moveToNextQuizWord,
      onSpeak: controller.onSpeakUs,
    );
  }

  Widget _buildCompletionView() {
    final accuracy = controller.sessionWordCount.value > 0
        ? (controller.correctCount.value /
                controller.sessionWordCount.value *
                100)
            .toInt()
        : 0;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_rounded,
                size: 80, color: AppColors.success),
            const SizedBox(height: 24),
            Text(config.completionTitle,
                style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(config.completionMessage,
                style:
                    const TextStyle(fontSize: 14, color: AppColors.textHint)),
            const SizedBox(height: 32),
            _buildStatRow(config.wordLabel,
                '${controller.sessionWordCount.value} 个'),
            if (config.completionExtraStats != null)
              ...config.completionExtraStats!(),
            _buildStatRow(
                '正确率',
                '${controller.totalCount.value > 0 ? (controller.correctCount.value / controller.totalCount.value * 100).toInt() : 0}%'),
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
          Text(label,
              style: const TextStyle(
                  fontSize: 14, color: AppColors.textSecondary)),
          Text(value,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Controller 添加 isFlashcardMode getter**

在 `learn_controller.dart` 添加：
```dart
bool get isFlashcardMode => mode.value == LearnMode.flashcard;
```

在 `review_controller.dart` 添加：
```dart
bool get isFlashcardMode => mode.value == ReviewMode.flashcard;
```

同时将 `newWordsCount` 重命名为 `sessionWordCount`：

在 `learn_controller.dart` 第30行，将 `final newWordsCount = 0.obs;` 改为 `final sessionWordCount = 0.obs;`

在 `review_controller.dart` 第26行，将 `final newWordsCount = 0.obs;` 改为 `final sessionWordCount = 0.obs;`

在 `learn_controller.dart` 第82行，将 `newWordsCount.value = words.length;` 改为 `sessionWordCount.value = words.length;`

在 `review_controller.dart` 第59行，将 `newWordsCount.value = words.length;` 改为 `sessionWordCount.value = words.length;`

- [ ] **Step 3: learn_page.dart 简化为调用 StudyPage**

将 `learn_page.dart` 替换为：

```dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'learn_controller.dart';
import '../study/study_page.dart';

class LearnPage extends GetView<LearnController> {
  const LearnPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StudyPage(
      controller: controller,
      config: const StudyPageConfig(
        titlePrefix: '学习',
        completionTitle: '学习完成！',
        completionMessage: '恭喜你完成了今天的新词学习',
        wordLabel: '新学单词',
      ),
    );
  }
}
```

- [ ] **Step 4: review_page.dart 简化为调用 StudyPage**

将 `review_page.dart` 替换为：

```dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import 'review_controller.dart';
import '../study/study_page.dart';

class ReviewPage extends GetView<ReviewController> {
  const ReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StudyPage(
      controller: controller,
      config: StudyPageConfig(
        titlePrefix: '复习',
        completionTitle: '复习完成！',
        completionMessage: '今天的复习任务已完成',
        wordLabel: '复习单词',
        completionExtraStats: () => [
          _buildStatRow('掌握', '${controller.correctCount.value} 个'),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 14, color: AppColors.textSecondary)),
          Text(value,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
```

- [ ] **Step 5: 验证**

```bash
flutter analyze lib/presentation/pages/study/ lib/presentation/pages/learn/ lib/presentation/pages/review/
```
预期：无错误

- [ ] **Step 6: Commit**

```bash
git add lib/presentation/pages/study/study_page.dart lib/presentation/pages/learn/learn_page.dart lib/presentation/pages/learn/learn_controller.dart lib/presentation/pages/review/review_page.dart lib/presentation/pages/review/review_controller.dart
git commit -m "refactor: extract shared StudyPage component for Learn and Review"
```

---

### Task 5: TimerService 整合

**Files:**
- Modify: `lib/data/services/timer_service.dart`

- [ ] **Step 1: 修改 TimerService._saveToDatabase() 使用 saveToBoth()**

将 `_saveToDatabase()` 从：
```dart
Future<void> _saveToDatabase() async {
  final recordRepo = Get.find<RecordRepository>();
  final todayRecord = await recordRepo.getToday();
  final newSeconds = elapsedSeconds.value - _lastSavedSeconds;
  if (newSeconds > 0) {
    todayRecord.studySeconds += newSeconds;
    await recordRepo.save(todayRecord);
    _lastSavedSeconds = elapsedSeconds.value;
  }
}
```

改为：
```dart
Future<void> _saveToDatabase() async {
  final recordRepo = Get.find<RecordRepository>();
  final newSeconds = elapsedSeconds.value - _lastSavedSeconds;
  if (newSeconds > 0) {
    await recordRepo.saveToBoth('', studySeconds: newSeconds);
    _lastSavedSeconds = elapsedSeconds.value;
  }
}
```

注意：TimerService 保存的是全局学习时长，所以 `bookId` 传空字符串 `''`。但由于 `saveToBoth()` 会同时写 book record 和 global record，当 `bookId = ''` 时 book record 和 global record 是同一条记录，会导致时长被加两次。

**解决方案**: 在 `saveToBoth()` 中添加判断，当 `bookId == ''` 时只写 global record：

```dart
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
```

这个修改需要回到 Task 3 的 `record_repository.dart` 中更新 `saveToBoth()` 实现。

- [ ] **Step 2: 验证**

```bash
flutter analyze lib/data/services/timer_service.dart lib/data/repositories/record_repository.dart
```
预期：无错误

- [ ] **Step 3: Commit**

```bash
git add lib/data/services/timer_service.dart lib/data/repositories/record_repository.dart
git commit -m "perf: integrate TimerService into saveToBoth transaction"
```

---

## 最终验证

- [ ] **Step 1: 全量分析**

```bash
flutter analyze
```
预期：无错误

- [ ] **Step 2: 功能测试清单**

1. 学习新词 → 中途退出 → 重新进入 → 数据正确
2. 学习新词 → 完成 → 统计页面数据一致
3. 复习单词 → 中途退出 → 重新进入 → 数据正确
4. 复习单词 → 完成 → 统计页面数据一致
5. 备份数据 → 恢复数据 → 数据完整
6. 个人页面 → 学习概览数据正确
7. 统计页面 → 连续天数和最大连续天数正确

- [ ] **Step 3: 最终 Commit（如需修复）**

```bash
git add -A
git commit -m "fix: resolve issues found during testing"
```
