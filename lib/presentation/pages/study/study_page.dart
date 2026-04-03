import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:confetti/confetti.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/srs/srs_engine.dart';
import '../learn/widgets/flashcard_widget.dart';
import '../learn/widgets/quiz_widget.dart';

class StudyPageConfig {
  final String titlePrefix;
  final String completionTitle;
  final String completionMessage;
  final String wordLabel;
  final List<Widget> Function()? completionExtraStats;

  const StudyPageConfig({
    required this.titlePrefix,
    required this.completionTitle,
    required this.completionMessage,
    required this.wordLabel,
    this.completionExtraStats,
  });
}

class StudyPage extends StatefulWidget {
  final dynamic controller;
  final StudyPageConfig config;

  const StudyPage({
    super.key,
    required this.controller,
    required this.config,
  });

  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController =
        ConfettiController(duration: const Duration(seconds: 2));
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) widget.controller.goBack();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new),
            onPressed: widget.controller.goBack,
          ),
          title: Obx(() => Text(
                widget.config.titlePrefix == '复习'
                    ? '复习 ${widget.controller.progressText}'
                    : widget.controller.progressText,
              )),
          actions: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Obx(() => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.timer_outlined,
                          size: 16, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Text(
                        widget.controller.timerText,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )),
            ),
          ],
        ),
        body: Obx(() {
          if (widget.controller.isCompleted.value) {
            _confettiController.play();
            return _buildCompletionView();
          }

          if (widget.controller.currentWord == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (widget.controller.isFlashcardMode) {
            return _buildFlashcardView();
          } else {
            return _buildQuizView();
          }
        }),
      ),
    );
  }

  Widget _buildFlashcardView() {
    return Column(
      children: [
        Expanded(
          child: FlashcardWidget(
            word: widget.controller.currentWord!,
            onSpeakUs: widget.controller.onSpeakUs,
            onSpeakUk: widget.controller.onSpeakUk,
            onFavorite: widget.controller.onFavorite,
            isFavorite: widget.controller.favoriteWords
                .contains(widget.controller.currentWord!.wordId),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Expanded(
                  child: _buildResponseButton(
                      '不认识',
                      AppColors.error,
                      () => widget.controller
                          .onFlashcardResponse(FamiliarityLevel.unknown))),
              const SizedBox(width: 10),
              Expanded(
                  child: _buildResponseButton(
                      '模糊',
                      AppColors.warning,
                      () => widget.controller
                          .onFlashcardResponse(FamiliarityLevel.fuzzy))),
              const SizedBox(width: 10),
              Expanded(
                  child: _buildResponseButton(
                      '认识',
                      AppColors.success,
                      () => widget.controller
                          .onFlashcardResponse(FamiliarityLevel.known))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResponseButton(
      String text, Color color, VoidCallback onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withOpacity(0.1),
        foregroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(text,
          style:
              const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildQuizView() {
    return QuizWidget(
      word: widget.controller.currentWord!,
      allWords: widget.controller.words,
      onAnswer: widget.controller.onQuizAnswer,
      onViewDetail: widget.controller.viewWordDetail,
      onNext: widget.controller.moveToNextQuizWord,
      onSpeak: widget.controller.onSpeakUs,
    );
  }

  Widget _buildCompletionView() {
    return Stack(
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_rounded,
                    size: 80, color: AppColors.success),
                const SizedBox(height: 24),
                Text(widget.config.completionTitle,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(widget.config.completionMessage,
                    style: const TextStyle(
                        fontSize: 14, color: AppColors.textHint)),
                const SizedBox(height: 32),
                _buildStatRow(widget.config.wordLabel,
                    '${widget.controller.sessionWordCount.value} 个'),
                if (widget.config.completionExtraStats != null)
                  ...widget.config.completionExtraStats!(),
                _buildStatRow(
                    '正确率',
                    '${widget.controller.totalCount.value > 0 ? (widget.controller.correctCount.value / widget.controller.totalCount.value * 100).toInt() : 0}%'),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: widget.controller.goBack,
                    child: const Text('返回首页'),
                  ),
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confettiController,
            blastDirectionality: BlastDirectionality.explosive,
            shouldLoop: false,
            colors: const [
              AppColors.primary,
              AppColors.success,
              AppColors.warning,
              Colors.amber,
              Colors.pink,
            ],
            numberOfParticles: 20,
            gravity: 0.3,
          ),
        ),
      ],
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
