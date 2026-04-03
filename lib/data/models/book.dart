import 'package:isar/isar.dart';

part 'book.g.dart';

@collection
class Book {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String bookId;

  late String name;

  @Index()
  late String category;

  late int totalWords;

  String? description;

  int sortOrder = 0;
}
