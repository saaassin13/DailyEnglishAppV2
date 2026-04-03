import 'package:get/get.dart';
import '../presentation/pages/learn/learn_controller.dart';

class LearnBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => LearnController());
  }
}
