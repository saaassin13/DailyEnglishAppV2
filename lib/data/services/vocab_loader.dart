import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:isar/isar.dart';
import '../models/word.dart';
import '../models/book.dart';
import '../models/word_progress.dart';
import '../../core/utils/text_cleaner.dart';

class VocabLoader {
  static const _mergedDir = 'assets/vocab_merged';

  Word _parseWord(Map<String, dynamic> item) {
    final content = item['content']['word']['content'];
    final wordContent = item['content']['word'];

    // Clean headWord
    final headWord = TextCleaner.clean(item['headWord']);

    // Clean phonetics
    final ukphone = content['ukphone'] != null
        ? TextCleaner.clean(content['ukphone'])
        : null;
    final usphone = content['usphone'] != null
        ? TextCleaner.clean(content['usphone'])
        : null;

    // Clean trans
    final trans = content['trans'] ?? [];
    final cleanedTrans = (trans as List).map((t) {
      return {
        ...t as Map<String, dynamic>,
        'tranCn': TextCleaner.clean(t['tranCn']),
        'tranOther': TextCleaner.clean(t['tranOther']),
      };
    }).toList();

    // Clean sentences
    final sentences = content['sentence']?['sentences'] ?? [];
    final cleanedSentences = (sentences as List).map((s) {
      return {
        ...s as Map<String, dynamic>,
        'sContent': TextCleaner.cleanSentence(s['sContent']),
        'sCn': TextCleaner.clean(s['sCn']),
      };
    }).toList();

    // Clean phrases
    final phrases = content['phrase']?['phrases'] ?? [];
    final cleanedPhrases = (phrases as List).map((p) {
      return {
        ...p as Map<String, dynamic>,
        'pContent': TextCleaner.cleanPhrase(p['pContent']),
        'pCn': TextCleaner.clean(p['pCn']),
      };
    }).toList();

    // Clean synonyms
    final syno = content['syno'];
    if (syno != null && syno['synos'] != null) {
      final synos = (syno['synos'] as List).map((s) {
        return {
          ...s as Map<String, dynamic>,
          'tran': TextCleaner.clean(s['tran']),
        };
      }).toList();
      syno['synos'] = synos;
    }

    return Word()
      ..wordId = wordContent['wordId'] ?? '${item["bookId"]}_${item["wordRank"]}'
      ..headWord = headWord
      ..wordRank = item['wordRank']
      ..bookId = item['bookId']
      ..ukphone = ukphone
      ..usphone = usphone
      ..transJson = jsonEncode(cleanedTrans)
      ..sentencesJson = jsonEncode(cleanedSentences)
      ..synoJson = syno != null ? jsonEncode(syno) : null
      ..phraseJson = cleanedPhrases.isNotEmpty
          ? jsonEncode({'phrases': cleanedPhrases, 'desc': '短语'})
          : null
      ..relWordJson =
          content['relWord'] != null ? jsonEncode(content['relWord']) : null;
  }

  String _getBookName(String bookId) {
    const nameMap = {
      'PEPXiaoXue3': '小学英语(PEP)三年级',
      'PEPXiaoXue4': '小学英语(PEP)四年级',
      'PEPXiaoXue5': '小学英语(PEP)五年级',
      'PEPXiaoXue6': '小学英语(PEP)六年级',
      'PEPChuZhong7': '初中英语(PEP)七年级',
      'PEPChuZhong8': '初中英语(PEP)八年级',
      'PEPChuZhong9': '初中英语(PEP)九年级',
      'ChuZhong': '初中英语(其他)',
      'WaiYanSheChuZhong': '初中英语(外研社)',
      'PEPGaoZhong': '高中英语(PEP)',
      'BeiShiGaoZhong': '高中英语(北师大)',
      'GaoZhong': '高中英语(其他)',
      'CET4': 'CET-4 核心词汇',
      'CET6': 'CET-6 核心词汇',
      'KaoYan': '考研英语词汇',
      'Level4': '专业四级词汇',
      'Level8': '专业八级词汇',
      'IELTS': '雅思核心词汇',
      'TOEFL': '托福核心词汇',
      'GRE': 'GRE 核心词汇',
      'GMAT': 'GMAT 核心词汇',
      'SAT': 'SAT 核心词汇',
      'BEC': 'BEC 商务英语',
    };
    return nameMap[bookId] ?? bookId;
  }

  String _getBookCategory(String bookId) {
    if (bookId.startsWith('PEP') ||
        bookId == 'ChuZhong' ||
        bookId == 'WaiYanSheChuZhong' ||
        bookId == 'GaoZhong' ||
        bookId == 'BeiShiGaoZhong') {
      return '基础教育';
    }
    if (['CET4', 'CET6', 'KaoYan', 'Level4', 'Level8'].contains(bookId)) {
      return '考试词汇';
    }
    if (['IELTS', 'TOEFL', 'GRE', 'GMAT', 'SAT'].contains(bookId)) {
      return '出国留学';
    }
    if (bookId == 'BEC') {
      return '商务英语';
    }
    return '其他';
  }

  Future<void> loadIfEmpty(Isar isar) async {
    final wordCount = await isar.words.count();
    if (wordCount > 0) return;

    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest
        .listAssets()
        .where((a) => a.startsWith(_mergedDir) && a.endsWith('.json'))
        .where((a) => !a.contains('_books_index'))
        .toList();

    for (final assetPath in assets) {
      final bookId = assetPath.split('/').last.replaceAll('.json', '');
      final jsonStr = await rootBundle.loadString(assetPath);
      final List<dynamic> wordList = json.decode(jsonStr);

      final words = wordList
          .map((item) => _parseWord(item as Map<String, dynamic>))
          .toList();

      final book = Book()
        ..bookId = bookId
        ..name = _getBookName(bookId)
        ..category = _getBookCategory(bookId)
        ..totalWords = words.length;

      await isar.writeTxn(() async {
        await isar.books.put(book);
        await isar.words.putAll(words);

        final progressList = words
            .map((w) => WordProgress()
              ..wordId = w.wordId
              ..bookId = w.bookId
              ..isNew = true)
            .toList();
        await isar.wordProgress.putAll(progressList);
      });
    }
  }
}
