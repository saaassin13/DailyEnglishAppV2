import 'package:isar/isar.dart';

part 'study_record.g.dart';

@collection
class StudyRecord {
  Id id = Isar.autoIncrement;

  @Index()
  late DateTime date;

  @Index()
  String bookId = '';

  int newWordsLearned = 0;
  int wordsReviewed = 0;
  int correctCount = 0;
  int totalCount = 0;
  int studySeconds = 0;
}
