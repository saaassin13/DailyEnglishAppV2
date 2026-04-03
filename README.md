# Daily English App

基于间隔重复（SRS）的英语词汇学习 App，覆盖小学到 GRE/SAT 共 22 本词库。

## Tech Stack

| Layer | Choice |
|-------|--------|
| Framework | Flutter 3.x (Dart >=3.0.0) |
| State Management / DI / Routing | GetX |
| Local Database | Isar (NoSQL) |
| Audio | just_audio + audio_session (有道 TTS API) |
| Font | Google Fonts — Plus Jakarta Sans |

## Features

- **学习**: 闪卡自评（认识/模糊/不认识）→ 错词四选一测验 → 完成撒花动画
- **复习**: SRS 调度到期单词，同闪卡+测验流程，中途退出保存进度
- **词库**: 22 本词库按类别分组，单词列表支持搜索/筛选/排序/分页/收藏
- **统计**: 周/月视图，柱状图+折线图，掌握率分布，学习天数
- **发音**: 有道词典 TTS，支持美音/英音，不打断后台音乐
- **备份**: JSON 流式导出/导入全部学习数据
- **设置**: 每日学习数量、学习顺序（顺序/随机）

## Directory Structure

```
lib/
├── app.dart                          # GetMaterialApp, 路由定义
├── main.dart                         # 入口, Isar 初始化, DI 注册, 词库加载
├── bindings/                         # GetX Bindings (按功能模块)
├── core/
│   ├── constants/                    # 颜色, 中文字符串
│   ├── srs/srs_engine.dart           # SRS 算法核心
│   ├── theme/app_theme.dart          # Material 3 主题
│   └── utils/                        # 日期, JSON 解析, 文本清理
├── data/
│   ├── models/                       # Isar Collection: Word, WordProgress, Book, StudyRecord
│   ├── repositories/                 # 封装 Isar 查询
│   └── services/                     # 音频, 备份, 词库设置, 计时, 数据加载
└── presentation/
    ├── pages/
    │   ├── home/                     # 首页仪表盘
    │   ├── learn/                    # 学习流程 + 闪卡/测验组件
    │   ├── review/                   # 复习流程
    │   ├── vocabulary/               # 词库浏览, 单词列表, 单词详情
    │   ├── statistics/               # 统计图表
    │   ├── study/                    # 学习/复习共享 UI
    │   └── profile/                  # 设置, 学习概览
    └── widgets/                      # 公共组件 (卡片, 导航, 进度条)

assets/vocab_merged/                  # 22 本合并后的词库 JSON
scripts/
├── clear_app_data.sh                 # adb 清除应用数据
└── merge_vocab.py                    # 原始 JSON → 合并词库
docs/superpowers/
├── specs/                            # 功能设计文档
└── plans/                            # 实现计划
```

## Key Architecture Decisions

- **StudyRecord 双写**: `bookId = ''` 为全局记录（统计/连续天数），`bookId = 'xxx'` 为单本记录（首页今日计划），每次学习/复习同时写入两者
- **StudyPage 共享**: 学习和复用同一套 UI (`study_page.dart`)，通过 Controller 注入不同逻辑
- **SRS 熟悉度**: 0-100 分，不认识 -30 / 模糊 +5 / 认识 +20，≥80 为已掌握，复习间隔 1h → 15d
- **Android 音频焦点**: `gainTransientMayDuck` 降低其他应用音量而不暂停，播放完毕必须调用 `abandonAudioFocus()` 恢复音量

## Quick Start

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # 首次或修改 Model 后
flutter run
```

```bash
./scripts/clear_app_data.sh          # 清除模拟器数据（调试用）
flutter analyze                      # 静态分析
```

Android permissions: `INTERNET`（发音）, `MANAGE_EXTERNAL_STORAGE`（备份导入导出）。
