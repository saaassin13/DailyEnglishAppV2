import 'package:isar/isar.dart';

part 'word.g.dart';

@collection
class Word {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String wordId;

  @Index()
  late String headWord;

  late int wordRank;

  @Index()
  late String bookId;

  String? ukphone;
  String? usphone;

  late String transJson;
  late String sentencesJson;
  String? synoJson;
  String? phraseJson;
  String? relWordJson;
}
