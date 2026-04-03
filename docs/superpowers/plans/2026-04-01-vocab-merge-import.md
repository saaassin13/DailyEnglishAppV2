# 词库合并/去重/导入 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 将86个原始JSON词库文件合并、去重、刷新bookId，生成精简的合并词库，并实现Dart导入层将词库数据加载到Isar数据库。

**Architecture:** Python预处理脚本负责离线合并/去重，输出精简JSON到assets；Dart VocabLoader在App首次启动时读取合并后的JSON并批量导入Isar。

**Tech Stack:** Python 3 (preprocessing), Flutter/Dart (runtime), Isar (database)

---

## File Structure

| File | Responsibility |
|------|----------------|
| `scripts/merge_vocab.py` | 读取原始JSON，合并去重，输出精简JSON |
| `assets/vocab_merged/*.json` | 合并后的词库文件(23个) |
| `lib/data/models/word.dart` | Word Isar数据模型 |
| `lib/data/models/book.dart` | Book Isar数据模型 |
| `lib/data/models/word_progress.dart` | WordProgress Isar数据模型 |
| `lib/data/services/vocab_loader.dart` | 读取合并JSON，导入Isar |
| `pubspec.yaml` | 注册assets路径 |
| `lib/app.dart` | 启动时调用VocabLoader |

---

### Task 1: 创建Python合并脚本

**Files:**
- Create: `scripts/merge_vocab.py`

- [x] **Step 1: 创建脚本框架**

```python
#!/usr/bin/env python3
"""
词库合并脚本
读取 assets/json-full/ 下的原始JSON文件，合并去重后输出到 assets/vocab_merged/
"""
import json
import os
from collections import defaultdict
from pathlib import Path

SCRIPT_DIR = Path(__file__).parent
PROJECT_ROOT = SCRIPT_DIR.parent
INPUT_DIR = PROJECT_ROOT / "assets" / "json-full"
OUTPUT_DIR = PROJECT_ROOT / "assets" / "vocab_merged"

# 词库分组映射: base_name -> (display_name, category)
BOOK_CONFIG = {
    "PEPXiaoXue3": ("小学英语(PEP)三年级", "基础教育"),
    "PEPXiaoXue4": ("小学英语(PEP)四年级", "基础教育"),
    "PEPXiaoXue5": ("小学英语(PEP)五年级", "基础教育"),
    "PEPXiaoXue6": ("小学英语(PEP)六年级", "基础教育"),
    "PEPChuZhong7": ("初中英语(PEP)七年级", "基础教育"),
    "PEPChuZhong8": ("初中英语(PEP)八年级", "基础教育"),
    "PEPChuZhong9": ("初中英语(PEP)九年级", "基础教育"),
    "ChuZhong": ("初中英语(其他)", "基础教育"),
    "WaiYanSheChuZhong": ("初中英语(外研社)", "基础教育"),
    "PEPGaoZhong": ("高中英语(PEP)", "基础教育"),
    "BeiShiGaoZhong": ("高中英语(北师大)", "基础教育"),
    "GaoZhong": ("高中英语(其他)", "基础教育"),
    "CET4": ("CET-4 核心词汇", "考试词汇"),
    "CET6": ("CET-6 核心词汇", "考试词汇"),
    "KaoYan": ("考研英语词汇", "考试词汇"),
    "Level4": ("专业四级词汇", "考试词汇"),
    "Level8": ("专业八级词汇", "考试词汇"),
    "IELTS": ("雅思核心词汇", "出国留学"),
    "TOEFL": ("托福核心词汇", "出国留学"),
    "GRE": ("GRE 核心词汇", "出国留学"),
    "GMAT": ("GMAT 核心词汇", "出国留学"),
    "SAT": ("SAT 核心词汇", "出国留学"),
    "BEC": ("BEC 商务英语", "商务英语"),
}


def get_base_name(filename: str) -> str:
    """从文件名提取基础名称，丢弃luan(乱序)版本"""
    name = filename.replace(".json", "")
    if "luan" in name.lower():
        return None
    # 去掉 _N 后缀
    parts = name.rsplit("_", 1)
    if len(parts) == 2 and parts[1].isdigit():
        return parts[0]
    return name


def content_richness(item: dict) -> int:
    """计算条目的数据丰富度(用于去重时选择更完整的条目)"""
    content = item.get("content", {}).get("word", {}).get("content", {})
    score = 0
    # 释义数量
    trans = content.get("trans", [])
    score += len(json.dumps(trans, ensure_ascii=False))
    # 例句数量
    sentences = content.get("sentence", {}).get("sentences", [])
    score += len(json.dumps(sentences, ensure_ascii=False))
    # 同义词
    syno = content.get("syno", {})
    score += len(json.dumps(syno, ensure_ascii=False)) // 2
    # 短语
    phrase = content.get("phrase", {})
    score += len(json.dumps(phrase, ensure_ascii=False)) // 2
    return score


def dedup_words(items: list) -> list:
    """按headWord去重，保留数据更丰富的条目"""
    word_map = {}
    for item in items:
        head_word = item["headWord"]
        if head_word not in word_map:
            word_map[head_word] = item
        else:
            existing = word_map[head_word]
            if content_richness(item) > content_richness(existing):
                word_map[head_word] = item
            elif content_richness(item) == content_richness(existing):
                # 丰富度相同时，保留wordRank更小的
                if item.get("wordRank", 99999) < existing.get("wordRank", 99999):
                    word_map[head_word] = item
    return list(word_map.values())


def reassign_book_id(items: list, base_name: str) -> list:
    """刷新所有条目的bookId和wordId"""
    # 按字母排序
    items.sort(key=lambda x: x["headWord"].lower())

    for i, item in enumerate(items, 1):
        item["bookId"] = base_name
        item["wordRank"] = i
        # 刷新wordId
        word_content = item.get("content", {}).get("word", {})
        word_content["wordId"] = f"{base_name}_{i}"
        # 同时更新顶层的wordId(如果有)
        if "wordId" in item:
            item["wordId"] = f"{base_name}_{i}"

    return items


def process_book_group(base_name: str, file_paths: list) -> dict:
    """处理一个词库分组"""
    all_items = []
    for fp in file_paths:
        with open(fp, "r", encoding="utf-8") as f:
            data = json.load(f)
            all_items.extend(data)

    print(f"  {base_name}: 合并 {len(all_items)} 个条目", end="")

    # 去重
    deduped = dedup_words(all_items)
    print(f" -> 去重后 {len(deduped)} 个", end="")

    # 刷新bookId和排序
    result = reassign_book_id(deduped, base_name)
    print(f" -> bookId={base_name}")

    return {
        "base_name": base_name,
        "display_name": BOOK_CONFIG.get(base_name, (base_name, "其他"))[0],
        "category": BOOK_CONFIG.get(base_name, (base_name, "其他"))[1],
        "total_words": len(result),
        "words": result,
    }


def main():
    # 创建输出目录
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    # 按基础名称分组文件
    groups = defaultdict(list)
    for filename in sorted(os.listdir(INPUT_DIR)):
        if not filename.endswith(".json"):
            continue
        base_name = get_base_name(filename)
        if base_name is None:
            print(f"跳过乱序版本: {filename}")
            continue
        groups[base_name].append(INPUT_DIR / filename)

    print(f"发现 {len(groups)} 个词库分组\n")

    book_summary = []
    for base_name in sorted(groups.keys()):
        file_paths = groups[base_name]
        result = process_book_group(base_name, file_paths)

        # 输出合并后的JSON
        output_path = OUTPUT_DIR / f"{base_name}.json"
        with open(output_path, "w", encoding="utf-8") as f:
            json.dump(result["words"], f, ensure_ascii=False, indent=None)

        book_summary.append({
            "bookId": base_name,
            "name": result["display_name"],
            "category": result["category"],
            "totalWords": result["total_words"],
        })

    # 输出词库索引(可选，方便调试)
    summary_path = OUTPUT_DIR / "_books_index.json"
    with open(summary_path, "w", encoding="utf-8") as f:
        json.dump(book_summary, f, ensure_ascii=False, indent=2)

    print(f"\n完成! 共生成 {len(book_summary)} 个词库文件到 {OUTPUT_DIR}")
    print(f"词库索引: {summary_path}")


if __name__ == "__main__":
    main()
```

- [x] **Step 2: 运行脚本验证**

```bash
cd /home/yanlan/workspace/code/daily-english-app-v2
python3 scripts/merge_vocab.py
```

Expected output: 显示23个词库分组的合并结果，生成 `assets/vocab_merged/` 目录

- [x] **Step 3: 验证输出结果**

```bash
ls -la assets/vocab_merged/
cat assets/vocab_merged/_books_index.json
```

Expected: 23个JSON文件 + 1个索引文件

- [x] **Step 4: 验证数据正确性**

```bash
python3 -c "
import json
with open('assets/vocab_merged/CET4.json') as f:
    data = json.load(f)
print(f'CET4 总词数: {len(data)}')
print(f'第一个词: {data[0][\"headWord\"]}, bookId: {data[0][\"bookId\"]}, wordRank: {data[0][\"wordRank\"]}')
print(f'最后一个词: {data[-1][\"headWord\"]}, bookId: {data[-1][\"bookId\"]}, wordRank: {data[-1][\"wordRank\"]}')
# 检查是否有重复
words = [d['headWord'] for d in data]
print(f'去重检查: {len(words)} 词, {len(set(words))} 唯一')
"
```

Expected: CET4约4500词，bookId=CET4，wordRank从1开始递增，无重复

- [x] **Step 5: 提交**

```bash
git add scripts/merge_vocab.py assets/vocab_merged/
git commit -m "feat: add vocab merge script and merged vocabulary files

- Python script merges split JSON files by base name
- Deduplicates words keeping richest content entry
- Reassigns bookId and renumbers wordRank
- Generates 23 merged vocabulary JSON files"
```

---

### Task 2: 创建Word数据模型

**Files:**
- Create: `lib/data/models/word.dart`

- [x] **Step 1: 创建Word模型**

```dart
import 'package:isar/isar.dart';

part 'word.g.dart';

@collection
class Word {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String wordId; // 如 "CET4_1"

  @Index()
  late String headWord; // 单词，如 "abandon"

  late int wordRank; // 排序

  @Index()
  late String bookId; // 所属词库，如 "CET4"

  String? ukphone; // 英式音标
  String? usphone; // 美式音标

  // 释义列表 (JSON字符串)
  late String transJson;

  // 例句列表 (JSON字符串)
  late String sentencesJson;

  // 同义词 (JSON字符串)
  String? synoJson;

  // 短语 (JSON字符串)
  String? phraseJson;

  // 同根词 (JSON字符串)
  String? relWordJson;
}
```

- [x] **Step 2: 提交**

```bash
git add lib/data/models/word.dart
git commit -m "feat: add Word Isar data model"
```

---

### Task 3: 创建Book数据模型

**Files:**
- Create: `lib/data/models/book.dart`

- [x] **Step 1: 创建Book模型**

```dart
import 'package:isar/isar.dart';

part 'book.g.dart';

@collection
class Book {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String bookId; // 如 "CET4"

  late String name; // 如 "CET-4 核心词汇"

  @Index()
  late String category; // 如 "考试词汇"

  late int totalWords; // 总词数

  String? description; // 描述

  int sortOrder = 0; // 排序
}
```

- [x] **Step 2: 提交**

```bash
git add lib/data/models/book.dart
git commit -m "feat: add Book Isar data model"
```

---

### Task 4: 创建WordProgress数据模型

**Files:**
- Create: `lib/data/models/word_progress.dart`

- [x] **Step 1: 创建WordProgress模型**

```dart
import 'package:isar/isar.dart';

part 'word_progress.g.dart';

@collection
class WordProgress {
  Id id = Isar.autoIncrement;

  @Index()
  late String wordId; // 关联Word.wordId

  @Index()
  late String bookId; // 所属词库

  int familiarity = 0; // 认识度 0-100
  int reviewCount = 0; // 复习次数
  int correctCount = 0; // 正确次数

  DateTime? lastReviewAt; // 上次复习时间

  @Index()
  DateTime? nextReviewAt; // 下次复习时间

  bool isNew = true; // 是否未学

  bool isMastered = false; // 是否已掌握(认识度>=80)
}
```

- [x] **Step 2: 提交**

```bash
git add lib/data/models/word_progress.dart
git commit -m "feat: add WordProgress Isar data model"
```

---

### Task 5: 创建VocabLoader服务

**Files:**
- Create: `lib/data/services/vocab_loader.dart`

- [x] **Step 1: 创建JSON解析工具**

```dart
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:isar/isar.dart';
import '../models/word.dart';
import '../models/book.dart';
import '../models/word_progress.dart';

class VocabLoader {
  static const _mergedDir = 'assets/vocab_merged';

  /// 从原始JSON条目解析Word对象
  Word _parseWord(Map<String, dynamic> item) {
    final content = item['content']['word']['content'];
    final wordContent = item['content']['word'];

    return Word()
      ..wordId = wordContent['wordId'] ?? '${item["bookId"]}_${item["wordRank"]}'
      ..headWord = item['headWord']
      ..wordRank = item['wordRank']
      ..bookId = item['bookId']
      ..ukphone = content['ukphone']
      ..usphone = content['usphone']
      ..transJson = jsonEncode(content['trans'] ?? [])
      ..sentencesJson = jsonEncode(content['sentence']?['sentences'] ?? [])
      ..synoJson = content['syno'] != null ? jsonEncode(content['syno']) : null
      ..phraseJson = content['phrase'] != null ? jsonEncode(content['phrase']) : null
      ..relWordJson = content['relWord'] != null ? jsonEncode(content['relWord']) : null;
  }

  /// 从文件名推断词库显示名称
  String _getBookName(String bookId) {
    const nameMap = {
      'PEPXiaoXue3': '小学英语(PEP)三年级',
      'PEPXiaoXue4': '小学英语(PEP)四年级',
      'PEPXiaoXue5': '小学英语(PEP)五年级',
      'PEPXiaoXue6': '小学英语(PEP)六年级',
      'PEPChuZhong7': '初中英语(PEP)七年级',
      'PEPChuZhong8': '初中英语(PEP)八年级',
      'PEPChuZhong9': '初中英语(PEP)九年级',
      'ChuZhong': '初中英语(其他)',
      'WaiYanSheChuZhong': '初中英语(外研社)',
      'PEPGaoZhong': '高中英语(PEP)',
      'BeiShiGaoZhong': '高中英语(北师大)',
      'GaoZhong': '高中英语(其他)',
      'CET4': 'CET-4 核心词汇',
      'CET6': 'CET-6 核心词汇',
      'KaoYan': '考研英语词汇',
      'Level4': '专业四级词汇',
      'Level8': '专业八级词汇',
      'IELTS': '雅思核心词汇',
      'TOEFL': '托福核心词汇',
      'GRE': 'GRE 核心词汇',
      'GMAT': 'GMAT 核心词汇',
      'SAT': 'SAT 核心词汇',
      'BEC': 'BEC 商务英语',
    };
    return nameMap[bookId] ?? bookId;
  }

  /// 从文件名推断词库分类
  String _getBookCategory(String bookId) {
    if (bookId.startsWith('PEP') || bookId == 'ChuZhong' ||
        bookId == 'WaiYanSheChuZhong' || bookId == 'GaoZhong' ||
        bookId == 'BeiShiGaoZhong') {
      return '基础教育';
    }
    if (['CET4', 'CET6', 'KaoYan', 'Level4', 'Level8'].contains(bookId)) {
      return '考试词汇';
    }
    if (['IELTS', 'TOEFL', 'GRE', 'GMAT', 'SAT'].contains(bookId)) {
      return '出国留学';
    }
    if (bookId == 'BEC') {
      return '商务英语';
    }
    return '其他';
  }

  /// 如果数据库为空，从assets加载词库
  Future<void> loadIfEmpty(Isar isar) async {
    final wordCount = await isar.words.count();
    if (wordCount > 0) return; // 已导入，跳过

    // 获取所有合并后的词库文件
    final manifest = await AssetManifest.loadFromAssetBundle();
    final assets = manifest
        .listAssets()
        .where((a) => a.startsWith(_mergedDir) && a.endsWith('.json'))
        .where((a) => !a.contains('_books_index'))
        .toList();

    for (final assetPath in assets) {
      final bookId = assetPath.split('/').last.replaceAll('.json', '');
      final jsonStr = await rootBundle.loadString(assetPath);
      final List<dynamic> wordList = json.decode(jsonStr);

      // 解析单词
      final words = wordList.map((item) => _parseWord(item as Map<String, dynamic>)).toList();

      // 创建Book记录
      final book = Book()
        ..bookId = bookId
        ..name = _getBookName(bookId)
        ..category = _getBookCategory(bookId)
        ..totalWords = words.length;

      // 批量写入Isar
      await isar.writeTxn(() async {
        await isar.books.put(book);
        await isar.words.putAll(words);

        // 初始化WordProgress
        final progressList = words.map((w) => WordProgress()
          ..wordId = w.wordId
          ..bookId = w.bookId
          ..isNew = true
        ).toList();
        await isar.wordProgress.putAll(progressList);
      });

      print('Loaded ${words.length} words from $bookId');
    }
  }
}
```

- [x] **Step 2: 提交**

```bash
git add lib/data/services/vocab_loader.dart
git commit -m "feat: add VocabLoader service for importing vocab to Isar"
```

---

### Task 6: 更新pubspec.yaml注册assets

**Files:**
- Modify: `pubspec.yaml`

- [x] **Step 1: 创建pubspec.yaml**

```yaml
name: daily_english_app
description: A daily English learning app with SRS-based vocabulary review.

publish_to: 'none'

version: 1.0.0+1

environment:
  sdk: '>=3.0.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  isar: ^3.1.0
  isar_flutter_libs: ^3.1.0
  get: ^4.6.6

dev_dependencies:
  flutter_test:
    sdk: flutter
  isar_generator: ^3.1.0
  build_runner: ^2.4.0

flutter:
  uses-material-design: true

  assets:
    - assets/vocab_merged/
```

- [x] **Step 2: 提交**

```bash
git add pubspec.yaml
git commit -m "chore: add pubspec.yaml with Isar, GetX, and vocab_merged assets"
```

---

### Task 7: 验证完整流程

- [x] **Step 1: 运行代码生成**

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

Expected: 生成 `*.g.dart` 文件

- [x] **Step 2: 创建最小化main.dart测试导入**

```dart
import 'package:flutter/material.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'data/models/word.dart';
import 'data/models/book.dart';
import 'data/models/word_progress.dart';
import 'data/services/vocab_loader.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final dir = await getApplicationDocumentsDirectory();
  final isar = await Isar.open(
    [WordSchema, BookSchema, WordProgressSchema],
    directory: dir.path,
  );

  // 加载词库
  await VocabLoader().loadIfEmpty(isar);

  // 验证
  final bookCount = await isar.books.count();
  final wordCount = await isar.words.count();
  print('Books: $bookCount, Words: $wordCount');

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Vocab Import Test')),
        body: const Center(child: Text('Check console for import results')),
      ),
    );
  }
}
```

- [x] **Step 3: 提交**

```bash
git add lib/main.dart
git commit -m "test: add minimal main.dart to verify vocab import flow"
```

---

## Self-Review Checklist

1. **Spec coverage:**
   - ✅ Python脚本合并去重 (Task 1)
   - ✅ bookId刷新 (Task 1 Step reassign_book_id)
   - ✅ Word数据模型 (Task 2)
   - ✅ Book数据模型 (Task 3)
   - ✅ WordProgress数据模型 (Task 4)
   - ✅ VocabLoader导入服务 (Task 5)
   - ✅ pubspec.yaml配置 (Task 6)
   - ✅ 端到端验证 (Task 7)

2. **Placeholder scan:** 无TBD/TODO，所有步骤包含完整代码

3. **Type consistency:** Word/Book/WordProgress字段名与VocabLoader中使用一致
