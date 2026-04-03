import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/json_parser.dart';
import '../../../data/models/word.dart';
import '../../../data/services/audio_service.dart';

class WordDetailPage extends StatelessWidget {
  const WordDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments;
    Word word;
    VoidCallback? onNext;

    // 支持传递单词和回调
    if (args is Word) {
      word = args;
    } else if (args is Map<String, dynamic>) {
      word = args['word'] as Word;
      onNext = args['onNext'];
    } else {
      word = args as Word;
    }
    final trans = JsonParser.parseTrans(word.transJson);
    final sentences = JsonParser.parseSentences(word.sentencesJson);

    List<Map<String, dynamic>> phrases = [];
    if (word.phraseJson != null) {
      try {
        final phraseData = json.decode(word.phraseJson!);
        phrases =
            (phraseData['phrases'] as List?)?.cast<Map<String, dynamic>>() ??
                [];
      } catch (e) {}
    }

    List<Map<String, dynamic>> synos = [];
    if (word.synoJson != null) {
      try {
        final syno = json.decode(word.synoJson!);
        synos = (syno['synos'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      } catch (e) {}
    }

    List<Map<String, dynamic>> rels = [];
    if (word.relWordJson != null) {
      try {
        final relWord = json.decode(word.relWordJson!);
        rels = (relWord['rels'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      } catch (e) {}
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Get.back(),
        ),
        title: const Text('单词详情'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Word and POS
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(word.headWord,
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.w700)),
                const SizedBox(width: 10),
                if (trans.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F2FD),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(trans.first['pos'] ?? '',
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFF1565C0))),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // US phonetic with play button
            if (word.usphone != null)
              Row(
                children: [
                  const SizedBox(
                    width: 24,
                    child: Text('美',
                        style: TextStyle(
                            fontSize: 14, color: AppColors.textSecondary)),
                  ),
                  Text('/${word.usphone}/',
                      style: const TextStyle(
                          fontSize: 15, color: AppColors.textPrimary)),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      Get.find<AudioService>().playWord(word.headWord, us: true);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.volume_up_rounded,
                          size: 18, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            if (word.usphone != null && word.ukphone != null)
              const SizedBox(height: 8),

            // UK phonetic with play button
            if (word.ukphone != null)
              Row(
                children: [
                  const SizedBox(
                    width: 24,
                    child: Text('英',
                        style: TextStyle(
                            fontSize: 14, color: AppColors.textSecondary)),
                  ),
                  Text('/${word.ukphone}/',
                      style: const TextStyle(
                          fontSize: 15, color: AppColors.textPrimary)),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      Get.find<AudioService>().playWord(word.headWord, us: false);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.volume_up_rounded,
                          size: 18, color: AppColors.primary),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 20),

            // Translations
            _sectionTitle('释义'),
            ...trans.map((t) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.textPrimary,
                          height: 1.6),
                      children: [
                        TextSpan(
                            text: '${t['pos'] ?? ''}. ',
                            style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w500)),
                        TextSpan(text: t['tranCn'] ?? ''),
                      ],
                    ),
                  ),
                )),
            if (trans.isNotEmpty && trans.first['tranOther'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(trans.first['tranOther'],
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textHint)),
              ),

            const SizedBox(height: 16),

            // Sentences
            if (sentences.isNotEmpty) ...[
              _sectionTitle('例句'),
              ...sentences.map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s['sContent'] ?? '',
                            style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textPrimary,
                                height: 1.5)),
                        const SizedBox(height: 2),
                        Text(s['sCn'] ?? '',
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textHint)),
                      ],
                    ),
                  )),
              const SizedBox(height: 8),
            ],

            // Phrases
            if (phrases.isNotEmpty) ...[
              _sectionTitle('短语'),
              ...phrases.map((p) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  Get.find<AudioService>().playPhrase(p['pContent'] ?? '');
                                },
                                child: Text(p['pContent'] ?? '',
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.primary)),
                              ),
                              const SizedBox(height: 2),
                              Text(p['pCn'] ?? '',
                                  style: const TextStyle(
                                      fontSize: 13, color: AppColors.textHint)),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            Get.find<AudioService>().playPhrase(p['pContent'] ?? '');
                          },
                          child: const Icon(Icons.volume_up_rounded,
                              size: 16, color: AppColors.primary),
                        ),
                      ],
                    ),
                  )),
              const SizedBox(height: 8),
            ],

            // Synonyms
            if (synos.isNotEmpty) ...[
              _sectionTitle('同义词'),
              ...synos.map((s) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (s['pos'] != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3E5F5),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(s['pos'],
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF7B1FA2))),
                              ),
                            Expanded(
                              child: Text(s['tran'] ?? '',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (s['hwds'] != null)
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: (s['hwds'] as List)
                                .map((w) => Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF5F5F5),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(w['w'] ?? '',
                                          style: const TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textPrimary)),
                                    ))
                                .toList(),
                          ),
                      ],
                    ),
                  )),
              const SizedBox(height: 8),
            ],

            // Related words
            if (rels.isNotEmpty) ...[
              _sectionTitle('同根词'),
              ...rels.map((r) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (r['pos'] != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            margin: const EdgeInsets.only(bottom: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(r['pos'],
                                style: const TextStyle(
                                    fontSize: 11, color: Color(0xFF2E7D32))),
                          ),
                        if (r['words'] != null)
                          ...((r['words'] as List).map((w) => Padding(
                                padding:
                                    const EdgeInsets.only(left: 8, bottom: 4),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 100,
                                      child: Text(w['hwd'] ?? '',
                                          style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.textPrimary)),
                                    ),
                                    Expanded(
                                      child: Text(w['tran'] ?? '',
                                          style: const TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textHint)),
                                    ),
                                  ],
                                ),
                              ))),
                      ],
                    ),
                  )),
            ],

            // 下一条按钮（仅在学习模式下显示）
            if (onNext != null) ...[
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Get.back();
                    onNext?.call();
                  },
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('下一条'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600),
      ),
    );
  }
}
