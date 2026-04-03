import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_helper.dart';
import 'statistics_controller.dart';

class StatisticsPage extends GetView<StatisticsController> {
  const StatisticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('学习统计'),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildPeriodTabs(),
            _buildOverview(),
            _buildTrendChart(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Obx(() => Container(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                _buildPeriodTab('过去7天', StatsPeriod.weekly),
                _buildPeriodTab('过去30天', StatsPeriod.monthly),
              ],
            ),
          )),
    );
  }

  Widget _buildPeriodTab(String label, StatsPeriod period) {
    final isActive = controller.currentPeriod.value == period;
    return Expanded(
      child: GestureDetector(
        onTap: () => controller.setPeriod(period),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: isActive ? Colors.white : AppColors.textSecondary,
              fontWeight: isActive ? FontWeight.w500 : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverview() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Obx(() => Text(
                '${_getPeriodLabel()}概览',
                style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textHint,
                    fontWeight: FontWeight.w500),
              )),
          const SizedBox(height: 10),
          Obx(() => GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.4,
                children: [
                  _buildOverviewCard(
                      '${controller.newWordsCount.value}', '新学单词'),
                  _buildOverviewCard(
                      '${controller.reviewedCount.value}', '复习单词'),
                  _buildOverviewCard(
                      '${(controller.accuracy.value * 100).toInt()}%',
                      '平均正确率'),
                  _buildOverviewCard(
                      DateHelper.formatDuration(controller.totalDuration.value),
                      '总学习时长'),
                ],
              )),
        ],
      ),
    );
  }

  Widget _buildOverviewCard(String value, String label) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
        ],
      ),
    );
  }

  Widget _buildTrendChart() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05), blurRadius: 10)
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('学习趋势',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    _legendDot(AppColors.primary, '新学'),
                    const SizedBox(width: 12),
                    _legendDot(AppColors.warning, '复习'),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () {
                        final newType =
                            controller.chartType.value == ChartType.bar
                                ? ChartType.line
                                : ChartType.bar;
                        controller.setChartType(newType);
                      },
                      child: Obx(() => Icon(
                            controller.chartType.value == ChartType.bar
                                ? Icons.show_chart_rounded
                                : Icons.bar_chart_rounded,
                            size: 20,
                            color: AppColors.textSecondary,
                          )),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Obx(() => controller.chartType.value == ChartType.bar
                ? _buildBarChart()
                : _buildLineChart()),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart() {
    final days = controller.trendNewWords.length;
    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(days, (index) {
          final newW = index < controller.trendNewWords.length
              ? controller.trendNewWords[index]
              : 0;
          final reviewed = index < controller.trendReviewed.length
              ? controller.trendReviewed[index]
              : 0;
          final label = index < controller.trendLabels.length
              ? controller.trendLabels[index]
              : '';

          final maxVal = [
            ...controller.trendNewWords,
            ...controller.trendReviewed
          ].fold(1, (max, v) => v > max ? v : max);

          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FittedBox(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        width: 6,
                        height: (newW / maxVal * 100).clamp(4, 100).toDouble(),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF64B5F6), AppColors.primary],
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Container(
                        width: 6,
                        height: (reviewed / maxVal * 100).clamp(4, 100).toDouble(),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFFD54F), AppColors.warning],
                          ),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                if (label.isNotEmpty)
                  Text(label,
                      style: const TextStyle(fontSize: 9, color: AppColors.textHint)),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildLineChart() {
    final days = controller.trendNewWords.length;
    if (days == 0) return const SizedBox(height: 120);

    final maxVal = [
      ...controller.trendNewWords,
      ...controller.trendReviewed
    ].fold(1, (max, v) => v > max ? v : max);

    return SizedBox(
      height: 120,
      child: CustomPaint(
        painter: _LineChartPainter(
          newWords: controller.trendNewWords,
          reviewed: controller.trendReviewed,
          labels: controller.trendLabels,
          maxValue: maxVal.toDouble(),
          primaryColor: AppColors.primary,
          warningColor: AppColors.warning,
        ),
        child: Container(),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
      ],
    );
  }

  String _getPeriodLabel() {
    switch (controller.currentPeriod.value) {
      case StatsPeriod.weekly:
        return '过去7天';
      case StatsPeriod.monthly:
        return '过去30天';
    }
  }
}

// 折线图绘制器
class _LineChartPainter extends CustomPainter {
  final List<int> newWords;
  final List<int> reviewed;
  final List<String> labels;
  final double maxValue;
  final Color primaryColor;
  final Color warningColor;

  _LineChartPainter({
    required this.newWords,
    required this.reviewed,
    required this.labels,
    required this.maxValue,
    required this.primaryColor,
    required this.warningColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (newWords.isEmpty) return;

    final paint = Paint()
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()
      ..style = PaintingStyle.fill;

    final width = size.width;
    final height = size.height - 20;
    final stepX = width / (newWords.length - 1).clamp(1, 999);

    // 绘制新学折线
    paint.color = primaryColor;
    dotPaint.color = primaryColor;
    _drawLine(canvas, newWords, stepX, height, paint, dotPaint);

    // 绘制复习折线
    paint.color = warningColor;
    dotPaint.color = warningColor;
    _drawLine(canvas, reviewed, stepX, height, paint, dotPaint);

    // 绘制标签
    final labelStyle = TextStyle(fontSize: 9, color: Colors.grey[600]);
    for (int i = 0; i < labels.length; i++) {
      if (labels[i].isEmpty) continue;
      final x = i * stepX;
      final tp = TextPainter(
        text: TextSpan(text: labels[i], style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, height + 4));
    }
  }

  void _drawLine(Canvas canvas, List<int> data, double stepX, double height,
      Paint paint, Paint dotPaint) {
    if (data.isEmpty) return;

    final linePath = Path();
    final areaPath = Path();

    for (int i = 0; i < data.length; i++) {
      final x = i * stepX;
      final y = height - (data[i] / maxValue * height);

      if (i == 0) {
        linePath.moveTo(x, y);
        areaPath.moveTo(x, height);
        areaPath.lineTo(x, y);
      } else {
        linePath.lineTo(x, y);
        areaPath.lineTo(x, y);
      }
    }

    // Close area path
    areaPath.lineTo((data.length - 1) * stepX, height);
    areaPath.close();

    // Draw area fill
    final areaPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = paint.color.withOpacity(0.1);
    canvas.drawPath(areaPath, areaPaint);

    // Draw line
    canvas.drawPath(linePath, paint);

    // Draw dots
    for (int i = 0; i < data.length; i++) {
      final x = i * stepX;
      final y = height - (data[i] / maxValue * height);
      canvas.drawCircle(Offset(x, y), 3, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
