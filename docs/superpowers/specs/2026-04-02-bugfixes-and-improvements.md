# Bug Fixes & Improvements Design

## Overview

Fix 8 issues: pronunciation playback (with just_audio + 有道 API), favorites, performance, backup permissions.

## Issue Groups

- **Group A**: Pronunciation (issues 1-3, 8) — auto-play on reveal, phonetic button, phrase audio, no audio interruption
- **Group B**: Favorites (issue 4) — wire existing UI placeholder
- **Group C**: Performance (issues 5-6) — fix redundant loading, add dirty flags
- **Group D**: Backup permissions (issue 7) — request storage permission, use file_picker for directory selection

---

## Group A: Pronunciation Playback

### Audio Service

New file: `lib/data/services/audio_service.dart`

- Uses `just_audio` for playback
- Wraps `AudioPlayer` in a GetX service
- `playUrl(url)` method plays a URL
- `playWord(String word, {bool us = true})` constructs `https://dict.youdao.com/dictvoice?audio=$word&type=${us ? 2 : 1}`
- `playPhrase(String phrase)` constructs URL with type=2 (美式 by default)
- Configures audio session to NOT duck/interrupt other audio:
  ```dart
  final session = await AudioSession.instance;
  await session.configure(const AudioSessionConfiguration(
    avAudioSessionCategory: AVAudioSessionCategory.playback,
    avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.mixWithOthers,
  ));
  ```

### Wiring

- `FlashcardWidget`: `onSpeak` callback needs to accept a `bool isUs` parameter, or pass word + isUs. Currently it's `VoidCallback`. Change to `VoidCallback` that plays US pronunciation by default. Add separate UK button.
  - Actually, simpler approach: change `onSpeak` to `onSpeakUs` and `onSpeakUk` (two callbacks), or pass `onSpeak(bool isUs)`.
  - Decision: change `onSpeak` to `Function(bool isUs)` — US button calls `onSpeak(true)`, UK button calls `onSpeak(false)`.
- `WordDetailPage`: wire the two empty `onTap` handlers to `AudioService.playWord(word, us: true/false)`
- Flashcard front: when user taps card to flip → auto-play US pronunciation
- Flashcard back: phonetic volume icons wired to play US/UK
- Quiz widget: add volume icon next to ukphone, wired to play UK pronunciation
- Phrase: wrap phrase text in GestureDetector + add volume icon, both call `AudioService.playPhrase(phrase)`
- `WordListPage`: volume icon wired to play US pronunciation

### Dependencies

- `just_audio: ^0.9.46` in pubspec.yaml
- No `audio_session` package needed if just_audio's built-in session handling is sufficient with `mixWithOthers`

### DI Registration

- `Get.put(AudioService())` in `main.dart`

---

## Group B: Favorites

### Model Change

- `WordProgress`: add `bool isFavorite = false` field
- This requires `dart run build_runner build --delete-conflicting-outputs` to regenerate schema

### UI Wiring

- `FlashcardWidget` already has `onFavorite` callback and star icon in flipped view
- `LearnPage`/`ReviewPage`: pass `onFavorite` callback that toggles `WordProgress.isFavorite` and calls `_progressRepo.update()`
- Star icon: show filled star if `isFavorite`, outline if not
- `VocabularyController`: add "收藏" filter option to show only favorited words
- `VocabularyPage` filter chips: add "收藏" chip

### Data Flow

- In `LearnController`/`ReviewController`: when `onFavorite` is called, find the WordProgress by wordId, toggle `isFavorite`, save to DB
- Need to pre-fetch or lazy-load progress for each word to know favorite state

---

## Group C: Performance Fixes

### Remove Duplicate onReady Calls

- `HomeController`: remove `loadData()` from `onReady()`, keep only in `onInit()`
- `StatisticsController`: remove `loadStats()` from `onReady()`, keep only in `onInit()`

### Remove Duplicate Setting Load

- `HomeController.loadData()`: remove `_loadDailyWordsSetting()` call (already called in `_initData()`)

### Deduplicate DB Query in Statistics

- `StatisticsController.loadStats()`: fetch `getLastNDays(30)` once, pass result to both `_loadOverview` and `_loadTrend`

### Add Dirty Flags for Tab Switch

- `HomeController`: add `bool _needsRefresh = false` flag
- When learn/review returns: set flag + call loadData
- In `_onTabTapped`: only call loadData if `_needsRefresh` is true
- Same for `StatisticsController`

### Parallelize HomeController Queries

- Use `Future.wait()` for independent queries in `loadData()`

---

## Group D: Backup Permissions Fix

### Android Permissions

Add to `android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.MANAGE_EXTERNAL_STORAGE" />
```

### Runtime Permission Request

- Add `permission_handler: ^11.0.0` dependency
- Before `_exportBackup()`: request `Permission.storage` (and `Permission.manageExternalStorage` for Android 11+)
- If denied: show error message explaining why the permission is needed
- `file_picker` remains for both export (directory pick) and import (file pick)

### BackupService Fix

- `saveBackupToFile()`: on Android, use `file_picker` with `lockParentDirectory: false` or ensure the picked directory path is writable
- May need to use platform channel or SAF (Storage Access Framework) for reliable writes on Android 10+

### Dependencies

- Add `permission_handler: ^11.0.0`

---

## Implementation Order

1. Add `just_audio` + `permission_handler` dependencies
2. Create `AudioService` with 有道发音 URL + mixWithOthers 配置
3. Register in DI
4. Wire pronunciation in all UI locations (flashcard, quiz, word detail, word list)
5. Add `isFavorite` to WordProgress, regenerate schema
6. Wire favorites in learn/review/vocabulary
7. Fix performance issues (remove duplicates, add dirty flags, parallelize)
8. Fix backup permissions (add Android manifest permissions + runtime permission request)
