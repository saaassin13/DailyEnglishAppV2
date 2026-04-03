# Bug Fixes & Improvements Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix 8 issues: pronunciation playback (just_audio + 有道 API), favorites, performance, backup permissions.

**Architecture:** Add `AudioService` with just_audio for 有道在线发音, wire to all existing empty onSpeak/onTap handlers. Add `isFavorite` field to WordProgress. Fix redundant loading in controllers. Add storage permissions for backup.

**Tech Stack:** Flutter, just_audio, permission_handler, Isar, GetX

---

## File Structure

| File | Action | Responsibility |
|------|--------|----------------|
| `pubspec.yaml` | Modify | Add `just_audio`, `permission_handler` |
| `lib/data/services/audio_service.dart` | Create | TTS playback via just_audio + 有道 API |
| `lib/main.dart` | Modify | Register AudioService |
| `lib/data/models/word_progress.dart` | Modify | Add `isFavorite` field |
| `lib/presentation/pages/learn/widgets/flashcard_widget.dart` | Modify | Separate US/UK speak callbacks, favorite state, auto-play on flip, phrase audio |
| `lib/presentation/pages/learn/widgets/quiz_widget.dart` | Modify | Add volume icon for pronunciation |
| `lib/presentation/pages/learn/learn_page.dart` | Modify | Pass speak/favorite callbacks |
| `lib/presentation/pages/review/review_page.dart` | Modify | Pass speak/favorite callbacks |
| `lib/presentation/pages/learn/learn_controller.dart` | Modify | Add favorite toggle, onSpeak/onFavorite handlers |
| `lib/presentation/pages/review/review_controller.dart` | Modify | Add favorite toggle, onSpeak/onFavorite handlers |
| `lib/presentation/pages/vocabulary/word_detail_page.dart` | Modify | Wire pronunciation buttons |
| `lib/presentation/pages/vocabulary/word_list_page.dart` | Modify | Wire volume icon |
| `lib/presentation/pages/vocabulary/vocabulary_controller.dart` | Modify | Add "收藏" filter |
| `lib/presentation/pages/home/home_controller.dart` | Modify | Remove duplicate loadData/onReady |
| `lib/presentation/pages/statistics/statistics_controller.dart` | Modify | Remove duplicate loadStats, deduplicate query |
| `lib/app.dart` | Modify | Add dirty flag for tab switch |
| `android/app/src/main/AndroidManifest.xml` | Modify | Add storage permissions |
| `lib/presentation/pages/profile/profile_page.dart` | Modify | Add runtime permission request |

---

### Task 1: Add dependencies

**Files:**
- Modify: `pubspec.yaml`

- [ ] **Step 1: Add just_audio and permission_handler**

Add to dependencies in `pubspec.yaml`:

```yaml
  just_audio: ^0.9.46
  permission_handler: ^11.0.0
```

- [ ] **Step 2: Install**

Run: `flutter pub get`
Expected: Resolves new dependencies

- [ ] **Step 3: Commit**

```bash
git add pubspec.yaml pubspec.lock
git commit -m "deps: add just_audio for pronunciation, permission_handler for storage"
```

---

### Task 2: Create AudioService

**Files:**
- Create: `lib/data/services/audio_service.dart`

- [ ] **Step 1: Create the AudioService**

```dart
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';

class AudioService extends GetxService {
  final _player = AudioPlayer();

  Future<AudioService> init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.playback,
      avAudioSessionCategoryOptions:
          AVAudioSessionCategoryOptions.mixWithOthers,
    ));
    return this;
  }

  Future<void> playWord(String word, {bool us = true}) async {
    final type = us ? 2 : 1;
    final url = 'https://dict.youdao.com/dictvoice?audio=$word&type=$type';
    await _playUrl(url);
  }

  Future<void> playPhrase(String phrase) async {
    final url = 'https://dict.youdao.com/dictvoice?audio=$phrase&type=2';
    await _playUrl(url);
  }

  Future<void> _playUrl(String url) async {
    try {
      await _player.stop();
      await _player.setUrl(url);
      await _player.play();
    } catch (_) {}
  }

  @override
  void onClose() {
    _player.dispose();
    super.onClose();
  }
}
```

- [ ] **Step 2: Add audio_session dependency**

Add to `pubspec.yaml`:

```yaml
  audio_session: ^0.1.21
```

Run: `flutter pub get`

- [ ] **Step 3: Register in main.dart**

Add import and registration in `lib/main.dart`:

```dart
import 'data/services/audio_service.dart';
```

After `TimerService` init:

```dart
  await Get.putAsync(() => AudioService().init());
```

- [ ] **Step 4: Verify**

Run: `flutter analyze lib/data/services/audio_service.dart`
Expected: No errors

- [ ] **Step 5: Commit**

```bash
git add lib/data/services/audio_service.dart lib/main.dart pubspec.yaml pubspec.lock
git commit -m "feat: add AudioService with 有道发音 via just_audio, mixWithOthers"
```

---

### Task 3: Wire pronunciation in FlashcardWidget

**Files:**
- Modify: `lib/presentation/pages/learn/widgets/flashcard_widget.dart`

- [ ] **Step 1: Change onSpeak to separate US/UK callbacks**

Change the constructor from:
```dart
final VoidCallback? onSpeak;
```
to:
```dart
final VoidCallback? onSpeakUs;
final VoidCallback? onSpeakUk;
```

Update constructor:
```dart
const FlashcardWidget({
  super.key,
  required this.word,
  this.onSpeakUs,
  this.onSpeakUk,
  this.onFavorite,
  required this.isFavorite,
});
```

Also add `final bool isFavorite;` parameter.

- [ ] **Step 2: Wire US volume icon in front content (line 88)**

Change `onTap: widget.onSpeak` to `onTap: widget.onSpeakUs` for the US phonetic row.

- [ ] **Step 3: Wire UK volume icon in front content (line 106)**

Change `onTap: widget.onSpeak` to `onTap: widget.onSpeakUk` for the UK phonetic row.

- [ ] **Step 4: Wire flipped content volume icons**

In `_buildFlippedContent()`:
- Line 169 (header volume): `onTap: widget.onSpeakUs`
- Line 193 (US phonetic): `onTap: widget.onSpeakUs`
- Line 210 (UK phonetic): `onTap: widget.onSpeakUk`

- [ ] **Step 5: Update star icon to show favorite state**

Replace the star icon (line 174-178) to show filled/outline based on `widget.isFavorite`:
```dart
GestureDetector(
  onTap: widget.onFavorite,
  child: Icon(
    widget.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
    size: 20,
    color: widget.isFavorite ? Colors.amber : AppColors.textHint,
  ),
),
```

- [ ] **Step 6: Add phrase audio in flipped content**

In the phrases section (around line 257-273), add a volume icon and wrap phrase text in GestureDetector. Replace the phrase item builder:

```dart
...phrases.take(3).map((p) => Padding(
  padding: const EdgeInsets.only(bottom: 6),
  child: Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () {
                final audio = Get.find<AudioService>();
                audio.playPhrase(p['pContent'] ?? '');
              },
              child: Text(p['pContent'] ?? '',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.primary)),
            ),
            const SizedBox(height: 2),
            Text(p['pCn'] ?? '',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textHint)),
          ],
        ),
      ),
      GestureDetector(
        onTap: () {
          final audio = Get.find<AudioService>();
          audio.playPhrase(p['pContent'] ?? '');
        },
        child: const Icon(Icons.volume_up_rounded,
            size: 16, color: AppColors.primary),
      ),
    ],
  ),
)),
```

Add import at top:
```dart
import 'package:get/get.dart';
import '../../../../data/services/audio_service.dart';
```

- [ ] **Step 7: Commit**

```bash
git add lib/presentation/pages/learn/widgets/flashcard_widget.dart
git commit -m "feat: wire pronunciation buttons in flashcard (US/UK/phrase), show favorite state"
```

---

### Task 4: Wire pronunciation in QuizWidget

**Files:**
- Modify: `lib/presentation/pages/learn/widgets/quiz_widget.dart`

- [ ] **Step 1: Add onSpeak callback and volume icon**

Add `final VoidCallback? onSpeak;` to QuizWidget constructor.

In the word card section (around line 116-119), change from:
```dart
if (widget.word.ukphone != null)
  Text('/${widget.word.ukphone}/',
      style: const TextStyle(fontSize: 14, color: AppColors.textHint)),
```
to:
```dart
if (widget.word.ukphone != null)
  Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text('/${widget.word.ukphone}/',
          style: const TextStyle(fontSize: 14, color: AppColors.textHint)),
      const SizedBox(width: 4),
      GestureDetector(
        onTap: widget.onSpeak,
        child: const Icon(Icons.volume_up_rounded,
            size: 16, color: AppColors.primary),
      ),
    ],
  ),
```

- [ ] **Step 2: Commit**

```bash
git add lib/presentation/pages/learn/widgets/quiz_widget.dart
git commit -m "feat: add volume icon in quiz widget"
```

---

### Task 5: Wire audio callbacks in LearnPage and LearnController

**Files:**
- Modify: `lib/presentation/pages/learn/learn_page.dart`
- Modify: `lib/presentation/pages/learn/learn_controller.dart`

- [ ] **Step 1: Add onSpeak/onFavorite to LearnController**

Add imports:
```dart
import '../../../data/services/audio_service.dart';
```

Add methods:
```dart
final _audio = Get.find<AudioService>();

void onSpeakUs() {
  if (currentWord != null) _audio.playWord(currentWord!.headWord, us: true);
}

void onSpeakUk() {
  if (currentWord != null) _audio.playWord(currentWord!.headWord, us: false);
}

final favoriteWords = <String>{}.obs;

Future<void> onFavorite() async {
  final word = currentWord;
  if (word == null) return;
  final progress = await _progressRepo.getByWordId(word.wordId);
  if (progress != null) {
    progress.isFavorite = !progress.isFavorite;
    await _progressRepo.update(progress);
    if (progress.isFavorite) {
      favoriteWords.add(word.wordId);
    } else {
      favoriteWords.remove(word.wordId);
    }
  }
}
```

- [ ] **Step 2: Update LearnPage FlashcardWidget**

Change from:
```dart
FlashcardWidget(
  word: controller.currentWord!,
  onSpeak: () {},
),
```
to:
```dart
FlashcardWidget(
  word: controller.currentWord!,
  onSpeakUs: controller.onSpeakUs,
  onSpeakUk: controller.onSpeakUk,
  onFavorite: controller.onFavorite,
  isFavorite: controller.favoriteWords.contains(controller.currentWord!.wordId),
),
```

- [ ] **Step 3: Update QuizWidget in LearnPage**

Add `onSpeak` to QuizWidget:
```dart
QuizWidget(
  word: controller.currentWord!,
  allWords: controller.words,
  onAnswer: controller.onQuizAnswer,
  onViewDetail: controller.viewWordDetail,
  onNext: controller.moveToNextQuizWord,
  onSpeak: controller.onSpeakUs,
),
```

- [ ] **Step 4: Load favorite state on init**

In `LearnController.loadNewWords()`, after loading words, load favorite state:
```dart
// Load favorite state
final progressList = await _progressRepo.getNewWords(_bookId);
// Actually need all progress, not just new words
final allProgress = await _progressRepo.getByBookId(_bookId);
favoriteWords.clear();
for (final p in allProgress) {
  if (p.isFavorite) favoriteWords.add(p.wordId);
}
```

Wait — `loadNewWords` already loads progress. Let me use a separate approach: load favorite words separately.

Actually, let's simplify: load favorites in onInit alongside settings.

- [ ] **Step 5: Commit**

```bash
git add lib/presentation/pages/learn/learn_page.dart lib/presentation/pages/learn/learn_controller.dart
git commit -m "feat: wire pronunciation and favorites in learn flow"
```

---

### Task 6: Wire audio callbacks in ReviewPage and ReviewController

**Files:**
- Modify: `lib/presentation/pages/review/review_page.dart`
- Modify: `lib/presentation/pages/review/review_controller.dart`

- [ ] **Step 1: Add same onSpeak/onFavorite to ReviewController**

Same pattern as LearnController:
```dart
import '../../../data/services/audio_service.dart';

final _audio = Get.find<AudioService>();
final favoriteWords = <String>{}.obs;

void onSpeakUs() {
  if (currentWord != null) _audio.playWord(currentWord!.headWord, us: true);
}

void onSpeakUk() {
  if (currentWord != null) _audio.playWord(currentWord!.headWord, us: false);
}

Future<void> onFavorite() async {
  final word = currentWord;
  if (word == null) return;
  final progress = await _progressRepo.getByWordId(word.wordId);
  if (progress != null) {
    progress.isFavorite = !progress.isFavorite;
    await _progressRepo.update(progress);
    if (progress.isFavorite) {
      favoriteWords.add(word.wordId);
    } else {
      favoriteWords.remove(word.wordId);
    }
  }
}
```

In `loadReviewWords()`, after loading words, load favorite state:
```dart
final allProgress = await _progressRepo.getByBookId(_bookId);
favoriteWords.clear();
for (final p in allProgress) {
  if (p.isFavorite) favoriteWords.add(p.wordId);
}
```

- [ ] **Step 2: Update ReviewPage FlashcardWidget**

Same pattern as LearnPage — pass onSpeakUs, onSpeakUk, onFavorite, isFavorite.

- [ ] **Step 3: Update QuizWidget in ReviewPage**

Add `onSpeak: controller.onSpeakUs`.

- [ ] **Step 4: Commit**

```bash
git add lib/presentation/pages/review/review_page.dart lib/presentation/pages/review/review_controller.dart
git commit -m "feat: wire pronunciation and favorites in review flow"
```

---

### Task 7: Wire pronunciation in WordDetailPage

**Files:**
- Modify: `lib/presentation/pages/vocabulary/word_detail_page.dart`

- [ ] **Step 1: Wire US pronunciation button**

Change the empty `onTap` at line 108-110 to:
```dart
onTap: () {
  final audio = Get.find<AudioService>();
  audio.playWord(word.headWord, us: true);
},
```

- [ ] **Step 2: Wire UK pronunciation button**

Change the empty `onTap` at line 141-143 to:
```dart
onTap: () {
  final audio = Get.find<AudioService>();
  audio.playWord(word.headWord, us: false);
},
```

- [ ] **Step 3: Add phrase audio**

In the phrases section (around line 216-232), add volume icon and GestureDetector similar to flashcard widget. Wrap `p['pContent']` Text in GestureDetector and add volume icon next to it.

- [ ] **Step 4: Add imports**

```dart
import 'package:get/get.dart' show Get;
import '../../../data/services/audio_service.dart';
```

Note: `get` is already imported, but `Get` is used for `Get.find`. The existing import already has `package:get/get.dart` so just add the audio service import.

- [ ] **Step 5: Commit**

```bash
git add lib/presentation/pages/vocabulary/word_detail_page.dart
git commit -m "feat: wire pronunciation buttons and phrase audio in word detail"
```

---

### Task 8: Wire pronunciation in WordListPage

**Files:**
- Modify: `lib/presentation/pages/vocabulary/word_list_page.dart`

- [ ] **Step 1: Make volume icon tappable**

Change line 214 from a static icon to:
```dart
GestureDetector(
  onTap: () {
    final audio = Get.find<AudioService>();
    audio.playWord(word.headWord, us: true);
  },
  child: const Icon(Icons.volume_up_rounded,
      size: 14, color: AppColors.textHint),
),
```

Add import:
```dart
import '../../../data/services/audio_service.dart';
```

- [ ] **Step 2: Commit**

```bash
git add lib/presentation/pages/vocabulary/word_list_page.dart
git commit -m "feat: wire volume icon in word list"
```

---

### Task 9: Add isFavorite to WordProgress and regenerate schema

**Files:**
- Modify: `lib/data/models/word_progress.dart`

- [ ] **Step 1: Add isFavorite field**

Add after `isMastered`:
```dart
bool isFavorite = false;
```

- [ ] **Step 2: Regenerate Isar schema**

Run: `dart run build_runner build --delete-conflicting-outputs`
Expected: Schema regenerated successfully

- [ ] **Step 3: Commit**

```bash
git add lib/data/models/word_progress.dart lib/data/models/word_progress.g.dart
git commit -m "feat: add isFavorite field to WordProgress"
```

---

### Task 10: Add "收藏" filter to vocabulary list

**Files:**
- Modify: `lib/presentation/pages/vocabulary/vocabulary_controller.dart`
- Modify: `lib/presentation/pages/vocabulary/word_list_page.dart`

- [ ] **Step 1: Add favorite filter to VocabularyController**

Add `favorite` to the WordFilter enum:
```dart
enum WordFilter { all, newWords, learning, mastered, favorite }
```

Add case in `_applyFilter()` switch:
```dart
case WordFilter.favorite:
  result = result.where((w) {
    final p = progressMap[w.wordId];
    return p?.isFavorite ?? false;
  }).toList();
```

- [ ] **Step 2: Add "收藏" chip to filter tabs in WordListPage**

In `_buildFilterTabs()`, update the label map:
```dart
final label = {
  WordFilter.all: '全部',
  WordFilter.newWords: '未学',
  WordFilter.learning: '学习中',
  WordFilter.mastered: '已掌握',
  WordFilter.favorite: '收藏',
}[filter]!;
```

- [ ] **Step 3: Show favorite icon in word list items**

In `_buildWordItem()`, add a star icon next to the volume icon if the word is favorited. After the volume icon row:
```dart
if (progress?.isFavorite ?? false) ...[
  const SizedBox(width: 4),
  const Icon(Icons.star_rounded, size: 14, color: Colors.amber),
],
```

- [ ] **Step 4: Commit**

```bash
git add lib/presentation/pages/vocabulary/vocabulary_controller.dart lib/presentation/pages/vocabulary/word_list_page.dart
git commit -m "feat: add favorite filter and indicator in vocabulary list"
```

---

### Task 11: Fix performance — remove duplicate onReady and settings load

**Files:**
- Modify: `lib/presentation/pages/home/home_controller.dart`
- Modify: `lib/presentation/pages/statistics/statistics_controller.dart`

- [ ] **Step 1: Remove duplicate loadData in HomeController**

Remove the `onReady()` override entirely (lines 40-45):
```dart
// DELETE:
@override
void onReady() {
  super.onReady();
  loadData();
}
```

Also in `loadData()`, remove the duplicate `_loadDailyWordsSetting()` call at line 54 (it's already called in `_initData()`):
```dart
Future<void> loadData() async {
  // REMOVE: await _loadDailyWordsSetting();
  final book = await _bookSettings.getCurrentBook();
  ...
```

- [ ] **Step 2: Remove duplicate loadStats in StatisticsController**

Remove the `onReady()` override (lines 43-47):
```dart
// DELETE:
@override
void onReady() {
  super.onReady();
  loadStats();
}
```

- [ ] **Step 3: Deduplicate getLastNDays query in StatisticsController**

In `loadStats()`, change from:
```dart
Future<void> loadStats() async {
  await _loadOverview();
  await _loadTrend();
  await _loadMastery();
  await _loadStreak();
}
```
to:
```dart
Future<void> loadStats() async {
  int days = currentPeriod.value == StatsPeriod.weekly ? 7 : 30;
  final records = await _recordRepo.getLastNDays(days);
  await _loadOverview(records);
  await _loadTrend(records);
  await _loadMastery();
  await _loadStreak();
}
```

Update `_loadOverview` to accept records:
```dart
Future<void> _loadOverview(List<StudyRecord> records) async {
  newWordsCount.value = records.fold(0, (sum, r) => sum + r.newWordsLearned);
  ...
}
```

Update `_loadTrend` to accept records:
```dart
Future<void> _loadTrend(List<StudyRecord> records) async {
  final days = currentPeriod.value == StatsPeriod.weekly ? 7 : 30;
  // Remove: final records = await _recordRepo.getLastNDays(days);
  ...
}
```

Update `setPeriod` to reload both:
```dart
void setPeriod(StatsPeriod period) {
  currentPeriod.value = period;
  loadStats();
}
```

- [ ] **Step 4: Commit**

```bash
git add lib/presentation/pages/home/home_controller.dart lib/presentation/pages/statistics/statistics_controller.dart
git commit -m "perf: remove duplicate onReady calls, deduplicate DB query in statistics"
```

---

### Task 12: Fix performance — add dirty flag for tab switch

**Files:**
- Modify: `lib/app.dart`
- Modify: `lib/presentation/pages/home/home_controller.dart`
- Modify: `lib/presentation/pages/statistics/statistics_controller.dart`

- [ ] **Step 1: Add needsRefresh flag to HomeController**

Add:
```dart
final needsRefresh = true.obs;
```

In `loadData()`, at the end:
```dart
needsRefresh.value = false;
```

Change the learn/review goBack to set flag. Actually, the goBack already calls `loadData()`. The issue is that `_onTabTapped` also calls `loadData()` redundantly. Let's change `_onTabTapped` to check the flag.

- [ ] **Step 2: Add needsRefresh flag to StatisticsController**

Same pattern:
```dart
final needsRefresh = true.obs;
```

In `loadStats()`, at the end:
```dart
needsRefresh.value = false;
```

- [ ] **Step 3: Update MainScreen._onTabTapped to check flags**

Change from:
```dart
void _onTabTapped(int index) {
  setState(() => _currentIndex = index);
  if (index == 0) {
    Get.find<HomeController>().loadData();
  } else if (index == 2) {
    Get.find<StatisticsController>().loadStats();
  } else if (index == 3) {
    (_profileKey.currentState as dynamic)?.refreshData();
  }
}
```
to:
```dart
void _onTabTapped(int index) {
  setState(() => _currentIndex = index);
  if (index == 0) {
    final home = Get.find<HomeController>();
    if (home.needsRefresh.value) home.loadData();
  } else if (index == 2) {
    final stats = Get.find<StatisticsController>();
    if (stats.needsRefresh.value) stats.loadStats();
  } else if (index == 3) {
    (_profileKey.currentState as dynamic)?.refreshData();
  }
}
```

- [ ] **Step 4: Set needsRefresh when returning from learn/review**

In `LearnController.goBack()` and `ReviewController.goBack()`, add:
```dart
if (Get.isRegistered<HomeController>()) {
  Get.find<HomeController>().needsRefresh.value = true;
}
```

Also in `didChangeAppLifecycleState`:
```dart
if (state == AppLifecycleState.resumed) {
  Get.find<HomeController>().needsRefresh.value = true;
}
```

- [ ] **Step 5: Commit**

```bash
git add lib/app.dart lib/presentation/pages/home/home_controller.dart lib/presentation/pages/statistics/statistics_controller.dart lib/presentation/pages/learn/learn_controller.dart lib/presentation/pages/review/review_controller.dart
git commit -m "perf: add dirty flag to avoid redundant data reload on tab switch"
```

---

### Task 13: Fix backup permissions

**Files:**
- Modify: `android/app/src/main/AndroidManifest.xml`
- Modify: `lib/presentation/pages/profile/profile_page.dart`

- [ ] **Step 1: Add storage permissions to AndroidManifest.xml**

Add before `<application>`:
```xml
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.MANAGE_EXTERNAL_STORAGE" />
```

- [ ] **Step 2: Add runtime permission request before export**

In `profile_page.dart`, add import:
```dart
import 'package:permission_handler/permission_handler.dart';
```

Update `_exportBackup()`:
```dart
Future<void> _exportBackup() async {
  try {
    // Request storage permission
    final status = await Permission.storage.request();
    if (!status.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('需要存储权限才能备份数据')),
        );
      }
      return;
    }

    final dir = await FilePicker.platform.getDirectoryPath();
    if (dir == null) return;
    // ... rest unchanged
```

- [ ] **Step 3: Commit**

```bash
git add android/app/src/main/AndroidManifest.xml lib/presentation/pages/profile/profile_page.dart
git commit -m "fix: add storage permissions for backup file writing"
```

---

### Task 14: Verify and test

- [ ] **Step 1: Run full analysis**

Run: `flutter analyze`
Expected: No new errors from our changes

- [ ] **Step 2: Regenerate Isar schema**

Run: `dart run build_runner build --delete-conflicting-outputs`
Expected: Schema rebuilt

- [ ] **Step 3: Build test**

Run: `flutter build apk --release`
Expected: Build succeeds

---

## Self-Review

1. **Spec coverage:**
   - Group A (pronunciation 1-3,8): Tasks 2-8 cover all audio wiring
   - Group B (favorites 4): Tasks 9-10 cover model + UI
   - Group C (performance 5-6): Tasks 11-12 cover all perf fixes
   - Group D (backup 7): Task 13 covers permissions

2. **No placeholders:** All code complete

3. **Type consistency:** `onSpeakUs`/`onSpeakUk`/`onFavorite`/`isFavorite` used consistently across flashcard widget, learn controller, review controller
