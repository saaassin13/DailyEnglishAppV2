import 'package:isar/isar.dart';
import '../models/book.dart';

class BookRepository {
  final Isar _isar;

  BookRepository(this._isar);

  Future<List<Book>> getAll() async {
    return await _isar.books.where().sortBySortOrder().findAll();
  }

  Future<List<Book>> getByCategory(String category) async {
    return await _isar.books
        .where()
        .categoryEqualTo(category)
        .sortBySortOrder()
        .findAll();
  }

  Future<Book?> getByBookId(String bookId) async {
    return await _isar.books.where().bookIdEqualTo(bookId).findFirst();
  }

  Future<List<String>> getCategories() async {
    final books = await getAll();
    return books.map((b) => b.category).toSet().toList();
  }
}
