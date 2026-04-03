import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import 'review_controller.dart';
import '../study/study_page.dart';

class ReviewPage extends GetView<ReviewController> {
  const ReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StudyPage(
      controller: controller,
      config: StudyPageConfig(
        titlePrefix: '复习',
        completionTitle: '复习完成！',
        completionMessage: '今天的复习任务已完成',
        wordLabel: '复习单词',
        completionExtraStats: () => [
          _buildStatRow('掌握', '${controller.correctCount.value} 个'),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 14, color: AppColors.textSecondary)),
          Text(value,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
