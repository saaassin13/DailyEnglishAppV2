# Data Backup & Restore Feature Design

## Overview

Add data backup and restore functionality to the daily-english-app-v2 Flutter app. Since the app runs locally with all data stored in Isar database and SharedPreferences, users need a way to export/import their learning progress and settings.

## Data Scope

### Isar Database (4 Collections)
- `Word` — vocabulary data (seed data, but included for completeness)
- `WordProgress` — learning progress, SRS state, review history
- `Book` — book metadata
- `StudyRecord` — daily study records (per-book and global)

### SharedPreferences (3 keys)
- `current_book_id` — currently selected book
- `daily_words_count` — daily new words target
- `learn_order` — learning order mode (0=sequential, 1=random)

## Backup File Format

Single JSON file named `english_backup_YYYYMMDD_HHmmss.json`:

```json
{
  "version": 1,
  "exportedAt": "2026-04-02T12:00:00.000Z",
  "settings": {
    "current_book_id": "CET4",
    "daily_words_count": 20,
    "learn_order": 1
  },
  "data": {
    "words": [ { /* Word fields */ } ],
    "wordProgress": [ { /* WordProgress fields */ } ],
    "books": [ { /* Book fields */ } ],
    "studyRecords": [ { /* StudyRecord fields */ } ]
  }
}
```

- Words and Books are included for portability (so the backup works even if assets change)
- WordProgress and StudyRecords are the critical user data

## UI Placement

In ProfilePage (`lib/presentation/pages/profile/profile_page.dart`), add a new "数据管理" section between "学习设置" and "关于":

- **备份数据** — tap → pick directory via file_picker → save JSON file → show success snackbar
- **恢复数据** — tap → pick JSON file via file_picker → parse and show overview → confirm dialog → restore → show success snackbar

## Backup Flow

1. User taps "备份数据"
2. `file_picker.getDirectoryPath()` opens directory picker
3. `BackupService.exportBackup()` reads all Isar data + SharedPreferences
4. Serializes to JSON string
5. Writes file to selected directory
6. Shows success snackbar with file path

## Restore Flow

1. User taps "恢复数据"
2. `file_picker.pickFiles(type: FileType.custom, allowedExtensions: ['json'])` opens file picker
3. Read file content, parse JSON
4. Validate structure (`version`, `data` keys present)
5. Show overview dialog:
   - 备份日期: `exportedAt`
   - 词库数量: `data.books.length`
   - 单词总量: `data.words.length`
   - 学习记录天数: count unique dates in `studyRecords`
   - 当前词库: `settings.current_book_id`
6. User confirms → clear all Isar collections → write backup data → restore SharedPreferences
7. Show success snackbar

## Implementation Plan

### New File: `lib/data/services/backup_service.dart`

```dart
class BackupService {
  // Export all data to JSON string
  Future<String> exportBackup(Isar isar) async { ... }

  // Import data from JSON string, returns summary
  Future<BackupSummary> importBackup(Isar isar, String jsonString) async { ... }

  // Parse summary without importing
  BackupSummary parseSummary(String jsonString) { ... }
}
```

### Modified Files

- `lib/presentation/pages/profile/profile_page.dart` — add "数据管理" section with two buttons
- `lib/main.dart` — register BackupService in GetX DI

### Dependencies

- `file_picker: ^8.x` — for directory/file selection

### Error Handling

- Invalid JSON → show error dialog "备份文件格式无效"
- Version mismatch → show error dialog "备份文件版本不兼容"
- File write failure → show error snackbar with error message
- Restore failure → show error dialog, do NOT corrupt existing data

## Edge Cases

- Restore while learning is in progress: TimerService will be stopped, then app state refreshes
- Restore with different vocabulary data: Word collection is fully replaced, so it works
- Empty backup (no data): still valid, just clears everything and re-imports on next launch
