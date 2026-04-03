import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../widgets/progress_bar.dart';
import '../../widgets/pressable_card.dart';
import '../../widgets/animated_stat_card.dart';
import 'home_controller.dart';

class HomePage extends GetView<HomeController> {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTodayPlan(),
                  _buildCurrentBook(),
                  _buildQuickActions(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Good morning',
                style: TextStyle(fontSize: 14, color: Colors.white70)),
            const SizedBox(height: 4),
            const Text('今日学习',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: Obx(() => AnimatedStatCard(
                  targetValue: controller.totalLearned.value,
                  label: '已学单词',
                  backgroundColor: Colors.white.withOpacity(0.15),
                ))),
                const SizedBox(width: 10),
                Expanded(child: Obx(() => AnimatedStatCard(
                  targetValue: controller.streakDays.value,
                  label: '连续天数',
                  backgroundColor: Colors.white.withOpacity(0.15),
                ))),
                const SizedBox(width: 10),
                Expanded(child: Obx(() => AnimatedStatCard(
                  targetValue: (controller.accuracy.value * 100).toInt(),
                  label: '正确率',
                  suffix: '%',
                  backgroundColor: Colors.white.withOpacity(0.15),
                ))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTodayPlan() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('今日计划',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildPlanCard(isLearn: true)),
              const SizedBox(width: 10),
              Expanded(child: _buildPlanCard(isLearn: false)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlanCard({required bool isLearn}) {
    final color = isLearn ? AppColors.primary : AppColors.warning;
    final title = isLearn ? '新词学习' : '复习巩固';
    final icon =
        isLearn ? Icons.school_rounded : Icons.refresh_rounded;
    final btnText = isLearn ? '继续学习' : '继续复习';
    final btnColor =
        isLearn ? const Color(0xFFE3F2FD) : const Color(0xFFFFF3E0);
    final btnTextColor =
        isLearn ? const Color(0xFF1565C0) : const Color(0xFFE65100);

    return PressableCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 4),
                Text(title,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
              Obx(() {
                if (isLearn) {
                  final done = controller.newWordsDone.value;
                  final total = controller.newWordsTotal.value;
                  return Text('$done/$total',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textHint));
                } else {
                  final total = controller.reviewTotal.value;
                  return Text('$total 个',
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textHint));
                }
              }),
            ],
          ),
          const SizedBox(height: 10),
          Obx(() {
            if (isLearn) {
              final progress = controller.newWordsProgress.value;
              return AppProgressBar(progress: progress, color: color);
            } else {
              controller.reviewTotal.value;
              return const SizedBox(height: 4);
            }
          }),
          const SizedBox(height: 8),
          Obx(() {
            if (isLearn) {
              final done = controller.newWordsDone.value;
              final total = controller.newWordsTotal.value;
              final remain = (total - done).clamp(0, total);
              final percent = total > 0 ? (done / total * 100).toInt() : 0;
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('剩余 $remain 个',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textHint)),
                  Text('$percent%',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textHint)),
                ],
              );
            } else {
              final total = controller.reviewTotal.value;
              return Text('待复习 $total 个',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textHint));
            }
          }),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed:
                  isLearn ? controller.navigateToLearn : controller.navigateToReview,
              style: ElevatedButton.styleFrom(
                backgroundColor: btnColor,
                foregroundColor: btnTextColor,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: Text(btnText,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentBook() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('当前词库',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2))
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('正在学习',
                        style: TextStyle(
                            fontSize: 13, color: AppColors.textHint)),
                    GestureDetector(
                      onTap: controller.navigateToBookList,
                      child: const Text('查看词库 →',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.primary)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Obx(() {
                  final book = controller.currentBook.value;
                  if (book == null) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(book.name,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                          '共 ${book.totalWords} 词 · 已学 ${controller.totalLearned} 词',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textHint)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _buildTag('总 ${book.totalWords}',
                              const Color(0xFFF5F5F5), AppColors.textSecondary),
                          const SizedBox(width: 8),
                          _buildTag(
                              '已学 ${controller.totalLearned.value}',
                              const Color(0xFFE8F5E9),
                              const Color(0xFF2E7D32)),
                          const SizedBox(width: 8),
                          _buildTag(
                              '剩余 ${book.totalWords - controller.totalLearned.value}',
                              const Color(0xFFE3F2FD),
                              const Color(0xFF1565C0)),
                        ],
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: TextStyle(fontSize: 11, color: fg)),
    );
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('快捷操作',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: PressableCard(
                  padding: const EdgeInsets.all(16),
                  onTap: controller.navigateToVocabulary,
                  child: Column(
                    children: [
                      const Icon(Icons.book_outlined, size: 24, color: AppColors.textPrimary),
                      const SizedBox(height: 8),
                      const Text('词库浏览',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      const Text('查看所有单词',
                          style: TextStyle(fontSize: 11, color: AppColors.textHint)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PressableCard(
                  padding: const EdgeInsets.all(16),
                  onTap: controller.navigateToStatistics,
                  child: Column(
                    children: [
                      const Icon(Icons.bar_chart_outlined, size: 24, color: AppColors.textPrimary),
                      const SizedBox(height: 8),
                      const Text('学习统计',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      const Text('查看学习报告',
                          style: TextStyle(fontSize: 11, color: AppColors.textHint)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
