import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/book.dart';
import '../repositories/book_repository.dart';

class BookSettings extends GetxService {
  static const _keyCurrentBookId = 'current_book_id';

  final _currentBookId = ''.obs;
  String get currentBookId => _currentBookId.value;

  Future<BookSettings> init() async {
    final prefs = await SharedPreferences.getInstance();
    _currentBookId.value = prefs.getString(_keyCurrentBookId) ?? '';
    return this;
  }

  Future<void> setCurrentBook(String bookId) async {
    _currentBookId.value = bookId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCurrentBookId, bookId);
  }

  Future<Book?> getCurrentBook() async {
    if (_currentBookId.value.isEmpty) {
      final bookRepo = Get.find<BookRepository>();
      final books = await bookRepo.getAll();
      if (books.isNotEmpty) {
        await setCurrentBook(books.first.bookId);
        return books.first;
      }
      return null;
    }

    final bookRepo = Get.find<BookRepository>();
    return await bookRepo.getByBookId(_currentBookId.value);
  }
}
