import 'package:flutter/material.dart';
import 'dart:math';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/json_parser.dart';
import '../../../../data/models/word.dart';

class QuizWidget extends StatefulWidget {
  final Word word;
  final List<Word> allWords;
  final ValueChanged<bool> onAnswer;
  final VoidCallback? onViewDetail;
  final VoidCallback? onNext;
  final VoidCallback? onSpeak;

  const QuizWidget({
    super.key,
    required this.word,
    required this.allWords,
    required this.onAnswer,
    this.onViewDetail,
    this.onNext,
    this.onSpeak,
  });

  @override
  State<QuizWidget> createState() => _QuizWidgetState();
}

class _QuizWidgetState extends State<QuizWidget> {
  late List<String> _options;
  int? _selectedIndex;
  bool _answered = false;
  late int _correctIndex;

  @override
  void initState() {
    super.initState();
    _generateOptions();
  }

  @override
  void didUpdateWidget(covariant QuizWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.word.wordId != widget.word.wordId) {
      _selectedIndex = null;
      _answered = false;
      _generateOptions();
    }
  }

  void _generateOptions() {
    final correctAnswer = JsonParser.getFirstCn(widget.word.transJson);

    final pos = JsonParser.getFirstPos(widget.word.transJson);
    final otherWords = widget.allWords
        .where((w) => w.wordId != widget.word.wordId)
        .toList()
      ..shuffle(Random());

    final distractors = otherWords
        .take(5)
        .map((w) => JsonParser.getFirstCn(w.transJson))
        .where((s) => s.isNotEmpty && s != correctAnswer)
        .take(3)
        .toList();

    while (distractors.length < 3) {
      distractors.add('选项${distractors.length + 1}');
    }

    _options = [correctAnswer, ...distractors]..shuffle(Random());
    _correctIndex = _options.indexOf(correctAnswer);
  }

  void _selectOption(int index) {
    if (_answered) return;

    setState(() {
      _selectedIndex = index;
      _answered = true;
    });

    final isCorrect = index == _correctIndex;
    widget.onAnswer(isCorrect);

    // 答错了自动跳转到详情页
    if (!isCorrect && widget.onViewDetail != null) {
      Future.delayed(const Duration(milliseconds: 300), () {
        widget.onViewDetail!();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.05), blurRadius: 10)
              ],
            ),
            child: Column(
              children: [
                Text(
                  widget.word.headWord,
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (widget.word.ukphone != null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('/${widget.word.ukphone}/',
                          style: const TextStyle(
                              fontSize: 14, color: AppColors.textHint)),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: widget.onSpeak,
                        child: const Icon(Icons.volume_up_rounded,
                            size: 16, color: AppColors.primary),
                      ),
                    ],
                  ),
                const SizedBox(height: 4),
                Text(
                  JsonParser.getFirstPos(widget.word.transJson),
                  style: const TextStyle(
                      fontSize: 14, color: AppColors.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ...List.generate(_options.length, (index) {
            return _buildOption(index);
          }),
          const Spacer(),
          // 答对后显示操作按钮
          if (_answered && _selectedIndex == _correctIndex)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.onViewDetail,
                      icon: const Icon(Icons.info_outline_rounded, size: 18),
                      label: const Text('查看详情'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: BorderSide(
                            color: AppColors.primary.withOpacity(0.3)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.onNext,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('下一条'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: BorderSide(
                            color: AppColors.textHint.withOpacity(0.3)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOption(int index) {
    Color bgColor = Colors.white;
    Color borderColor = const Color(0xFFE0E0E0);
    Color textColor = AppColors.textPrimary;

    if (_answered) {
      if (index == _correctIndex) {
        bgColor = const Color(0xFFE8F5E9);
        borderColor = AppColors.success;
        textColor = const Color(0xFF2E7D32);
      } else if (index == _selectedIndex) {
        bgColor = const Color(0xFFFFEBEE);
        borderColor = AppColors.error;
        textColor = const Color(0xFFC62828);
      }
    }

    return GestureDetector(
      onTap: () => _selectOption(index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _answered && index == _correctIndex
                    ? AppColors.success
                    : Colors.transparent,
                border: Border.all(
                    color: _answered && index == _correctIndex
                        ? AppColors.success
                        : AppColors.textHint),
              ),
              child: Center(
                child: Text(
                  String.fromCharCode(65 + index),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _answered && index == _correctIndex
                        ? Colors.white
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _options[index],
                style: TextStyle(fontSize: 15, color: textColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
