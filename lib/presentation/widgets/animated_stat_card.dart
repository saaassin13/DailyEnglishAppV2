import 'package:flutter/material.dart';

class AnimatedStatCard extends StatefulWidget {
  final int targetValue;
  final String label;
  final String suffix;
  final double fontSize;
  final Color color;
  final Color backgroundColor;

  const AnimatedStatCard({
    super.key,
    required this.targetValue,
    required this.label,
    this.suffix = '',
    this.fontSize = 22,
    this.color = Colors.white,
    this.backgroundColor = Colors.transparent,
  });

  @override
  State<AnimatedStatCard> createState() => _AnimatedStatCardState();
}

class _AnimatedStatCardState extends State<AnimatedStatCard> {
  int _displayValue = 0;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() => _displayValue = widget.targetValue);
      }
    });
  }

  @override
  void didUpdateWidget(covariant AnimatedStatCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetValue != widget.targetValue) {
      setState(() => _displayValue = widget.targetValue);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: _displayValue),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) {
              return Text(
                '$value${widget.suffix}',
                style: TextStyle(
                  fontSize: widget.fontSize,
                  fontWeight: FontWeight.w700,
                  color: widget.color,
                ),
              );
            },
          ),
          const SizedBox(height: 2),
          Text(widget.label,
              style: TextStyle(
                  fontSize: 11, color: widget.color.withOpacity(0.7))),
        ],
      ),
    );
  }
}
