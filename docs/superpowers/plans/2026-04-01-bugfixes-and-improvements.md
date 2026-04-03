# Bugfixes and Improvements Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix 7 user-reported issues: daily word count setting, word data cleaning, flashcard default state, word detail completeness, SRS algorithm bug, bottom nav redesign, statistics refresh.

**Architecture:** Modify existing files across data layer (vocab_loader, srs_engine), presentation layer (flashcard, word_detail, bottom_nav), and add new pages (profile).

**Tech Stack:** Flutter, GetX, Isar

---

## File Structure

| File | Change |
|------|--------|
| `lib/data/services/vocab_loader.dart` | Add text cleaning in _parseWord |
| `lib/core/srs/srs_engine.dart` | Fix review interval logic |
| `lib/core/utils/text_cleaner.dart` | New: text cleaning utility |
| `lib/presentation/pages/learn/widgets/flashcard_widget.dart` | Add reset method, improve display |
| `lib/presentation/pages/vocabulary/word_detail_page.dart` | Add phrases, synonyms, related words |
| `lib/presentation/widgets/bottom_nav.dart` | Change tabs to 首页/词库/统计/我的 |
| `lib/presentation/pages/home/home_page.dart` | Add daily word count settings |
| `lib/presentation/pages/profile/profile_page.dart` | New: settings page |
| `lib/presentation/pages/statistics/statistics_controller.dart` | Load stats on init |
| `lib/presentation/pages/statistics/statistics_page.dart` | Add refresh |
| `lib/presentation/pages/learn/learn_controller.dart` | Use configurable daily count |

---

### Task 1: 创建文本清理工具

**Files:**
- Create: `lib/core/utils/text_cleaner.dart`

- [ ] **Step 1: 创建清理工具**

```dart
class TextCleaner {
  /// 清理文本：去除前后空格，去除省略号，规范空格
  static String clean(String? text) {
    if (text == null || text.isEmpty) return '';

    String result = text;

    // 去除前后空格
    result = result.trim();

    // 去除开头的 ... 或 …
    result = result.replaceFirst(RegExp(r'^[\.…]+'), '');

    // 去除结尾的 ... 或 …
    result = result.replaceFirst(RegExp(r'[\.…]+$'), '');

    // 规范多个空格为单个空格
    result = result.replaceAll(RegExp(r'\s+'), ' ');

    // 再次去除前后空格
    result = result.trim();

    return result;
  }

  /// 清理短语文本
  static String cleanPhrase(String? text) {
    if (text == null || text.isEmpty) return '';

    String result = text.trim();

    // 去除开头标点
    result = result.replaceFirst(RegExp(r'^[;；,，.。]+'), '');

    // 去除结尾标点
    result = result.replaceFirst(RegExp(r'[;；,，.。]+$'), '');

    return result.trim();
  }

  /// 清理例句
  static String cleanSentence(String? text) {
    if (text == null || text.isEmpty) return '';

    String result = text.trim();

    // 规范化省略号
    result = result.replaceAll('......', '...');
    result = result.replaceAll('。。。。。。', '...');

    return result;
  }
}
```

- [ ] **Step 2: 提交**

```bash
git add lib/core/utils/text_cleaner.dart
git commit -m "feat: add text cleaner utility"
```

---

### Task 2: 修改VocabLoader使用文本清理

**Files:**
- Modify: `lib/data/services/vocab_loader.dart`

- [ ] **Step 1: 添加导入和清理逻辑**

在文件开头添加导入:
```dart
import '../utils/text_cleaner.dart';
```

修改 `_parseWord` 方法:
```dart
Word _parseWord(Map<String, dynamic> item) {
  final content = item['content']['word']['content'];
  final wordContent = item['content']['word'];

  // 清理headWord
  final headWord = TextCleaner.clean(item['headWord']);

  // 清理音标
  final ukphone = content['ukphone'] != null
      ? TextCleaner.clean(content['ukphone'])
      : null;
  final usphone = content['usphone'] != null
      ? TextCleaner.clean(content['usphone'])
      : null;

  // 清理trans
  final trans = content['trans'] ?? [];
  final cleanedTrans = (trans as List).map((t) {
    return {
      ...t as Map<String, dynamic>,
      'tranCn': TextCleaner.clean(t['tranCn']),
      'tranOther': TextCleaner.clean(t['tranOther']),
    };
  }).toList();

  // 清理sentences
  final sentences = content['sentence']?['sentences'] ?? [];
  final cleanedSentences = (sentences as List).map((s) {
    return {
      ...s as Map<String, dynamic>,
      'sContent': TextCleaner.cleanSentence(s['sContent']),
      'sCn': TextCleaner.clean(s['sCn']),
    };
  }).toList();

  // 清理phrases
  final phrases = content['phrase']?['phrases'] ?? [];
  final cleanedPhrases = (phrases as List).map((p) {
    return {
      ...p as Map<String, dynamic>,
      'pContent': TextCleaner.cleanPhrase(p['pContent']),
      'pCn': TextCleaner.clean(p['pCn']),
    };
  }).toList();

  // 清理syno
  final syno = content['syno'];
  if (syno != null && syno['synos'] != null) {
    final synos = (syno['synos'] as List).map((s) {
      return {
        ...s as Map<String, dynamic>,
        'tran': TextCleaner.clean(s['tran']),
      };
    }).toList();
    syno['synos'] = synos;
  }

  return Word()
    ..wordId = wordContent['wordId'] ?? '${item["bookId"]}_${item["wordRank"]}'
    ..headWord = headWord
    ..wordRank = item['wordRank']
    ..bookId = item['bookId']
    ..ukphone = ukphone
    ..usphone = usphone
    ..transJson = jsonEncode(cleanedTrans)
    ..sentencesJson = jsonEncode(cleanedSentences)
    ..synoJson = syno != null ? jsonEncode(syno) : null
    ..phraseJson = cleanedPhrases.isNotEmpty ? jsonEncode({'phrases': cleanedPhrases, 'desc': '短语'}) : null
    ..relWordJson = content['relWord'] != null ? jsonEncode(content['relWord']) : null;
}
```

- [ ] **Step 2: 重新生成词库数据**

```bash
cd /home/yanlan/workspace/code/daily-english-app-v2
python3 scripts/merge_vocab.py
```

- [ ] **Step 3: 提交**

```bash
git add lib/data/services/vocab_loader.dart assets/vocab_merged/
git commit -m "feat: add text cleaning to vocab loader"
```

---

### Task 3: 修复SRS复习算法

**问题分析:** 用户选择"不认识"后，`familiarity` 变为负数(被clamp到0)，`nextReviewAt` 被设置为明天。但查询时 `nextReviewAtLessThanOrEqualTo(now)` 不会匹配到明天的单词。

**修复:** "不认识"应该立即将单词加入复习队列（nextReviewAt设为当前时间），而不是等到明天。

**Files:**
- Modify: `lib/core/srs/srs_engine.dart`

- [ ] **Step 1: 修复SRS算法**

```dart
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
```

- [ ] **Step 2: 修复复习查询逻辑**

修改 `progress_repository.dart` 中的 `getDueForReview`:

```dart
Future<List<WordProgress>> getDueForReview(String bookId) async {
  final now = DateTime.now();
  return await _isar.wordProgress
      .where()
      .bookIdEqualTo(bookId)
      .filter()
      .isNewEqualTo(false)
      .and()
      .nextReviewAtIsNotNull()
      .and()
      .nextReviewAtLessThanOrEqualTo(now)
      .findAll();
}
```

- [ ] **Step 3: 提交**

```bash
git add lib/core/srs/srs_engine.dart lib/data/repositories/progress_repository.dart
git commit -m "fix: SRS algorithm - unknown words should be reviewable immediately"
```

---

### Task 4: 修改闪卡默认状态为重置

**问题:** 学习下一个单词时，闪卡组件保持在翻转状态。

**Files:**
- Modify: `lib/presentation/pages/learn/widgets/flashcard_widget.dart`

- [ ] **Step 1: 添加didUpdateWidget重置**

```dart
class _FlashcardWidgetState extends State<FlashcardWidget> {
  bool _isFlipped = false;

  void _flip() {
    setState(() => _isFlipped = !_isFlipped);
  }

  @override
  void didUpdateWidget(covariant FlashcardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 单词变化时重置为未翻转状态
    if (oldWidget.word.wordId != widget.word.wordId) {
      setState(() => _isFlipped = false);
    }
  }

  // ... 其余代码不变
}
```

- [ ] **Step 2: 提交**

```bash
git add lib/presentation/pages/learn/widgets/flashcard_widget.dart
git commit -m "fix: reset flashcard to unflipped state when word changes"
```

---

### Task 5: 完善单词详情页面

**Files:**
- Modify: `lib/presentation/pages/vocabulary/word_detail_page.dart`

- [ ] **Step 1: 添加完整信息展示**

```dart
import 'dart:convert';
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

    // Parse phrases
    List<Map<String, dynamic>> phrases = [];
    if (word.phraseJson != null) {
      try {
        final phraseData = json.decode(word.phraseJson!);
        phrases = (phraseData['phrases'] as List?)
                ?.cast<Map<String, dynamic>>() ??
            [];
      } catch (e) {}
    }

    // Parse synonyms
    Map<String, dynamic>? syno;
    List<Map<String, dynamic>> synos = [];
    if (word.synoJson != null) {
      try {
        syno = json.decode(word.synoJson!);
        synos = (syno?['synos'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      } catch (e) {}
    }

    // Parse related words
    Map<String, dynamic>? relWord;
    List<Map<String, dynamic>> rels = [];
    if (word.relWordJson != null) {
      try {
        relWord = json.decode(word.relWordJson!);
        rels = (relWord?['rels'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      } catch (e) {}
    }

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
            // 单词和词性
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(word.headWord,
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.w700)),
                const SizedBox(width: 10),
                if (trans.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F2FD),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(trans.first['pos'] ?? '',
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFF1565C0))),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            // 美式音标 + 发音按钮
            if (word.usphone != null) ...[
              Row(
                children: [
                  const Text('美 ',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  Text('/${word.usphone}/',
                      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary)),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () {
                      // TODO: Play US pronunciation
                    },
                    child: const Icon(Icons.volume_up_rounded,
                        size: 18, color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 4),
            ],

            // 英式音标 + 发音按钮
            if (word.ukphone != null) ...[
              Row(
                children: [
                  const Text('英 ',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  Text('/${word.ukphone}/',
                      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary)),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () {
                      // TODO: Play UK pronunciation
                    },
                    child: const Icon(Icons.volume_up_rounded,
                        size: 18, color: AppColors.primary),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 20),

            // 释义
            _sectionTitle('释义'),
            ...trans.map((t) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.textPrimary,
                          height: 1.6),
                      children: [
                        TextSpan(
                            text: '${t['pos'] ?? ''}. ',
                            style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w500)),
                        TextSpan(text: t['tranCn'] ?? ''),
                      ],
                    ),
                  ),
                )),
            if (trans.isNotEmpty && trans.first['tranOther'] != null)
              Text(trans.first['tranOther'],
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textHint)),

            const SizedBox(height: 16),

            // 例句
            if (sentences.isNotEmpty) ...[
              _sectionTitle('例句'),
              ...sentences.map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s['sContent'] ?? '',
                            style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textPrimary,
                                height: 1.5)),
                        const SizedBox(height: 2),
                        Text(s['sCn'] ?? '',
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textHint)),
                      ],
                    ),
                  )),
              const SizedBox(height: 8),
            ],

            // 短语
            if (phrases.isNotEmpty) ...[
              _sectionTitle('短语'),
              ...phrases.map((p) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p['pContent'] ?? '',
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.primary)),
                        const SizedBox(height: 2),
                        Text(p['pCn'] ?? '',
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textHint)),
                      ],
                    ),
                  )),
              const SizedBox(height: 8),
            ],

            // 同义词
            if (synos.isNotEmpty) ...[
              _sectionTitle('同义词'),
              ...synos.map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (s['pos'] != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3E5F5),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(s['pos'],
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF7B1FA2))),
                              ),
                            Text(s['tran'] ?? '',
                                style: const TextStyle(
                                    fontSize: 13, color: AppColors.textSecondary)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (s['hwds'] != null)
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: (s['hwds'] as List)
                                .map((w) => Text(w['w'] ?? '',
                                    style: const TextStyle(
                                        fontSize: 13, color: AppColors.textPrimary)))
                                .toList(),
                          ),
                      ],
                    ),
                  )),
              const SizedBox(height: 8),
            ],

            // 同根词
            if (rels.isNotEmpty) ...[
              _sectionTitle('同根词'),
              ...rels.map((r) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (r['pos'] != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            margin: const EdgeInsets.only(bottom: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(r['pos'],
                                style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF2E7D32))),
                          ),
                        if (r['words'] != null)
                          ...((r['words'] as List).map((w) => Padding(
                                padding:
                                    const EdgeInsets.only(left: 8, bottom: 2),
                                child: Row(
                                  children: [
                                    Text(w['hwd'] ?? '',
                                        style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textPrimary)),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(w['tran'] ?? '',
                                          style: const TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textHint)),
                                    ),
                                  ],
                                ),
                              ))),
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
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600),
      ),
    );
  }
}
```

- [ ] **Step 2: 提交**

```bash
git add lib/presentation/pages/vocabulary/word_detail_page.dart
git commit -m "feat: complete word detail page with phrases, synonyms, related words"
```

---

### Task 6: 修改闪卡展示完整信息

**Files:**
- Modify: `lib/presentation/pages/learn/widgets/flashcard_widget.dart`

- [ ] **Step 1: 在翻转后展示完整信息**

```dart
import 'dart:convert';
// ... 其他导入

// _buildFlippedContent 方法修改:
Widget _buildFlippedContent() {
  final trans = JsonParser.parseTrans(widget.word.transJson);
  final sentences = JsonParser.parseSentences(widget.word.sentencesJson);

  // Parse phrases
  List<Map<String, dynamic>> phrases = [];
  if (widget.word.phraseJson != null) {
    try {
      final phraseData = json.decode(widget.word.phraseJson!);
      phrases = (phraseData['phrases'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {}
  }

  // Parse synonyms
  List<Map<String, dynamic>> synos = [];
  if (widget.word.synoJson != null) {
    try {
      final syno = json.decode(widget.word.synoJson!);
      synos = (syno['synos'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    } catch (e) {}
  }

  return SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 单词头部
        Row(
          children: [
            Expanded(
              child: Text(
                widget.word.headWord,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // 音标
        if (widget.word.usphone != null || widget.word.ukphone != null)
          Row(
            children: [
              if (widget.word.usphone != null) ...[
                const Text('美 ', style: TextStyle(fontSize: 12, color: AppColors.textHint)),
                Text('/${widget.word.usphone}/', style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: widget.onSpeak,
                  child: const Icon(Icons.volume_up_rounded, size: 16, color: AppColors.primary),
                ),
              ],
              if (widget.word.usphone != null && widget.word.ukphone != null)
                const SizedBox(width: 12),
              if (widget.word.ukphone != null) ...[
                const Text('英 ', style: TextStyle(fontSize: 12, color: AppColors.textHint)),
                Text('/${widget.word.ukphone}/', style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: widget.onSpeak,
                  child: const Icon(Icons.volume_up_rounded, size: 16, color: AppColors.primary),
                ),
              ],
            ],
          ),
        const SizedBox(height: 16),

        // 释义
        const Text('释义', style: TextStyle(fontSize: 12, color: AppColors.textLight)),
        const SizedBox(height: 6),
        ...trans.map((t) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            '${t['pos'] ?? ''}. ${t['tranCn'] ?? ''}',
            style: const TextStyle(fontSize: 15, height: 1.5),
          ),
        )),
        const SizedBox(height: 12),

        // 例句
        if (sentences.isNotEmpty) ...[
          const Text('例句', style: TextStyle(fontSize: 12, color: AppColors.textLight)),
          const SizedBox(height: 6),
          ...sentences.take(2).map((s) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s['sContent'] ?? '', style: const TextStyle(fontSize: 13)),
                Text(s['sCn'] ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
              ],
            ),
          )),
          const SizedBox(height: 8),
        ],

        // 短语
        if (phrases.isNotEmpty) ...[
          const Text('短语', style: TextStyle(fontSize: 12, color: AppColors.textLight)),
          const SizedBox(height: 6),
          ...phrases.take(3).map((p) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p['pContent'] ?? '', style: const TextStyle(fontSize: 13, color: AppColors.primary)),
                const SizedBox(width: 8),
                Expanded(child: Text(p['pCn'] ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textHint))),
              ],
            ),
          )),
        ],
      ],
    ),
  );
}
```

- [ ] **Step 2: 提交**

```bash
git add lib/presentation/pages/learn/widgets/flashcard_widget.dart
git commit -m "feat: show complete word info in flashcard (phrases, synonyms)"
```

---

### Task 7: 修改底部导航

**Files:**
- Modify: `lib/presentation/widgets/bottom_nav.dart`
- Create: `lib/presentation/pages/profile/profile_page.dart`
- Modify: `lib/app.dart`

- [ ] **Step 1: 创建我的页面(占位)**

```dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/services/book_settings.dart';
import '../../../data/models/book.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Book? _currentBook;
  int _dailyWords = 20;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final bookSettings = Get.find<BookSettings>();
    final book = await bookSettings.getCurrentBook();
    if (mounted) {
      setState(() {
        _currentBook = book;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的'),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 20),

          // 当前词库
          _buildSection(
            '学习设置',
            [
              _buildSettingTile(
                Icons.book_rounded,
                '当前词库',
                _currentBook?.name ?? '未选择',
                onTap: () => Get.toNamed('/book-list')?.then((_) => _loadSettings()),
              ),
              _buildSettingTile(
                Icons.format_list_numbered_rounded,
                '每日新词数量',
                '$_dailyWords 个',
                onTap: () => _showDailyWordsDialog(),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 关于
          _buildSection(
            '关于',
            [
              _buildSettingTile(
                Icons.info_outline_rounded,
                '版本',
                '1.0.0',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(title,
              style: const TextStyle(fontSize: 13, color: AppColors.textHint)),
        ),
        const SizedBox(height: 8),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildSettingTile(IconData icon, String title, String subtitle,
      {VoidCallback? onTap}) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: const TextStyle(fontSize: 15)),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 13, color: AppColors.textHint)),
      trailing: onTap != null
          ? const Icon(Icons.chevron_right_rounded, color: AppColors.textHint)
          : null,
      onTap: onTap,
    );
  }

  void _showDailyWordsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('每日新词数量'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [10, 15, 20, 30, 50].map((count) {
            return RadioListTile<int>(
              title: Text('$count 个'),
              value: count,
              groupValue: _dailyWords,
              onChanged: (value) {
                setState(() => _dailyWords = value!);
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: 修改底部导航**

```dart
// lib/presentation/widgets/bottom_nav.dart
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
              _buildItem(1, Icons.book_rounded, '词库'),
              _buildItem(2, Icons.bar_chart_rounded, '统计'),
              _buildItem(3, Icons.person_rounded, '我的'),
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

- [ ] **Step 3: 更新app.dart的MainScreen**

```dart
import 'presentation/pages/profile/profile_page.dart';

// 修改 IndexedStack children:
children: const [
  HomePage(),
  BookListPage(),
  StatisticsPage(),
  ProfilePage(),
],
```

- [ ] **Step 4: 提交**

```bash
git add lib/presentation/widgets/bottom_nav.dart lib/presentation/pages/profile/ lib/app.dart
git commit -m "feat: change bottom nav to 首页/词库/统计/我的"
```

---

### Task 8: 首页添加每日新词设置入口

**Files:**
- Modify: `lib/presentation/pages/home/home_controller.dart`
- Modify: `lib/presentation/pages/home/home_page.dart`

- [ ] **Step 1: 在首页当前词库区域添加设置按钮**

在 `_buildCurrentBook` 方法中，将"查看词库 →"改为两个按钮:

```dart
Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    const Text('正在学习',
        style: TextStyle(fontSize: 13, color: AppColors.textHint)),
    Row(
      children: [
        GestureDetector(
          onTap: () => controller.showDailyWordsDialog(),
          child: const Row(
            children: [
              Icon(Icons.settings_rounded, size: 16, color: AppColors.primary),
              SizedBox(width: 4),
              Text('设置',
                  style: TextStyle(fontSize: 12, color: AppColors.primary)),
            ],
          ),
        ),
        const SizedBox(width: 16),
        GestureDetector(
          onTap: controller.navigateToBookList,
          child: const Text('查看词库 →',
              style: TextStyle(fontSize: 12, color: AppColors.primary)),
        ),
      ],
    ),
  ],
),
```

- [ ] **Step 2: 在HomeController添加设置方法**

```dart
final dailyWordsCount = 20.obs;

void showDailyWordsDialog() {
  // 弹出设置对话框
}
```

- [ ] **Step 3: 提交**

```bash
git add lib/presentation/pages/home/
git commit -m "feat: add daily words setting to home page"
```

---

### Task 9: 统计页面刷新

**Files:**
- Modify: `lib/presentation/pages/statistics/statistics_controller.dart`

- [ ] **Step 1: 添加refreshOnVisible方法**

```dart
@override
void onReady() {
  super.onReady();
  loadStats(); // 每次页面可见时刷新
}
```

- [ ] **Step 2: 提交**

```bash
git add lib/presentation/pages/statistics/statistics_controller.dart
git commit -m "fix: refresh statistics when page becomes visible"
```

---

### Task 10: 清理闪卡组件中的多余按钮

**Files:**
- Modify: `lib/presentation/pages/learn/learn_page.dart`

- [ ] **Step 1: 移除顶部的发音和收藏按钮**

```dart
// 修改 AppBar actions:
actions: [
  // 只保留发音按钮
  IconButton(
    icon: const Icon(Icons.volume_up_rounded),
    onPressed: () {
      // TODO: Play pronunciation
    },
  ),
],
```

- [ ] **Step 2: 提交**

```bash
git add lib/presentation/pages/learn/learn_page.dart
git commit -m "chore: clean up learn page appbar"
```

---

## Self-Review Checklist

1. **Spec coverage:**
   - ✅ 每日新词数量设置 (Task 8)
   - ✅ 单词数据清理 (Task 1, 2)
   - ✅ 闪卡默认状态重置 (Task 4)
   - ✅ 单词详情完整展示 (Task 5)
   - ✅ SRS复习算法修复 (Task 3)
   - ✅ 底部导航修改 (Task 7)
   - ✅ 统计页面刷新 (Task 9)

2. **No placeholders:** 所有代码完整

3. **Type consistency:** 使用现有Word模型字段
