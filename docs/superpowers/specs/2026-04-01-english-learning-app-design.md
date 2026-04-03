# Daily English 每日英语学习 App 设计文档

## 1. 项目概述

### 1.1 产品定位
一款面向中级英语学习者的跨平台移动端App，核心功能为单词学习与间隔重复复习，借鉴墨墨背单词的设计风格和交互理念。

### 1.2 技术栈
- **框架**: Flutter
- **数据库**: Isar (NoSQL，高性能，支持全文搜索)
- **状态管理**: GetX
- **SRS算法**: 类墨墨算法(基于认识度的动态间隔重复)

### 1.3 目标用户
有一定英语基础的中级学习者，通过日常积累提升词汇量。

## 2. 数据模型

### 2.1 词库数据结构
内置JSON词库，App首次启动时自动加载到Isar数据库。

原始JSON格式(来自 `assets/sample_json_full.json`):
```json
{
  "wordRank": 18,
  "headWord": "talk",
  "content": {
    "word": {
      "wordHead": "talk",
      "wordId": "PEPChuZhong7_2_18",
      "content": {
        "sentence": {
          "sentences": [
            { "sContent": "...", "sCn": "..." }
          ],
          "desc": "例句"
        },
        "usphone": "tɔk",
        "ukphone": "tɔːk",
        "trans": [
          {
            "tranCn": "说话；谈话",
            "descOther": "英释",
            "pos": "v",
            "descCn": "中释",
            "tranOther": "to say things to someone..."
          }
        ],
        "syno": { "synos": [...], "desc": "同近" },
        "phrase": { "phrases": [...], "desc": "短语" },
        "relWord": { "desc": "同根", "rels": [...] }
      }
    }
  },
  "bookId": "PEPChuZhong7_2"
}
```

### 2.2 Isar数据模型

#### Word (单词)
```dart
@collection
class Word {
  Id id = Isar.autoIncrement;
  late String wordId;        // 原始wordId
  late String headWord;      // 单词
  late int wordRank;         // 排序
  late String bookId;        // 所属词库ID
  String? ukphone;           // 英式音标
  String? usphone;           // 美式音标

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

#### WordProgress (学习进度)
```dart
@collection
class WordProgress {
  Id id = Isar.autoIncrement;

  @Index()
  late String wordId;        // 关联Word.wordId

  @Index()
  late String bookId;        // 所属词库

  int familiarity = 0;       // 认识度 0-100
  int reviewCount = 0;       // 复习次数
  int correctCount = 0;      // 正确次数

  DateTime? lastReviewAt;    // 上次复习时间
  DateTime? nextReviewAt;    // 下次复习时间

  bool isNew = true;         // 是否未学
  bool isMastered = false;   // 是否已掌握(认识度>=80)
}
```

#### Book (词库)
```dart
@collection
class Book {
  Id id = Isar.autoIncrement;

  late String bookId;        // 如 "PEPChuZhong7_2"
  late String name;          // 如 "初中英语(PEP)"
  late String category;      // 如 "基础教育", "考试词汇", "出国留学"
  late int totalWords;       // 总词数
  String? description;       // 描述
  int sortOrder = 0;         // 排序
}
```

#### StudyRecord (学习记录)
```dart
@collection
class StudyRecord {
  Id id = Isar.autoIncrement;

  @Index()
  late DateTime date;        // 日期(精确到天)

  int newWordsLearned = 0;   // 新学单词数
  int wordsReviewed = 0;     // 复习单词数
  int correctCount = 0;      // 正确次数
  int totalCount = 0;        // 总答题次数
  int studySeconds = 0;      // 学习时长(秒)
}
```

## 3. 页面设计

### 3.1 首页 (Home)
**文件**: `docs/mockups/home-final.html`

布局(从上到下):
1. **顶部Header** — 渐变蓝色背景，显示"今日学习"标题和三个统计(已学单词、连续天数、正确率)
2. **今日计划** — 两个独立卡片：
   - 新词学习进度(进度条 + 数量 x/20 + "继续学习"按钮)
   - 复习巩固进度(进度条 + 数量 x/45 + "继续复习"按钮)
3. **当前词库** — 显示正在学习的词库名称和进度，"切换词库"入口
4. **快捷操作** — 词库浏览、学习统计两个入口

### 3.2 词库管理 (Vocabulary)
**文件**: `docs/mockups/vocab-categories.html` + `docs/mockups/vocabulary-final.html`

**词库分类列表页**:
- 按分类展示词库卡片(基础教育/考试词汇/出国留学)
- 每个卡片显示：图标、名称、描述、总词数、已学进度
- 当前学习中的词库有"正在学习"标签
- 紧凑列表样式，卡片不宜过大

**单词列表页**(点击词库进入):
- 按字母分组(A, B, C...)
- 每行显示：单词、音标、释义、状态圆点、发音按钮
- 顶部搜索框 + 状态筛选Tab(全部/未学/学习中/已掌握)
- 排序方式：字母/学习时间/认识度
- 右侧字母索引快速跳转
- 点击单词进入详情页

**单词详情页**:
- 完整释义(中英双语)
- 例句(中英文对照)
- 同近义词、同根词、短语搭配
- 发音按钮(美音/英音)
- 学习状态和认识度显示

### 3.3 学习 (Learn)
**文件**: `docs/mockups/flashcard-final.html` + `docs/mockups/learn-flow.html`

**闪卡模式**:
- **未翻开**: 单词+音标+词性居中显示，底部提示"点击查看释义"
- **已翻开**: 单词缩小到顶部，下方展开紧凑布局显示完整信息(释义、例句、近义词、短语)
- 底部三按钮：不认识(❌)、模糊(❓)、认识(✅)
- 顶部显示进度(x/20)、发音按钮、收藏按钮

**选择题模式**:
- 顶部显示单词+音标+词性
- 4个选项(同词性的其他释义)
- 选对显示绿色，选错显示红色+正确答案
- "下一个"按钮继续

**学习完成页**:
- 完成图标 + 祝贺语
- 统计：新学单词数、正确率、连续天数
- "去看看复习"和"返回首页"按钮

**学习流程**:
1. 闪卡模式学习所有新词(认识/模糊/不认识)
2. 对"不认识"和"模糊"的单词进行选择题强化
3. 完成后进入SRS复习队列

### 3.4 复习 (Review)
**文件**: 同闪卡模式UI，交互逻辑不同

- 使用与闪卡相同的界面
- 复习时的判断影响SRS认识度：
  - 认识 → 认识度+20
  - 模糊 → 认识度+5
  - 不认识 → 认识度-30
- 认识度≥80视为"已掌握"

### 3.5 学习统计 (Statistics)
**文件**: `docs/mockups/statistics.html`

- **日/周/月切换** — 顶部Tab切换时间范围
- **概览卡片** — 2x2网格：新学单词数、复习单词数、正确率、日均时长，含周对比
- **学习趋势图** — 柱状图(新学+复习)，7天/4周/30天
- **学习日历** — GitHub风格热力图，颜色深浅表示学习量
- **掌握度分布** — 彩色条形图：未学(蓝)/学习中(橙)/已掌握(绿)
- **连续天数** — 大数字展示当前连续天数和最长记录

## 4. SRS算法设计 (类墨墨)

### 4.1 核心逻辑
每个单词维护一个`familiarity`(认识度，0-100)值。

**认识度变化规则**:
| 操作 | 认识度变化 |
|------|-----------|
| 认识 | +20 |
| 模糊 | +5 |
| 不认识 | -30 (下限为0) |

**复习间隔计算**:
```
认识度 < 20: 间隔 = 1天
认识度 20-39: 间隔 = 2天
认识度 40-59: 间隔 = 4天
认识度 60-79: 间隔 = 7天
认识度 >= 80: 间隔 = 15天 (已掌握)
```

**状态判定**:
- `isNew = true`: 从未学习
- `isNew = false, isMastered = false`: 学习中
- `isMastered = true`: 已掌握(认识度>=80)

### 4.2 每日调度
每天启动时，系统计算：
1. 需要复习的单词：`nextReviewAt <= 今天` 的所有单词
2. 需要学习的新词：从未学单词中按`wordRank`顺序取用户设定数量
3. 新学单词当天即安排首次复习

## 5. 词库分类

内置词库按以下分类组织:

| 分类 | 词库 | 词量 |
|------|------|------|
| 基础教育 | 小学英语(PEP) | ~600 |
| 基础教育 | 初中英语(PEP) | ~1,200 |
| 基础教育 | 高中英语(课标) | ~3,500 |
| 考试词汇 | CET-4 核心 | ~4,500 |
| 考试词汇 | CET-6 核心 | ~6,000 |
| 考试词汇 | 考研英语 | ~5,500 |
| 出国留学 | 雅思核心 | ~3,000 |
| 出国留学 | 托福核心 | ~4,000 |

用户选择一个词库进行学习，可在首页切换词库。

## 6. 项目目录结构

```
daily-english-app-v2/
├── lib/
│   ├── main.dart
│   ├── app.dart                          # GetMaterialApp配置、路由
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_colors.dart           # 颜色常量
│   │   │   └── app_strings.dart          # 字符串常量
│   │   ├── theme/
│   │   │   └── app_theme.dart            # 墨墨风格主题
│   │   ├── utils/
│   │   │   ├── date_helper.dart          # 日期工具
│   │   │   └── json_parser.dart          # JSON解析工具
│   │   └── srs/
│   │       └── srs_engine.dart           # SRS算法引擎
│   ├── data/
│   │   ├── models/
│   │   │   ├── word.dart                 # Word Isar模型
│   │   │   ├── word_progress.dart        # WordProgress Isar模型
│   │   │   ├── book.dart                 # Book Isar模型
│   │   │   └── study_record.dart         # StudyRecord Isar模型
│   │   ├── repositories/
│   │   │   ├── word_repository.dart      # 单词数据操作
│   │   │   ├── progress_repository.dart  # 学习进度数据操作
│   │   │   ├── book_repository.dart      # 词库数据操作
│   │   │   └── record_repository.dart    # 学习记录数据操作
│   │   └── services/
│   │       └── vocab_loader.dart         # 内置词库加载服务
│   ├── presentation/
│   │   ├── pages/
│   │   │   ├── home/
│   │   │   │   ├── home_page.dart
│   │   │   │   └── home_controller.dart
│   │   │   ├── learn/
│   │   │   │   ├── learn_page.dart       # 闪卡/选择题学习
│   │   │   │   ├── learn_controller.dart
│   │   │   │   └── widgets/
│   │   │   │       ├── flashcard_widget.dart
│   │   │   │       └── quiz_widget.dart
│   │   │   ├── review/
│   │   │   │   ├── review_page.dart
│   │   │   │   └── review_controller.dart
│   │   │   ├── vocabulary/
│   │   │   │   ├── book_list_page.dart   # 词库分类列表
│   │   │   │   ├── word_list_page.dart   # 单词列表
│   │   │   │   ├── word_detail_page.dart # 单词详情
│   │   │   │   └── vocabulary_controller.dart
│   │   │   ├── statistics/
│   │   │   │   ├── statistics_page.dart
│   │   │   │   └── statistics_controller.dart
│   │   │   └── settings/
│   │   │       ├── settings_page.dart
│   │   │       └── settings_controller.dart
│   │   └── widgets/
│   │       ├── progress_bar.dart         # 进度条组件
│   │       ├── word_card.dart            # 单词卡片组件
│   │       └── bottom_nav.dart           # 底部导航
│   └── bindings/
│       ├── home_binding.dart
│       ├── learn_binding.dart
│       ├── review_binding.dart
│       ├── vocabulary_binding.dart
│       ├── statistics_binding.dart
│       └── settings_binding.dart
├── assets/
│   └── sample_json_full.json             # 示例词库JSON
├── test/
└── pubspec.yaml
```

## 7. Mockup文件清单

| 页面 | 文件路径 |
|------|---------|
| 首页 | `docs/mockups/home-final.html` |
| 闪卡学习 | `docs/mockups/flashcard-final.html` |
| 选择题+完成页 | `docs/mockups/learn-flow.html` |
| 词库分类列表 | `docs/mockups/vocab-categories.html` |
| 单词列表+详情 | `docs/mockups/vocabulary-final.html` |
| 学习统计 | `docs/mockups/statistics.html` |
