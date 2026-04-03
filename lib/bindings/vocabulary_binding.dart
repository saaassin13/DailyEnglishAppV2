import 'package:get/get.dart';
import '../presentation/pages/vocabulary/vocabulary_controller.dart';

class VocabularyBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => VocabularyController());
  }
}
