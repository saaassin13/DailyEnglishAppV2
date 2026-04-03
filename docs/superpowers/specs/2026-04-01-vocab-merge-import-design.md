# 词库合并/去重/导入设计文档

## 1. 概述

将 `assets/json-full/` 下86个原始JSON词库文件，经过合并、去重、bookId刷新后，生成精简的合并词库文件，供Flutter App在首次启动时导入Isar数据库。

## 2. 数据分析结果

### 2.1 原始文件结构
- 路径: `assets/json-full/`
- 文件数: 86个JSON文件
- 命名规则: `{BookName}_{N}.json`，如 `CET4_1.json`、`CET4_2.json`
- 乱序版本: `{BookName}luan_{N}.json`，内容与非乱序版完全相同，仅顺序不同

### 2.2 关键发现
- **乱序版本(luan)**: 与非乱序版100%重复，需丢弃
- **分册文件(如CET4_1/2/3)**: 存在交叉重复单词(如CET4_1与CET4_2有711个重叠)
- **不同年级/学段**: 单词基本不重叠(如PEPChuZhong7与PEPChuZhong8仅重叠1个)

## 3. 处理流程

### 3.1 Python预处理脚本

**文件**: `scripts/merge_vocab.py`

**输入**: `assets/json-full/` 下所有JSON文件

**处理步骤**:

1. **分组** — 按基础名称分组(去掉 `_N` 后缀)，丢弃所有 `*luan*` 文件
2. **合并** — 同组内所有文件合并为一个列表
3. **去重** — 按 `headWord` 去重，保留数据更完整的条目(trans内容更多或sentences更多)
4. **刷新bookId** — 所有条目的 `bookId` 改为基础名称(如 `CET4_1`, `CET4_2` → `CET4`)
5. **重排wordRank** — 按字母排序后重新编号(1, 2, 3, ...)
6. **输出** — 每个基础名称生成一个合并后的JSON文件到 `assets/vocab_merged/`

### 3.2 词库分组映射

| 基础名称 | 显示名称 | 分类 | 预估词数 |
|---------|---------|------|---------|
| PEPXiaoXue3 | 小学英语(PEP)三年级 | 基础教育 | ~130 |
| PEPXiaoXue4 | 小学英语(PEP)四年级 | 基础教育 | ~160 |
| PEPXiaoXue5 | 小学英语(PEP)五年级 | 基础教育 | ~260 |
| PEPXiaoXue6 | 小学英语(PEP)六年级 | 基础教育 | ~230 |
| PEPChuZhong7 | 初中英语(PEP)七年级 | 基础教育 | ~880 |
| PEPChuZhong8 | 初中英语(PEP)八年级 | 基础教育 | ~780 |
| PEPChuZhong9 | 初中英语(PEP)九年级 | 基础教育 | ~470 |
| ChuZhong | 初中英语(其他) | 基础教育 | ~3500 |
| WaiYanSheChuZhong | 初中英语(外研社) | 基础教育 | ~1800 |
| PEPGaoZhong | 高中英语(PEP) | 基础教育 | ~3200 |
| BeiShiGaoZhong | 高中英语(北师大) | 基础教育 | ~3000 |
| GaoZhong | 高中英语(其他) | 基础教育 | ~3600 |
| CET4 | CET-4 核心词汇 | 考试词汇 | ~4500 |
| CET6 | CET-6 核心词汇 | 考试词汇 | ~6000 |
| KaoYan | 考研英语词汇 | 考试词汇 | ~5500 |
| Level4 | 专业四级词汇 | 考试词汇 | ~4000 |
| Level8 | 专业八级词汇 | 考试词汇 | ~8000 |
| IELTS | 雅思核心词汇 | 出国留学 | ~5600 |
| TOEFL | 托福核心词汇 | 出国留学 | ~7500 |
| GRE | GRE 核心词汇 | 出国留学 | ~8600 |
| GMAT | GMAT 核心词汇 | 出国留学 | ~5000 |
| SAT | SAT 核心词汇 | 出国留学 | ~6300 |
| BEC | BEC 商务英语 | 商务英语 | ~5200 |

### 3.3 去重规则

同一 `headWord` 出现多次时(来自不同分册):
1. 比较 `transJson` 长度，保留释义更丰富的条目
2. 若释义长度相同，比较 `sentencesJson` 长度，保留例句更多的条目
3. 若仍相同，保留原始 `wordRank` 更小的条目(更基础/常用)

### 3.4 输出文件命名

`assets/vocab_merged/{baseName}.json`

例如:
- `assets/vocab_merged/CET4.json`
- `assets/vocab_merged/PEPChuZhong7.json`
- `assets/vocab_merged/IELTS.json`

每个文件格式与原始JSON一致(数组 of word entries)，只是 bookId 已统一、wordRank 已重排、重复词已去重。

## 4. Dart导入层

### 4.1 VocabLoader 服务

**文件**: `lib/data/services/vocab_loader.dart`

**职责**: 将合并后的JSON词库导入Isar数据库

**流程**:
1. 检查Isar中是否已有数据(有则跳过，一次性导入)
2. 读取 `assets/vocab_merged/` 下所有JSON文件
3. 解析为 Word 模型对象
4. 创建 Book 记录(含词数统计)
5. 批量写入Isar
6. 为所有单词初始化 WordProgress(默认 `isNew = true`)

**关键代码逻辑**:
```dart
class VocabLoader {
  static const mergedDir = 'assets/vocab_merged';

  Future<void> loadIfEmpty(Isar isar) async {
    final wordCount = await isar.words.count();
    if (wordCount > 0) return; // 已导入，跳过

    final manifest = await AssetManifest.loadFromAssetBundle();
    final assets = manifest.listAssets().where((a) => a.startsWith(mergedDir));

    for (final assetPath in assets) {
      final jsonStr = await rootBundle.loadString(assetPath);
      final List<dynamic> wordList = json.decode(jsonStr);

      // 解析单词
      final words = wordList.map((item) => _parseWord(item)).toList();

      // 创建Book记录
      final book = _createBook(words);

      // 写入Isar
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
    }
  }
}
```

### 4.2 启动集成

在 `main.dart` 或 `app.dart` 中，Isar数据库初始化后调用:
```dart
await VocabLoader.instance.loadIfEmpty(isar);
```

## 5. pubspec.yaml 配置

```yaml
flutter:
  assets:
    - assets/vocab_merged/
```

注册整个目录，自动包含所有合并后的JSON文件。

## 6. 文件变更清单

| 操作 | 文件路径 |
|------|---------|
| 新建 | `scripts/merge_vocab.py` |
| 新建 | `assets/vocab_merged/*.json` (23个合并文件) |
| 新建 | `lib/data/services/vocab_loader.dart` |
| 修改 | `pubspec.yaml` (添加assets路径) |
| 修改 | `lib/main.dart` 或 `lib/app.dart` (启动时调用loader) |
