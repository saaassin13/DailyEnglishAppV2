import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/json_parser.dart';
import '../../../../data/models/word.dart';
import '../../../../data/services/audio_service.dart';

class FlashcardWidget extends StatefulWidget {
  final Word word;
  final VoidCallback? onSpeakUs;
  final VoidCallback? onSpeakUk;
  final VoidCallback? onFavorite;
  final bool isFavorite;

  const FlashcardWidget({
    super.key,
    required this.word,
    this.onSpeakUs,
    this.onSpeakUk,
    this.onFavorite,
    this.isFavorite = false,
  });

  @override
  State<FlashcardWidget> createState() => _FlashcardWidgetState();
}

class _FlashcardWidgetState extends State<FlashcardWidget>
    with SingleTickerProviderStateMixin {
  bool _isFlipped = false;
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _flip() {
    if (_isFlipped) {
      _flipController.reverse();
    } else {
      _flipController.forward();
      widget.onSpeakUs?.call();
    }
    setState(() => _isFlipped = !_isFlipped);
  }

  @override
  void didUpdateWidget(covariant FlashcardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.word.wordId != widget.word.wordId) {
      _flipController.reset();
      setState(() => _isFlipped = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _flip,
      child: AnimatedBuilder(
        animation: _flipAnimation,
        builder: (context, child) {
          final angle = _flipAnimation.value * 3.14159;
          final isFront = _flipAnimation.value < 0.5;

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: isFront
                ? _buildCard(_buildFrontContent())
                : Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(3.14159),
                    child: _buildCard(_buildFlippedContent()),
                  ),
          );
        },
      ),
    );
  }

  Widget _buildCard(Widget content) {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, 4))
        ],
      ),
      child: content,
    );
  }

  Widget _buildFrontContent() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            widget.word.headWord,
            style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary),
          ),
          const SizedBox(height: 12),
          if (widget.word.usphone != null || widget.word.ukphone != null)
            Column(
              children: [
                if (widget.word.usphone != null)
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('美 ',
                          style: TextStyle(fontSize: 13, color: AppColors.textHint)),
                      Text('/${widget.word.usphone}/',
                          style: const TextStyle(fontSize: 14, color: AppColors.textPrimary)),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: widget.onSpeakUs,
                        child: const Icon(Icons.volume_up_rounded,
                            size: 16, color: AppColors.primary),
                      ),
                    ],
                  ),
                if (widget.word.usphone != null && widget.word.ukphone != null)
                  const SizedBox(height: 4),
                if (widget.word.ukphone != null)
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('英 ',
                          style: TextStyle(fontSize: 13, color: AppColors.textHint)),
                      Text('/${widget.word.ukphone}/',
                          style: const TextStyle(fontSize: 14, color: AppColors.textPrimary)),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: widget.onSpeakUk,
                        child: const Icon(Icons.volume_up_rounded,
                            size: 16, color: AppColors.primary),
                      ),
                    ],
                  ),
              ],
            ),
          const SizedBox(height: 8),
          Text(
            JsonParser.getFirstPos(widget.word.transJson),
            style: const TextStyle(
                fontSize: 14,
                color: AppColors.primary,
                fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 40),
          const Text('点击查看释义',
              style: TextStyle(fontSize: 13, color: AppColors.textHint)),
        ],
      ),
    );
  }

  Widget _buildFlippedContent() {
    final trans = JsonParser.parseTrans(widget.word.transJson);
    final sentences = JsonParser.parseSentences(widget.word.sentencesJson);

    List<Map<String, dynamic>> phrases = [];
    if (widget.word.phraseJson != null) {
      try {
        final phraseData = json.decode(widget.word.phraseJson!);
        phrases =
            (phraseData['phrases'] as List?)?.cast<Map<String, dynamic>>() ??
                [];
      } catch (e) {}
    }

    List<Map<String, dynamic>> synos = [];
    if (widget.word.synoJson != null) {
      try {
        final syno = json.decode(widget.word.synoJson!);
        synos = (syno['synos'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      } catch (e) {}
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Word header
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.word.headWord,
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary),
                ),
              ),
              GestureDetector(
                onTap: widget.onSpeakUs,
                child: const Icon(Icons.volume_up_rounded,
                    size: 20, color: AppColors.primary),
              ),
              const SizedBox(width: 8),
              _AnimatedStar(
                isFavorite: widget.isFavorite,
                onTap: widget.onFavorite,
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Phonetics with separate play buttons
          if (widget.word.usphone != null)
            Row(
              children: [
                const Text('美 ',
                    style: TextStyle(fontSize: 12, color: AppColors.textHint)),
                Text('/${widget.word.usphone}/',
                    style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: widget.onSpeakUs,
                  child: const Icon(Icons.volume_up_rounded,
                      size: 16, color: AppColors.primary),
                ),
              ],
            ),
          if (widget.word.usphone != null && widget.word.ukphone != null)
            const SizedBox(height: 4),
          if (widget.word.ukphone != null)
            Row(
              children: [
                const Text('英 ',
                    style: TextStyle(fontSize: 12, color: AppColors.textHint)),
                Text('/${widget.word.ukphone}/',
                    style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: widget.onSpeakUk,
                  child: const Icon(Icons.volume_up_rounded,
                      size: 16, color: AppColors.primary),
                ),
              ],
            ),
          const SizedBox(height: 16),

          // Translations
          const Text('释义',
              style: TextStyle(fontSize: 12, color: AppColors.textLight)),
          const SizedBox(height: 6),
          ...trans.map((t) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${t['pos'] ?? ''}. ${t['tranCn'] ?? ''}',
                  style: const TextStyle(fontSize: 15, height: 1.5),
                ),
              )),
          const SizedBox(height: 12),

          // Sentences
          if (sentences.isNotEmpty) ...[
            const Text('例句',
                style: TextStyle(fontSize: 12, color: AppColors.textLight)),
            const SizedBox(height: 6),
            ...sentences.take(2).map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s['sContent'] ?? '',
                          style: const TextStyle(fontSize: 13)),
                      Text(s['sCn'] ?? '',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textHint)),
                    ],
                  ),
                )),
            const SizedBox(height: 12),
          ],

          // Phrases
          if (phrases.isNotEmpty) ...[
            const Text('短语',
                style: TextStyle(fontSize: 12, color: AppColors.textLight)),
            const SizedBox(height: 6),
            ...phrases.take(3).map((p) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GestureDetector(
                              onTap: () {
                                final audio = Get.find<AudioService>();
                                audio.playPhrase(p['pContent'] ?? '');
                              },
                              child: Text(p['pContent'] ?? '',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.primary)),
                            ),
                            const SizedBox(height: 2),
                            Text(p['pCn'] ?? '',
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.textHint)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          final audio = Get.find<AudioService>();
                          audio.playPhrase(p['pContent'] ?? '');
                        },
                        child: const Icon(Icons.volume_up_rounded,
                            size: 16, color: AppColors.primary),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 12),
          ],

          // Synonyms
          if (synos.isNotEmpty) ...[
            const Text('同义词',
                style: TextStyle(fontSize: 12, color: AppColors.textLight)),
            const SizedBox(height: 6),
            ...synos.take(2).map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (s['tran'] != null)
                        Text(s['tran'],
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                      if (s['hwds'] != null)
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: (s['hwds'] as List)
                              .take(5)
                              .map((w) => Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF5F5F5),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(w['w'] ?? '',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textPrimary)),
                                  ))
                              .toList(),
                        ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

class _AnimatedStar extends StatefulWidget {
  final bool isFavorite;
  final VoidCallback? onTap;

  const _AnimatedStar({required this.isFavorite, this.onTap});

  @override
  State<_AnimatedStar> createState() => _AnimatedStarState();
}

class _AnimatedStarState extends State<_AnimatedStar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scale = Tween<double>(begin: 1.0, end: 1.4).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
  }

  @override
  void didUpdateWidget(covariant _AnimatedStar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isFavorite && widget.isFavorite) {
      _controller.forward().then((_) => _controller.reverse());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: ScaleTransition(
        scale: _scale,
        child: Icon(
          widget.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
          size: 20,
          color: widget.isFavorite ? Colors.amber : AppColors.textHint,
        ),
      ),
    );
  }
}
