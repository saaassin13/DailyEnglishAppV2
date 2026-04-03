# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Run Commands

```bash
flutter pub get                          # Install dependencies
dart run build_runner build              # Generate Isar .g.dart files (required after model changes)
flutter run                              # Run on connected device/emulator
./scripts/clear_app_data.sh             # Wipe app data on emulator via adb
flutter analyze                          # Static analysis (run after every code change)
```

---

## MUST FOLLOW — Rules

The following rules are **mandatory**. Violations require correction before merging.

### Rule 1: Three-Phase Development Per Feature

Each feature **must** complete all three phases independently. **Do not write code until Phase 3.**

**Development strategy: small features closed-loop, large adjustments batched.**

- Each feature is a self-contained unit that goes from design → plan → code → done
- Do NOT batch multiple features into one spec/plan (e.g., don't design "all 6 pages" in one brainstorm)
- UI polish and code cleanup happen inside the execute phase of each feature, not as separate batches
- Only cross-cutting concerns (global refactors, unified style changes, performance optimization) are done as independent batches

| Phase | Command | Output | Gate |
|-------|---------|--------|------|
| 1 | `/superpowers:brainstorm` | Spec at `docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md` | User approves spec |
| 2 | `/superpowers:write-plan` | Plan at `docs/superpowers/plans/YYYY-MM-DD-<feature-name>.md` | User approves plan |
| 3 | `/superpowers:execute-plan` | Code changes | All checkboxes marked, `flutter analyze` passes |

**Example of correct breakdown:**

```
Architecture spec (macro — models, routes, page skeleton)
  ├── Feature: Home dashboard     → spec → plan → execute → done
  ├── Feature: Learn flow         → spec → plan → execute → done
  ├── Feature: Review flow        → spec → plan → execute → done
  ├── Feature: Vocabulary browse  → spec → plan → execute → done
  └── Feature: Statistics page    → spec → plan → execute → done

Separate batch (only when needed):
  └── Global: Unify UI style across all pages
  └── Global: Extract shared components
```

**When each feature leaves the execute phase, it should be production-ready** — no separate "UI polish" or "code cleanup" phase needed.

### Rule 2: Plan Checkboxes Must Reflect Reality

- **Every Task completed → mark `- [x]` in the plan file immediately**
- All Tasks done → run `flutter analyze` → commit the plan file itself alongside code
- An unchecked box means "not done". A checked box means "verified working". Never check a box before the code compiles cleanly.

### Rule 3: Bug Fix Flow (Simplified but Mandatory)

When fixing bugs outside the three-phase flow:

1. **Confirm the problem** — describe what you observed and the expected behavior
2. **Confirm scope** — list files/areas that will be touched
3. **Get user approval** before making changes
4. **Commit message must explain the fix** — format: `fix: <what was broken> — <why this fixes it>`

For non-trivial fixes (multiple failed attempts, platform-specific behavior, architectural decisions), create a short note at `docs/bugs/YYYY-MM-DD-<short-desc>.md` with:
- Problem description
- What was tried and why it failed
- Final solution and why it works

### Rule 4: Verification After Every Code Change

After any code edit, **must** run:
```bash
flutter analyze
```
Do not report completion if there are errors. Fix them first.

### Rule 5: Isar Model Changes Require Code Generation

After modifying any Isar model file, **must** run:
```bash
dart run build_runner build --delete-conflicting-outputs
```
Without this, the app will fail to compile.

### Rule 6: Never Break Existing Functionality

Before removing code labeled as "duplicate" or "redundant":
- Trace the data flow end-to-end
- A function called twice may serve different call paths
- When in doubt, ask the user

---

## Project Background — Architecture (Reference)

The following sections describe how the app is built. **Read these when you need context, not as rules to follow.**

### Tech Stack

Flutter app using **GetX** for state management/routing and **Isar** for local NoSQL storage. UI is Chinese-localized (简体中文).

### Key Patterns

- **State Management**: GetX with `.obs` reactive variables, `Obx()` widgets, `GetxController` lifecycle (`onInit`/`onReady`)
- **DI**: Repositories/services registered in `main()` via `Get.put()`/`Get.putAsync()`; controllers via `Bindings` classes with `Get.lazyPut()`
- **Routing**: Named routes in `lib/app.dart`, arguments via `Get.arguments`, navigation via `Get.toNamed()`
- **Navigation**: Home screen is a `MainScreen` `StatefulWidget` with 4-tab `IndexedStack`; tab switches trigger data refreshes

### Data Layer

- **Models** (Isar Collections): `Word`, `WordProgress`, `Book`, `StudyRecord` — each has a `bookId` field
- **Repositories**: `WordRepository`, `ProgressRepository`, `BookRepository`, `RecordRepository` — wrap Isar queries
- **Services**: `VocabLoader` (one-time JSON seeding), `BookSettings` (current book via SharedPreferences), `TimerService` (study time tracking)
- **SRS Engine** (`lib/core/srs/srs_engine.dart`): Spaced repetition with 3 familiarity levels (unknown/fuzzy/known), familiarity score 0-100, review intervals from 1h to 15d

### Study Record Architecture

`StudyRecord` uses `bookId` for per-book vs global distinction:
- `bookId = ''` — global record (used by statistics page, profile overview, streak, study time)
- `bookId = 'xxx'` — per-book record (used by home page "today's plan" for current book)
- Learn/Review controllers write to **both** per-book and global records on every action
- Study time is always global (TimerService saves to `getToday()`)

### Presentation Pattern

Each feature: `feature_controller.dart` + `feature_page.dart` (+ optional widgets/)
- Home: Dashboard with today's plan, streak, accuracy
- Learn: New words flow — flashcard (self-assess) → quiz (for unknowns)
- Review: Due-for-review words — same flow as Learn, saves partial progress on early exit
- Vocabulary: Book browsing, word list with pagination/filtering/sorting/search
- Statistics: Weekly/monthly overview, trend charts
- Profile: Settings (daily word count, learning order), learning overview

### Conventions

- `GlobalKey` pattern used for refreshing `StatefulWidget` pages inside `IndexedStack` on tab switch
- Post-navigation data refresh uses `Future.delayed()` callbacks to controllers
- `TextCleaner` sanitizes vocabulary data (whitespace, trailing punctuation, ellipses)
- Words have both UK and US phonetics (`ukphone`/`usphone`) with corresponding audio playback

### Audio Playback (Android)

Android audio focus management in `AudioService` (`lib/data/services/audio_service.dart`):
- Uses `audio_session` with `gainTransientMayDuck` — duck other apps' audio without pausing them
- **Must call `abandonAudioFocus()` after playback completes** to restore ducked apps' volume (without this, volume stays low permanently)
- `usage: media` so volume follows the system media volume slider
- iOS uses `mixWithOthers` via `AVAudioSessionCategoryOptions`
- Do NOT change `usage` to `notification` or remove `abandonAudioFocus()` — tested extensively, both break behavior on Android
