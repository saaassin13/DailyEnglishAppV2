# 代码优化设计

## 目标
消除重复代码、优化数据库事务、保持现有功能不变

## 原则
- 不影响现有功能
- 保持中途退出时数据不丢失
- Learn/Review Controller 保持独立，只提取 UI 层共享组件
- 从低风险改动开始

---

## 优化项

### 1. 清理无用代码

**1.1 移除无用 import**
- 文件: `lib/presentation/pages/learn/learn_page.dart:3`
- 删除: `import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';`
- 原因: `Obx` 已通过 `get.dart` 导入

**1.2 移除无用变量**
- 文件: `lib/presentation/pages/learn/learn_controller.dart:50-55`
- `_loadSettings()` 中 `orderIndex` 读取后未使用
- 简化方法，只保留 `dailyWordsCount` 读取

---

### 2. 统一连续天数计算

**问题**: 相同的 streak 计算逻辑在3个地方重复

**方案**: 在 `lib/core/utils/date_helper.dart` 添加 `calculateMaxStreak()` 方法

**修改文件**:
- `lib/core/utils/date_helper.dart` — 添加方法
- `lib/presentation/pages/profile/profile_page.dart:78-89` — 改用 `DateHelper.calculateMaxStreak()`
- `lib/presentation/pages/statistics/statistics_controller.dart:117-133` — 改用 `DateHelper.calculateMaxStreak()`

---

### 3. 合并 dual-write 事务（含学习时长）

**问题**: 每次单词操作开2个独立事务，TimerService 又开第3个事务

**方案**: `RecordRepository` 添加 `saveToBoth()` 方法，合并为单次事务

```dart
Future<void> saveToBoth(String bookId, {
  int newWordsLearned = 0,
  int correctCount = 0,
  int totalCount = 0,
  int wordsReviewed = 0,
  int studySeconds = 0,
}) async {
  await isar.writeTxn(() async {
    final bookRecord = await getTodayForBook(bookId);
    bookRecord.newWordsLearned += newWordsLearned;
    bookRecord.correctCount += correctCount;
    bookRecord.totalCount += totalCount;
    bookRecord.wordsReviewed += wordsReviewed;
    bookRecord.studySeconds += studySeconds;
    await isar.studyRecords.put(bookRecord);

    final globalRecord = await getToday();
    globalRecord.newWordsLearned += newWordsLearned;
    globalRecord.correctCount += correctCount;
    globalRecord.totalCount += totalCount;
    globalRecord.wordsReviewed += wordsReviewed;
    globalRecord.studySeconds += studySeconds;
    await isar.studyRecords.put(globalRecord);
  });
}
```

**修改文件**:
- `lib/data/repositories/record_repository.dart` — 添加 `saveToBoth()` 方法
- `lib/presentation/pages/learn/learn_controller.dart` — `_recordWordLearned()` 和 `_recordCorrect()` 改用 `saveToBoth()`
- `lib/presentation/pages/review/review_controller.dart` — 同上
- `lib/data/services/timer_service.dart` — `stop()` 改用 `saveToBoth()` 保存学习时长

---

### 4. 提取共享页面组件（组合式）

**问题**: `LearnPage` 和 `ReviewPage` UI 代码 ~90% 重复

**方案**: 创建 `lib/presentation/pages/study/study_page.dart`，提取共享 UI 组件

```dart
class StudyPage extends StatelessWidget {
  final dynamic controller;  // LearnController 或 ReviewController（接口一致）
  final String titlePrefix;  // "学习" 或 "复习"
  final String completionTitle;  // "学习完成！" 或 "复习完成！"
  final String completionMessage;  // "恭喜你完成了今天的新词学习" 或 "今天的复习任务已完成"
  final String wordLabel;  // "新学单词" 或 "复习单词"
  final List<Widget> completionExtraStats;  // 复习页额外显示"掌握"数量
  final String backButtonText;  // "返回首页"

  // 包含: _buildFlashcardView, _buildQuizView, _buildCompletionView, _buildStatRow, _buildResponseButton
}
```

**修改文件**:
- 创建: `lib/presentation/pages/study/study_page.dart`
- 修改: `lib/presentation/pages/learn/learn_page.dart` — 简化为调用 `StudyPage`
- 修改: `lib/presentation/pages/review/review_page.dart` — 简化为调用 `StudyPage`

---

### 5. TimerService 整合

**问题**: TimerService 独立保存学习时长，与单词统计不在同一事务

**方案**: TimerService 停止时调用 `saveToBoth()` 保存学习时长

**修改文件**:
- `lib/data/services/timer_service.dart` — `stop()` 方法改用 `RecordRepository.saveToBoth()`
- 需要传入 `bookId` 参数

---

### 6. ProfilePage 重构（本次不做）

**说明**: 纯架构优化，不影响功能，优先级最低，后续再处理

---

## 执行顺序

1. 清理无用代码（风险: 低）
2. 统一 streak 计算（风险: 低）
3. 合并 dual-write 事务（风险: 中）
4. 提取共享页面组件（风险: 中）
5. TimerService 整合（风险: 中，依赖第3步）

## 验证方式

每步完成后:
1. `flutter analyze` — 无错误
2. `flutter run` — 功能正常
3. 测试学习流程: 学习新词 → 退出 → 重新进入 → 数据正确
4. 测试复习流程: 复习 → 退出 → 重新进入 → 数据正确
5. 测试统计数据: 学习后查看统计页面 → 数据一致
6. 测试备份恢复: 备份 → 恢复 → 数据完整
