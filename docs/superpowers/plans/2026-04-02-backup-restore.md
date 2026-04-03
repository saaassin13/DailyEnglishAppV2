# Data Backup & Restore Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add JSON-based backup and restore for all user data (Isar DB + SharedPreferences) with directory/file picker UI in the Profile page.

**Architecture:** A `BackupService` handles serialization/deserialization of all 4 Isar collections + 3 SharedPreferences keys into a single JSON file. ProfilePage gets two new buttons that orchestrate file I/O via `file_picker`.

**Tech Stack:** Flutter, Isar, SharedPreferences, file_picker, dart:io, path_provider

---

## File Structure

| File | Action | Responsibility |
|------|--------|----------------|
| `lib/data/services/backup_service.dart` | Create | Export/import all data as JSON, parse summary |
| `lib/presentation/pages/profile/profile_page.dart` | Modify | Add "数据管理" section with backup/restore buttons |
| `lib/main.dart` | Modify | Register BackupService in GetX DI |
| `pubspec.yaml` | Modify | Add `file_picker` dependency |

---

### Task 1: Add file_picker dependency

**Files:**
- Modify: `pubspec.yaml`

- [ ] **Step 1: Add file_picker to pubspec.yaml**

Add `file_picker: ^8.0.0` to the `dependencies` section:

```yaml
dependencies:
  flutter:
    sdk: flutter
  isar: ^3.1.0
  isar_flutter_libs: ^3.1.0
  get: ^4.6.6
  path_provider: ^2.1.0
  shared_preferences: ^2.2.0
  file_picker: ^8.0.0
```

- [ ] **Step 2: Install the dependency**

Run: `flutter pub get`
Expected: Resolves file_picker and its transitive dependencies

- [ ] **Step 3: Commit**

```bash
git add pubspec.yaml pubspec.lock
git commit -m "deps: add file_picker for backup/restore file selection"
```

---

### Task 2: Create BackupService

**Files:**
- Create: `lib/data/services/backup_service.dart`

- [ ] **Step 1: Create the BackupService class**

```dart
import 'dart:convert';
import 'dart:io';
import 'package:isar/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/word.dart';
import '../models/word_progress.dart';
import '../models/book.dart';
import '../models/study_record.dart';

class BackupService {
  static const _settingsKeys = [
    'current_book_id',
    'daily_words_count',
    'learn_order',
  ];

  Future<String> exportBackup(Isar isar) async {
    final words = await isar.words.where().findAll();
    final progress = await isar.wordProgress.where().findAll();
    final books = await isar.books.where().findAll();
    final records = await isar.studyRecords.where().findAll();

    final prefs = await SharedPreferences.getInstance();
    final settings = <String, dynamic>{};
    for (final key in _settingsKeys) {
      final value = prefs.get(key);
      if (value != null) settings[key] = value;
    }

    final backup = {
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'settings': settings,
      'data': {
        'words': words.map(_wordToJson).toList(),
        'wordProgress': progress.map(_progressToJson).toList(),
        'books': books.map(_bookToJson).toList(),
        'studyRecords': records.map(_recordToJson).toList(),
      },
    };

    return const JsonEncoder.withIndent('  ').convert(backup);
  }

  Future<String> saveBackupToFile(String jsonString, String directory) async {
    final now = DateTime.now();
    final dateStr =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    final filePath = '$directory/english_backup_$dateStr.json';
    final file = File(filePath);
    await file.writeAsString(jsonString);
    return filePath;
  }

  BackupSummary parseSummary(String jsonString) {
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    _validateBackup(json);

    final data = json['data'] as Map<String, dynamic>;
    final settings = json['settings'] as Map<String, dynamic>? ?? {};
    final records = data['studyRecords'] as List<dynamic>? ?? [];

    final dates = <String>{};
    for (final r in records) {
      final date = (r as Map<String, dynamic>)['date'];
      if (date != null) {
        dates.add(date.toString().substring(0, 10));
      }
    }

    return BackupSummary(
      exportedAt: json['exportedAt'] as String? ?? '',
      booksCount: (data['books'] as List?)?.length ?? 0,
      wordsCount: (data['words'] as List?)?.length ?? 0,
      studyDaysCount: dates.length,
      currentBookId: settings['current_book_id'] as String? ?? '',
    );
  }

  Future<void> importBackup(Isar isar, String jsonString) async {
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    _validateBackup(json);

    final data = json['data'] as Map<String, dynamic>;
    final settings = json['settings'] as Map<String, dynamic>? ?? {};

    // Parse all data first (before clearing anything)
    final words = (data['words'] as List? ?? [])
        .map((w) => _wordFromJson(w as Map<String, dynamic>))
        .toList();
    final progress = (data['wordProgress'] as List? ?? [])
        .map((p) => _progressFromJson(p as Map<String, dynamic>))
        .toList();
    final books = (data['books'] as List? ?? [])
        .map((b) => _bookFromJson(b as Map<String, dynamic>))
        .toList();
    final records = (data['studyRecords'] as List? ?? [])
        .map((r) => _recordFromJson(r as Map<String, dynamic>))
        .toList();

    // Clear and write in a single transaction
    await isar.writeTxn(() async {
      await isar.words.clear();
      await isar.wordProgress.clear();
      await isar.books.clear();
      await isar.studyRecords.clear();

      if (words.isNotEmpty) await isar.words.putAll(words);
      if (progress.isNotEmpty) await isar.wordProgress.putAll(progress);
      if (books.isNotEmpty) await isar.books.putAll(books);
      if (records.isNotEmpty) await isar.studyRecords.putAll(records);
    });

    // Restore SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    for (final entry in settings.entries) {
      if (entry.value is String) {
        await prefs.setString(entry.key, entry.value);
      } else if (entry.value is int) {
        await prefs.setInt(entry.key, entry.value);
      } else if (entry.value is bool) {
        await prefs.setBool(entry.key, entry.value);
      }
    }
  }

  void _validateBackup(Map<String, dynamic> json) {
    if (!json.containsKey('version') || !json.containsKey('data')) {
      throw Exception('备份文件格式无效');
    }
    if (json['version'] != 1) {
      throw Exception('备份文件版本不兼容');
    }
  }

  Map<String, dynamic> _wordToJson(Word w) => {
        'wordId': w.wordId,
        'headWord': w.headWord,
        'wordRank': w.wordRank,
        'bookId': w.bookId,
        'ukphone': w.ukphone,
        'usphone': w.usphone,
        'transJson': w.transJson,
        'sentencesJson': w.sentencesJson,
        'synoJson': w.synoJson,
        'phraseJson': w.phraseJson,
        'relWordJson': w.relWordJson,
      };

  Word _wordFromJson(Map<String, dynamic> j) => Word()
    ..wordId = j['wordId']
    ..headWord = j['headWord']
    ..wordRank = j['wordRank']
    ..bookId = j['bookId']
    ..ukphone = j['ukphone']
    ..usphone = j['usphone']
    ..transJson = j['transJson']
    ..sentencesJson = j['sentencesJson']
    ..synoJson = j['synoJson']
    ..phraseJson = j['phraseJson']
    ..relWordJson = j['relWordJson'];

  Map<String, dynamic> _progressToJson(WordProgress p) => {
        'wordId': p.wordId,
        'bookId': p.bookId,
        'familiarity': p.familiarity,
        'reviewCount': p.reviewCount,
        'correctCount': p.correctCount,
        'lastReviewAt': p.lastReviewAt?.toIso8601String(),
        'nextReviewAt': p.nextReviewAt?.toIso8601String(),
        'isNew': p.isNew,
        'isMastered': p.isMastered,
      };

  WordProgress _progressFromJson(Map<String, dynamic> j) => WordProgress()
    ..wordId = j['wordId']
    ..bookId = j['bookId']
    ..familiarity = j['familiarity'] ?? 0
    ..reviewCount = j['reviewCount'] ?? 0
    ..correctCount = j['correctCount'] ?? 0
    ..lastReviewAt = j['lastReviewAt'] != null ? DateTime.parse(j['lastReviewAt']) : null
    ..nextReviewAt = j['nextReviewAt'] != null ? DateTime.parse(j['nextReviewAt']) : null
    ..isNew = j['isNew'] ?? true
    ..isMastered = j['isMastered'] ?? false;

  Map<String, dynamic> _bookToJson(Book b) => {
        'bookId': b.bookId,
        'name': b.name,
        'category': b.category,
        'totalWords': b.totalWords,
        'description': b.description,
        'sortOrder': b.sortOrder,
      };

  Book _bookFromJson(Map<String, dynamic> j) => Book()
    ..bookId = j['bookId']
    ..name = j['name']
    ..category = j['category']
    ..totalWords = j['totalWords']
    ..description = j['description']
    ..sortOrder = j['sortOrder'] ?? 0;

  Map<String, dynamic> _recordToJson(StudyRecord r) => {
        'date': r.date.toIso8601String(),
        'bookId': r.bookId,
        'newWordsLearned': r.newWordsLearned,
        'wordsReviewed': r.wordsReviewed,
        'correctCount': r.correctCount,
        'totalCount': r.totalCount,
        'studySeconds': r.studySeconds,
      };

  StudyRecord _recordFromJson(Map<String, dynamic> j) => StudyRecord()
    ..date = DateTime.parse(j['date'])
    ..bookId = j['bookId'] ?? ''
    ..newWordsLearned = j['newWordsLearned'] ?? 0
    ..wordsReviewed = j['wordsReviewed'] ?? 0
    ..correctCount = j['correctCount'] ?? 0
    ..totalCount = j['totalCount'] ?? 0
    ..studySeconds = j['studySeconds'] ?? 0;
}

class BackupSummary {
  final String exportedAt;
  final int booksCount;
  final int wordsCount;
  final int studyDaysCount;
  final String currentBookId;

  BackupSummary({
    required this.exportedAt,
    required this.booksCount,
    required this.wordsCount,
    required this.studyDaysCount,
    required this.currentBookId,
  });
}
```

- [ ] **Step 2: Verify no compilation errors**

Run: `flutter analyze lib/data/services/backup_service.dart`
Expected: No errors

- [ ] **Step 3: Commit**

```bash
git add lib/data/services/backup_service.dart
git commit -m "feat: add BackupService for JSON export/import of all app data"
```

---

### Task 3: Register BackupService in DI

**Files:**
- Modify: `lib/main.dart`

- [ ] **Step 1: Add BackupService import and registration**

Add import after existing service imports:

```dart
import 'data/services/backup_service.dart';
```

Add registration after `TimerService` init (line 37):

```dart
  Get.put(BackupService());
```

Full main() after changes:

```dart
  // Initialize timer service
  await Get.putAsync(() => TimerService().init());

  Get.put(BackupService());

  await VocabLoader().loadIfEmpty(isar);
```

- [ ] **Step 2: Commit**

```bash
git add lib/main.dart
git commit -m "feat: register BackupService in GetX DI"
```

---

### Task 4: Add backup/restore UI to ProfilePage

**Files:**
- Modify: `lib/presentation/pages/profile/profile_page.dart`

- [ ] **Step 1: Add imports**

Add these imports at the top of the file:

```dart
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:isar/isar.dart';
import '../../../data/services/backup_service.dart';
```

- [ ] **Step 2: Add "数据管理" section to build method**

Insert a new `_buildSection` between "学习设置" and "关于" sections. In the `build` method, find the "关于" section:

```dart
          const SizedBox(height: 16),

          _buildSection(
            '关于',
```

Insert before it:

```dart
          const SizedBox(height: 16),

          _buildSection(
            '数据管理',
            [
              _buildSettingTile(
                Icons.upload_rounded,
                '备份数据',
                '导出所有学习数据和设置',
                onTap: () => _exportBackup(),
              ),
              _buildSettingTile(
                Icons.download_rounded,
                '恢复数据',
                '从备份文件恢复数据',
                onTap: () => _importBackup(),
              ),
            ],
          ),

          const SizedBox(height: 16),
```

- [ ] **Step 3: Add export backup method**

Add the `_exportBackup` method to `_ProfilePageState`:

```dart
  Future<void> _exportBackup() async {
    try {
      final dir = await FilePicker.platform.getDirectoryPath();
      if (dir == null) return;

      final backupService = Get.find<BackupService>();
      final isar = Get.find<Isar>();
      final jsonString = await backupService.exportBackup(isar);
      final filePath = await backupService.saveBackupToFile(jsonString, dir);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('备份已保存: ${filePath.split('/').last}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('备份失败: $e')),
        );
      }
    }
  }
```

- [ ] **Step 4: Add import backup method**

Add the `_importBackup` method to `_ProfilePageState`:

```dart
  Future<void> _importBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result == null || result.files.single.path == null) return;

      final file = File(result.files.single.path!);
      final jsonString = await file.readAsString();

      final backupService = Get.find<BackupService>();
      final summary = backupService.parseSummary(jsonString);

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('恢复数据'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('备份日期: ${_formatBackupDate(summary.exportedAt)}'),
              Text('词库数量: ${summary.booksCount} 个'),
              Text('单词总量: ${summary.wordsCount} 个'),
              Text('学习天数: ${summary.studyDaysCount} 天'),
              const SizedBox(height: 12),
              const Text(
                '恢复将覆盖当前所有数据，确定继续吗？',
                style: TextStyle(color: Colors.red),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('确认恢复'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      final isar = Get.find<Isar>();
      await backupService.importBackup(isar, jsonString);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('数据恢复成功')),
        );
        refreshData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('恢复失败: $e')),
        );
      }
    }
  }

  String _formatBackupDate(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate);
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoDate;
    }
  }
```

- [ ] **Step 5: Verify compilation**

Run: `flutter analyze`
Expected: No errors

- [ ] **Step 6: Commit**

```bash
git add lib/presentation/pages/profile/profile_page.dart
git commit -m "feat: add backup/restore UI to profile page"
```

---

### Task 5: Test on device

- [ ] **Step 1: Run the app**

Run: `flutter run`
Expected: App starts, Profile page shows "数据管理" section

- [ ] **Step 2: Test backup flow**

1. Navigate to Profile page
2. Tap "备份数据"
3. Select a directory
4. Verify JSON file is created with correct name format
5. Verify snackbar shows success message

- [ ] **Step 3: Test restore flow**

1. Tap "恢复数据"
2. Select the previously created backup file
3. Verify overview dialog shows correct data (books count, words count, study days)
4. Tap "确认恢复"
5. Verify snackbar shows "数据恢复成功"
6. Verify app data is intact after restore

- [ ] **Step 4: Final commit**

```bash
git add -A
git commit -m "feat: complete backup and restore feature"
```

---

## Self-Review Checklist

1. **Spec coverage:**
   - JSON backup format with version, settings, data — Task 2
   - Directory picker for export — Task 4
   - File picker for import — Task 4
   - Overview dialog before restore — Task 4
   - Full overwrite strategy — Task 2 (clear + putAll)
   - Error handling for invalid JSON/version — Task 2

2. **No placeholders:** All code is complete, no TBD/TODO

3. **Type consistency:** BackupService methods use exact Isar model types, JSON keys match between export and import
