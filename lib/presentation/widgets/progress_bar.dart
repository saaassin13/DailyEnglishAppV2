import 'package:flutter/material.dart';

class AppProgressBar extends StatelessWidget {
  final double progress;
  final Color color;
  final double height;
  final BorderRadius? borderRadius;

  const AppProgressBar({
    super.key,
    required this.progress,
    required this.color,
    this.height = 6,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: borderRadius ?? BorderRadius.circular(height / 2),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: progress.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            color: color,
            borderRadius: borderRadius ?? BorderRadius.circular(height / 2),
          ),
        ),
      ),
    );
  }
}
