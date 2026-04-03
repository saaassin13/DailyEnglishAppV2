# UI 优化建议

## 设计方向
当前设计：干净、功能性的 Material Design，但缺乏品牌感和视觉个性。
优化方向：保持简洁的基础上，增加动效、字体个性和交互反馈。

---

## 分批执行计划

### 第一批：交互体验（优先级最高）
先做交互反馈，再做视觉美化。

#### 1. 闪卡翻转动画
当前闪卡切换是瞬时的，缺乏物理感。

**方案：**
- 使用 `AnimatedSwitcher` + `Transform` 实现 3D 翻转
- 翻转时有轻微的阴影变化，增强立体感

**修改文件：**
- `lib/presentation/pages/learn/widgets/flashcard_widget.dart`

**效果：** 核心学习体验提升，翻转有物理感

---

#### 2. 卡片 Press 反馈
所有卡片按下时缺乏触觉反馈。

**方案：**
- 使用 `AnimatedScale` 实现按下时的缩放效果（scale: 0.97）
- 配合 `GestureDetector` 的 `onTapDown`/`onTapUp`

**修改文件：**
- `lib/presentation/pages/home/home_page.dart` — 计划卡片
- `lib/presentation/pages/vocabulary/word_list_page.dart` — 单词列表项

**效果：** 交互更自然，有触感

---

#### 3. 底部导航栏指示器
当前只是颜色变化，缺乏过渡感。

**方案：**
- 添加滑动的圆点指示器或胶囊背景
- 切换时有过渡动画（`AnimatedPositioned`）

**修改文件：**
- `lib/presentation/widgets/bottom_nav.dart`

**效果：** 导航切换更流畅，视觉引导更清晰

---

### 第二批：视觉提升

#### 4. 引入自定义字体
当前使用系统默认字体，缺乏品牌感。

**方案：**
- 标题/数字：**DM Sans** 或 **Plus Jakarta Sans** — 几何感强，适合数据展示
- 中文正文：**Noto Sans SC** — 中文显示优秀，免费

**修改文件：**
- `lib/core/theme/app_theme.dart` — 添加 `fontFamily`
- `pubspec.yaml` — 添加字体依赖

**效果：** 全局生效，字体更精致，品牌感提升

**注意：** 中文字体文件较大，会增加包体积

---

#### 5. 首页 Header 微动效
当前首页数据是静态加载，缺乏活力。

**方案：**
- 数字从 0 滚动到实际值（`TweenAnimationBuilder`）
- 连续天数加火焰图标动态效果（轻微跳动或发光）

**修改文件：**
- `lib/presentation/pages/home/home_page.dart`

**效果：** 首页更有活力，数据展示更生动

---

#### 6. 完成页面 Confetti 效果
学习/复习完成后缺乏成就感。

**方案：**
- 使用 `confetti` 包或自定义粒子动画
- 完成页面顶部撒花，持续 2-3 秒后消失

**修改文件：**
- `lib/presentation/pages/study/study_page.dart` — 完成页面

**依赖：** `pubspec.yaml` 添加 `confetti: ^0.7.0`

**效果：** 增加学习成就感

---

### 第三批：细节打磨

#### 7. 统计页面图表优化
当前图表较为基础。

**方案：**
- 柱状图加渐变色填充
- 折线图加面积填充（area chart）
- 数字卡片加小的 trend 箭头（↑↓）

**修改文件：**
- `lib/presentation/pages/statistics/statistics_page.dart`

**效果：** 数据可视化更专业

---

#### 8. 单词列表滑动动效
列表项加载时生硬。

**方案：**
- 列表项进入视口时加淡入 + 上移动画
- 使用 `AnimatedOpacity` + `AnimatedSlide` 或 `flutter_staggered_animations`

**修改文件：**
- `lib/presentation/pages/vocabulary/word_list_page.dart`

**效果：** 列表加载更流畅

---

#### 9. 收藏星标动画
点击收藏时缺乏反馈。

**方案：**
- 星星加缩放弹跳动画（`AnimatedScale`）
- 收藏时星星有短暂的放大效果

**修改文件：**
- `lib/presentation/pages/learn/widgets/flashcard_widget.dart`
- `lib/presentation/pages/vocabulary/word_list_page.dart`

**效果：** 收藏操作更有反馈感

---

#### 10. 深色模式
当前只有浅色主题。

**方案：**
- 在 `app_theme.dart` 添加 dark theme
- 颜色反转 + 降低对比度
- 通过 SharedPreferences 记住用户选择

**修改文件：**
- `lib/core/theme/app_theme.dart` — 添加 dark theme
- `lib/presentation/pages/profile/profile_page.dart` — 添加主题切换

**效果：** 夜间学习更舒适
