# 代码优化方案

## 优化原则
- 不影响现有功能
- 保持中途退出时数据不丢失
- 从低风险改动开始，逐步进行

---

## 1. 清理无用代码（低风险）

### 1.1 移除无用 import
**文件**: `lib/presentation/pages/learn/learn_page.dart:3`
```dart
// 删除这行，Obx 已通过 get.dart 导入
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
```

### 1.2 移除无用变量
**文件**: `lib/presentation/pages/learn/learn_controller.dart:50-55`
```dart
// _loadSettings() 中 orderIndex 读取后未使用，可删除整个方法或简化
Future<void> _loadSettings() async {
  final prefs = await SharedPreferences.getInstance();
  dailyWordsCount.value = prefs.getInt('daily_words_count') ?? 20;
  // 删除未使用的 orderIndex
}
```

---

## 2. 统一连续天数计算（低风险）

### 问题
相同的 streak 计算逻辑在3个地方重复：
- `profile_page.dart:78-89`
- `statistics_controller.dart:117-133`
- `date_helper.dart` 已有 `calculateStreak()` 但未被使用

### 方案
在 `lib/core/utils/date_helper.dart` 添加 `calculateMaxStreak()` 方法，统一调用：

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

**修改文件**:
- `lib/presentation/pages/profile/profile_page.dart:78-89` → 调用 `DateHelper.calculateMaxStreak()`
- `lib/presentation/pages/statistics/statistics_controller.dart:117-133` → 调用 `DateHelper.calculateMaxStreak()`

---

## 3. 合并 dual-write 事务（中风险）

### 问题
每次单词操作开2个独立事务（book record + global record），事务数翻倍

### 方案
在 `RecordRepository` 添加 `saveToBoth()` 方法，合并为单次事务：

```dart
// lib/data/repositories/record_repository.dart
Future<void> saveToBoth(String bookId, {
  int newWordsLearned = 0,
  int correctCount = 0,
  int totalCount = 0,
  int wordsReviewed = 0,
}) async {
  await isar.writeTxn(() async {
    // Book record
    final bookRecord = await getTodayForBook(bookId);
    bookRecord.newWordsLearned += newWordsLearned;
    bookRecord.correctCount += correctCount;
    bookRecord.totalCount += totalCount;
    bookRecord.wordsReviewed += wordsReviewed;
    await isar.studyRecords.put(bookRecord);

    // Global record
    final globalRecord = await getToday();
    globalRecord.newWordsLearned += newWordsLearned;
    globalRecord.correctCount += correctCount;
    globalRecord.totalCount += totalCount;
    globalRecord.wordsReviewed += wordsReviewed;
    await isar.studyRecords.put(globalRecord);
  });
}
```

**修改文件**:
- `lib/data/repositories/record_repository.dart` — 添加方法
- `lib/presentation/pages/learn/learn_controller.dart:122-146` — 改用 `saveToBoth()`
- `lib/presentation/pages/review/review_controller.dart` — 同上

**效果**: 事务数减半，中途退出仍然安全

---

## 4. 提取 Learn/Review 共享基类（中风险）

### 问题
`LearnController` 和 `ReviewController` 有大量重复代码（~100行）

### 方案
创建 `lib/presentation/pages/study/study_session_controller.dart` 基类：

```dart
abstract class StudySessionController extends GetxController {
  final _wordRepo = Get.find<WordRepository>();
  final _progressRepo = Get.find<ProgressRepository>();
  final _recordRepo = Get.find<RecordRepository>();
  final _timer = Get.find<TimerService>();
  final _audio = Get.find<AudioService>();

  final words = <Word>[].obs;
  final currentIndex = 0.obs;
  final isCompleted = false.obs;
  final sessionWordCount = 0.obs;
  final correctCount = 0.obs;
  final totalCount = 0.obs;
  final quizWords = <Word>[].obs;
  final quizIndex = 0.obs;
  final favoriteWords = <String>{}.obs;

  String _bookId = '';

  // 共享的 getters
  Word? get currentWord { ... }
  int get progress { ... }
  String get progressText { ... }
  String get timerText => _timer.formattedTime;

  // 共享的方法
  void onSpeakUs() { ... }
  void onSpeakUk() { ... }
  Future<void> onFavorite() { ... }
  void viewWordDetail() { ... }
  void moveToNextQuizWord() { ... }
  Future<void> _loadFavorites() { ... }

  // 子类实现
  Future<void> loadWords();
  Future<void> onFlashcardResponse(FamiliarityLevel level);
  Future<void> onQuizAnswer(bool isCorrect);
}
```

**子类只需实现**:
- `LearnController` — `loadNewWords()`, `onFlashcardResponse()`, `onQuizAnswer()`
- `ReviewController` — `loadReviewWords()`, `onFlashcardResponse()`, `onQuizAnswer()`

---

## 5. 提取 Learn/Review 共享页面组件（中风险）

### 问题
`LearnPage` 和 `ReviewPage` UI 代码 ~90% 重复

### 方案
创建 `lib/presentation/pages/study/study_page.dart` 共享组件：

```dart
class StudyPage extends StatelessWidget {
  final StudySessionController controller;
  final String title;  // "学习" 或 "复习"
  final String completionMessage;
  final String newWordLabel;  // "新学单词" 或 "复习单词"
  final List<Widget> completionExtraStats;  // 复习页额外显示"掌握"数量

  // 共享的 build 方法
  // _buildFlashcardView, _buildQuizView, _buildCompletionView 等
}
```

**修改文件**:
- `lib/presentation/pages/learn/learn_page.dart` → 简化为调用 `StudyPage`
- `lib/presentation/pages/review/review_page.dart` → 简化为调用 `StudyPage`

---

## 6. ProfilePage 架构对齐（可选/低优先级）

### 问题
`ProfilePage` 是唯一使用 `StatefulWidget` 的页面，与项目 GetX 模式不一致

### 方案
提取 `ProfileController`，改用 `GetView<ProfileController>`

**注意**: 这是纯架构优化，不影响功能，优先级最低

---

## 执行顺序

1. ✅ 清理无用代码（1）
2. ✅ 统一 streak 计算（2）
3. ✅ 合并 dual-write 事务（3）
4. ✅ 提取共享基类（4）
5. ✅ 提取共享页面组件（5）
6. ⬜ ProfilePage 重构（6，可选）
