import 'package:isar/isar.dart';
import '../models/word.dart';

class WordRepository {
  final Isar _isar;

  WordRepository(this._isar);

  Future<List<Word>> getByBookId(String bookId) async {
    return await _isar.words
        .where()
        .bookIdEqualTo(bookId)
        .sortByWordRank()
        .findAll();
  }

  Future<Word?> getByWordId(String wordId) async {
    return await _isar.words.where().wordIdEqualTo(wordId).findFirst();
  }

  Future<List<Word>> search(String query, String bookId) async {
    return await _isar.words
        .where()
        .bookIdEqualTo(bookId)
        .filter()
        .headWordStartsWith(query, caseSensitive: false)
        .sortByHeadWord()
        .findAll();
  }

  Future<int> countByBookId(String bookId) async {
    return await _isar.words.where().bookIdEqualTo(bookId).count();
  }
}
