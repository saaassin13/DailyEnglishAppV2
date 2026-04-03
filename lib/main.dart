import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'data/models/word.dart';
import 'data/models/word_progress.dart';
import 'data/models/book.dart';
import 'data/models/study_record.dart';
import 'data/repositories/word_repository.dart';
import 'data/repositories/progress_repository.dart';
import 'data/repositories/book_repository.dart';
import 'data/repositories/record_repository.dart';
import 'data/services/vocab_loader.dart';
import 'data/services/book_settings.dart';
import 'data/services/timer_service.dart';
import 'data/services/backup_service.dart';
import 'data/services/audio_service.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final dir = await getApplicationDocumentsDirectory();
  final isar = await Isar.open(
    [WordSchema, WordProgressSchema, BookSchema, StudyRecordSchema],
    directory: dir.path,
  );

  Get.put(isar);
  Get.put(WordRepository(isar));
  Get.put(ProgressRepository(isar));
  Get.put(BookRepository(isar));
  Get.put(RecordRepository(isar));

  // Initialize book settings
  await Get.putAsync(() => BookSettings().init());

  // Initialize timer service
  await Get.putAsync(() => TimerService().init());

  await Get.putAsync(() => AudioService().init());

  Get.put(BackupService());

  await VocabLoader().loadIfEmpty(isar);

  runApp(const App());
}
