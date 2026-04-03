import 'dart:convert';
import 'dart:io';
import 'package:isar/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/word.dart';
import '../models/word_progress.dart';
import '../models/book.dart';
import '../models/study_record.dart';

class BackupService {
  static const _settingsKeys = [
    'current_book_id',
    'daily_words_count',
    'learn_order',
  ];

  /// 流式导出备份，直接写入文件，避免一次性加载全部数据到内存
  Future<void> exportBackupToFile(Isar isar, String filePath) async {
    final file = File(filePath);
    final sink = file.openWrite();
    final encoder = JsonUtf8Encoder('  ');

    final prefs = await SharedPreferences.getInstance();
    final settings = <String, dynamic>{};
    for (final key in _settingsKeys) {
      final value = prefs.get(key);
      if (value != null) settings[key] = value;
    }

    // 写入头部
    sink.add(utf8.encode('{\n  "version": 1,\n  "exportedAt": "${DateTime.now().toUtc().toIso8601String()}",\n  "settings": '));
    sink.add(encoder.convert(settings));
    sink.add(utf8.encode(',\n  "data": {\n'));

    // 分批导出 words
    sink.add(utf8.encode('    "words": ['));
    final totalWords = await isar.words.count();
    const batchSize = 500;
    for (int offset = 0; offset < totalWords; offset += batchSize) {
      final batch = await isar.words.where().offset(offset).limit(batchSize).findAll();
      for (int i = 0; i < batch.length; i++) {
        if (offset > 0 || i > 0) sink.add(utf8.encode(','));
        sink.add(encoder.convert(_wordToJson(batch[i])));
      }
    }
    sink.add(utf8.encode('],\n'));

    // 分批导出 wordProgress
    sink.add(utf8.encode('    "wordProgress": ['));
    final totalProgress = await isar.wordProgress.count();
    for (int offset = 0; offset < totalProgress; offset += batchSize) {
      final batch = await isar.wordProgress.where().offset(offset).limit(batchSize).findAll();
      for (int i = 0; i < batch.length; i++) {
        if (offset > 0 || i > 0) sink.add(utf8.encode(','));
        sink.add(encoder.convert(_progressToJson(batch[i])));
      }
    }
    sink.add(utf8.encode('],\n'));

    // 导出 books（数据量小，直接导出）
    sink.add(utf8.encode('    "books": '));
    final books = await isar.books.where().findAll();
    sink.add(encoder.convert(books.map(_bookToJson).toList()));
    sink.add(utf8.encode(',\n'));

    // 导出 studyRecords（数据量小，直接导出）
    sink.add(utf8.encode('    "studyRecords": '));
    final records = await isar.studyRecords.where().findAll();
    sink.add(encoder.convert(records.map(_recordToJson).toList()));
    sink.add(utf8.encode('\n  }\n}'));
    await sink.flush();

    await sink.close();
  }

  /// 兼容旧接口：导出为字符串（小数据量时使用）
  Future<String> exportBackup(Isar isar) async {
    final words = await isar.words.where().findAll();
    final progress = await isar.wordProgress.where().findAll();
    final books = await isar.books.where().findAll();
    final records = await isar.studyRecords.where().findAll();

    final prefs = await SharedPreferences.getInstance();
    final settings = <String, dynamic>{};
    for (final key in _settingsKeys) {
      final value = prefs.get(key);
      if (value != null) settings[key] = value;
    }

    final backup = {
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'settings': settings,
      'data': {
        'words': words.map(_wordToJson).toList(),
        'wordProgress': progress.map(_progressToJson).toList(),
        'books': books.map(_bookToJson).toList(),
        'studyRecords': records.map(_recordToJson).toList(),
      },
    };

    return const JsonEncoder.withIndent('  ').convert(backup);
  }

  BackupSummary parseSummary(String jsonString) {
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    _validateBackup(json);

    final data = json['data'] as Map<String, dynamic>;
    final settings = json['settings'] as Map<String, dynamic>? ?? {};
    final records = data['studyRecords'] as List<dynamic>? ?? [];

    final dates = <String>{};
    for (final r in records) {
      final date = (r as Map<String, dynamic>)['date'];
      if (date != null) {
        dates.add(date.toString().substring(0, 10));
      }
    }

    return BackupSummary(
      exportedAt: json['exportedAt'] as String? ?? '',
      booksCount: (data['books'] as List?)?.length ?? 0,
      wordsCount: (data['words'] as List?)?.length ?? 0,
      studyDaysCount: dates.length,
      currentBookId: settings['current_book_id'] as String? ?? '',
    );
  }

  Future<void> importBackup(Isar isar, String jsonString) async {
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    _validateBackup(json);

    final data = json['data'] as Map<String, dynamic>;
    final settings = json['settings'] as Map<String, dynamic>? ?? {};

    // Parse all data first (before clearing anything)
    final words = (data['words'] as List? ?? [])
        .map((w) => _wordFromJson(w as Map<String, dynamic>))
        .toList();
    final progress = (data['wordProgress'] as List? ?? [])
        .map((p) => _progressFromJson(p as Map<String, dynamic>))
        .toList();
    final books = (data['books'] as List? ?? [])
        .map((b) => _bookFromJson(b as Map<String, dynamic>))
        .toList();
    final records = (data['studyRecords'] as List? ?? [])
        .map((r) => _recordFromJson(r as Map<String, dynamic>))
        .toList();

    // Clear and write in a single transaction
    await isar.writeTxn(() async {
      await isar.words.clear();
      await isar.wordProgress.clear();
      await isar.books.clear();
      await isar.studyRecords.clear();

      if (words.isNotEmpty) await isar.words.putAll(words);
      if (progress.isNotEmpty) await isar.wordProgress.putAll(progress);
      if (books.isNotEmpty) await isar.books.putAll(books);
      if (records.isNotEmpty) await isar.studyRecords.putAll(records);
    });

    // Restore SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    for (final entry in settings.entries) {
      if (entry.value is String) {
        await prefs.setString(entry.key, entry.value);
      } else if (entry.value is int) {
        await prefs.setInt(entry.key, entry.value);
      } else if (entry.value is bool) {
        await prefs.setBool(entry.key, entry.value);
      }
    }
  }

  void _validateBackup(Map<String, dynamic> json) {
    if (!json.containsKey('version') || !json.containsKey('data')) {
      throw Exception('备份文件格式无效');
    }
    if (json['version'] != 1) {
      throw Exception('备份文件版本不兼容');
    }
  }

  Map<String, dynamic> _wordToJson(Word w) => {
        'wordId': w.wordId,
        'headWord': w.headWord,
        'wordRank': w.wordRank,
        'bookId': w.bookId,
        'ukphone': w.ukphone,
        'usphone': w.usphone,
        'transJson': w.transJson,
        'sentencesJson': w.sentencesJson,
        'synoJson': w.synoJson,
        'phraseJson': w.phraseJson,
        'relWordJson': w.relWordJson,
      };

  Word _wordFromJson(Map<String, dynamic> j) => Word()
    ..wordId = j['wordId']
    ..headWord = j['headWord']
    ..wordRank = j['wordRank']
    ..bookId = j['bookId']
    ..ukphone = j['ukphone']
    ..usphone = j['usphone']
    ..transJson = j['transJson']
    ..sentencesJson = j['sentencesJson']
    ..synoJson = j['synoJson']
    ..phraseJson = j['phraseJson']
    ..relWordJson = j['relWordJson'];

  Map<String, dynamic> _progressToJson(WordProgress p) => {
        'wordId': p.wordId,
        'bookId': p.bookId,
        'familiarity': p.familiarity,
        'reviewCount': p.reviewCount,
        'correctCount': p.correctCount,
        'lastReviewAt': p.lastReviewAt?.toIso8601String(),
        'nextReviewAt': p.nextReviewAt?.toIso8601String(),
        'isNew': p.isNew,
        'isMastered': p.isMastered,
        'isFavorite': p.isFavorite,
      };

  WordProgress _progressFromJson(Map<String, dynamic> j) => WordProgress()
    ..wordId = j['wordId']
    ..bookId = j['bookId']
    ..familiarity = j['familiarity'] ?? 0
    ..reviewCount = j['reviewCount'] ?? 0
    ..correctCount = j['correctCount'] ?? 0
    ..lastReviewAt =
        j['lastReviewAt'] != null ? DateTime.parse(j['lastReviewAt']) : null
    ..nextReviewAt =
        j['nextReviewAt'] != null ? DateTime.parse(j['nextReviewAt']) : null
    ..isNew = j['isNew'] ?? true
    ..isMastered = j['isMastered'] ?? false
    ..isFavorite = j['isFavorite'] ?? false;

  Map<String, dynamic> _bookToJson(Book b) => {
        'bookId': b.bookId,
        'name': b.name,
        'category': b.category,
        'totalWords': b.totalWords,
        'description': b.description,
        'sortOrder': b.sortOrder,
      };

  Book _bookFromJson(Map<String, dynamic> j) => Book()
    ..bookId = j['bookId']
    ..name = j['name']
    ..category = j['category']
    ..totalWords = j['totalWords']
    ..description = j['description']
    ..sortOrder = j['sortOrder'] ?? 0;

  Map<String, dynamic> _recordToJson(StudyRecord r) => {
        'date': r.date.toIso8601String(),
        'bookId': r.bookId,
        'newWordsLearned': r.newWordsLearned,
        'wordsReviewed': r.wordsReviewed,
        'correctCount': r.correctCount,
        'totalCount': r.totalCount,
        'studySeconds': r.studySeconds,
      };

  StudyRecord _recordFromJson(Map<String, dynamic> j) => StudyRecord()
    ..date = DateTime.parse(j['date'])
    ..bookId = j['bookId'] ?? ''
    ..newWordsLearned = j['newWordsLearned'] ?? 0
    ..wordsReviewed = j['wordsReviewed'] ?? 0
    ..correctCount = j['correctCount'] ?? 0
    ..totalCount = j['totalCount'] ?? 0
    ..studySeconds = j['studySeconds'] ?? 0;
}

class BackupSummary {
  final String exportedAt;
  final int booksCount;
  final int wordsCount;
  final int studyDaysCount;
  final String currentBookId;

  BackupSummary({
    required this.exportedAt,
    required this.booksCount,
    required this.wordsCount,
    required this.studyDaysCount,
    required this.currentBookId,
  });
}
