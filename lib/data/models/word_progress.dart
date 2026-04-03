import 'package:isar/isar.dart';

part 'word_progress.g.dart';

@collection
class WordProgress {
  Id id = Isar.autoIncrement;

  @Index()
  late String wordId;

  @Index()
  late String bookId;

  int familiarity = 0;
  int reviewCount = 0;
  int correctCount = 0;

  DateTime? lastReviewAt;

  @Index()
  DateTime? nextReviewAt;

  bool isNew = true;

  bool isMastered = false;

  bool isFavorite = false;
}
