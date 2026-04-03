import 'dart:async';
import 'package:get/get.dart';
import '../repositories/record_repository.dart';

class TimerService extends GetxService {
  final elapsedSeconds = 0.obs;
  Timer? _timer;
  bool _isRunning = false;
  int _lastSavedSeconds = 0;

  Future<TimerService> init() async {
    // 从数据库加载今日累计时长
    final recordRepo = Get.find<RecordRepository>();
    final todayRecord = await recordRepo.getToday();
    elapsedSeconds.value = todayRecord.studySeconds;
    _lastSavedSeconds = todayRecord.studySeconds;
    return this;
  }

  void start() {
    if (_isRunning) return;
    _isRunning = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      elapsedSeconds.value++;
    });
  }

  void stop() {
    _isRunning = false;
    _timer?.cancel();
    _timer = null;
    _saveToDatabase();
  }

  Future<void> _saveToDatabase() async {
    final recordRepo = Get.find<RecordRepository>();
    final newSeconds = elapsedSeconds.value - _lastSavedSeconds;
    if (newSeconds > 0) {
      await recordRepo.saveToBoth('', studySeconds: newSeconds);
      _lastSavedSeconds = elapsedSeconds.value;
    }
  }

  String get formattedTime {
    final minutes = elapsedSeconds.value ~/ 60;
    final seconds = elapsedSeconds.value % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String get formattedTimeHours {
    final hours = elapsedSeconds.value ~/ 3600;
    final minutes = (elapsedSeconds.value % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}小时${minutes}分钟';
    }
    return '${minutes}分钟';
  }

  @override
  void onClose() {
    stop();
    super.onClose();
  }
}
