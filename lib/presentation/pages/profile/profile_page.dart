import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:isar/isar.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_helper.dart';
import '../../../data/services/book_settings.dart';
import '../../../data/services/backup_service.dart';
import '../../../data/models/book.dart';
import '../../../data/repositories/book_repository.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../data/repositories/record_repository.dart';
import '../home/home_controller.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  void refreshData() {
    _loadSettings();
    _loadOverview();
  }
  Book? _currentBook;
  int _dailyWords = 20;
  int _learnOrder = 0; // 0=顺序, 1=随机

  // 学习概览数据
  int _totalStudySeconds = 0;
  int _maxStreak = 0;
  int _totalWordsLearned = 0;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _loadOverview();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadSettings();
    _loadOverview();
  }

  Future<void> _loadSettings() async {
    final bookSettings = Get.find<BookSettings>();
    final book = await bookSettings.getCurrentBook();

    final prefs = await SharedPreferences.getInstance();
    final dailyWords = prefs.getInt('daily_words_count') ?? 20;
    final learnOrder = prefs.getInt('learn_order') ?? 1;

    if (mounted) {
      setState(() {
        _currentBook = book;
        _dailyWords = dailyWords;
        _learnOrder = learnOrder;
      });
    }
  }

  Future<void> _loadOverview() async {
    final recordRepo = Get.find<RecordRepository>();
    final bookRepo = Get.find<BookRepository>();
    final progressRepo = Get.find<ProgressRepository>();

    // 总学习时长（DB记录已包含今日数据，无需额外加 timer）
    final allRecords = await recordRepo.getLastNDays(365);
    _totalStudySeconds = allRecords.fold(0, (sum, r) => sum + r.studySeconds);

    // 最大连续签到天数
    final studyDays = await recordRepo.getStudyDays();
    _maxStreak = DateHelper.calculateMaxStreak(studyDays);

    // 总学习单词数（所有词库）
    final books = await bookRepo.getAll();
    int totalLearned = 0;
    for (final book in books) {
      final stats = await progressRepo.getStats(book.bookId);
      totalLearned += (stats['learning'] ?? 0) + (stats['mastered'] ?? 0);
    }
    _totalWordsLearned = totalLearned;

    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的'),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 20),

          // 学习概览
          _buildSection(
            '学习概览',
            [
              _buildOverviewTile(
                Icons.timer_outlined,
                '总学习时长',
                _formatStudyTime(_totalStudySeconds),
              ),
              _buildOverviewTile(
                Icons.local_fire_department_outlined,
                '最大连续签到',
                '$_maxStreak 天',
              ),
              _buildOverviewTile(
                Icons.book_outlined,
                '总学习单词数',
                '$_totalWordsLearned 个',
              ),
            ],
          ),

          const SizedBox(height: 16),

          _buildSection(
            '学习设置',
            [
              _buildSettingTile(
                Icons.book_rounded,
                '当前词库',
                _currentBook?.name ?? '未选择',
                onTap: () =>
                    Get.toNamed('/book-list')?.then((_) => _loadSettings()),
              ),
              _buildSettingTile(
                Icons.format_list_numbered_rounded,
                '每日新词数量',
                '$_dailyWords 个',
                onTap: () => _showDailyWordsDialog(),
              ),
              _buildSettingTile(
                _learnOrder == 0
                    ? Icons.format_list_numbered_rounded
                    : Icons.shuffle_rounded,
                '学习顺序',
                _learnOrder == 0 ? '顺序学习' : '随机学习',
                onTap: () => _showLearnOrderDialog(),
              ),
            ],
          ),

          const SizedBox(height: 16),

          _buildSection(
            '数据管理',
            [
              _buildSettingTile(
                Icons.upload_rounded,
                '备份数据',
                '导出所有学习数据和设置',
                onTap: () => _exportBackup(),
              ),
              _buildSettingTile(
                Icons.download_rounded,
                '恢复数据',
                '从备份文件恢复数据',
                onTap: () => _importBackup(),
              ),
            ],
          ),

          const SizedBox(height: 16),

          _buildSection(
            '关于',
            [
              _buildSettingTile(
                Icons.info_outline_rounded,
                '版本',
                '1.0.0',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(title,
              style: const TextStyle(fontSize: 13, color: AppColors.textHint)),
        ),
        const SizedBox(height: 8),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildSettingTile(IconData icon, String title, String subtitle,
      {VoidCallback? onTap}) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: const TextStyle(fontSize: 15)),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 13, color: AppColors.textHint)),
      trailing: onTap != null
          ? const Icon(Icons.chevron_right_rounded, color: AppColors.textHint)
          : null,
      onTap: onTap,
    );
  }

  Widget _buildOverviewTile(IconData icon, String title, String value) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: const TextStyle(fontSize: 15)),
      trailing: Text(value,
          style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary)),
    );
  }

  String _formatStudyTime(int seconds) {
    if (seconds == 0) return '0分钟';
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) {
      return '$hours小时${minutes}分钟';
    }
    return '$minutes分钟';
  }

  void _showDailyWordsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('每日新词数量'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [10, 15, 20, 30, 50].map((count) {
            return RadioListTile<int>(
              title: Text('$count 个'),
              value: count,
              groupValue: _dailyWords,
              onChanged: (value) async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setInt('daily_words_count', value!);
                setState(() => _dailyWords = value);
                Navigator.pop(context);
                if (Get.isRegistered<HomeController>()) {
                  Get.find<HomeController>().loadData();
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showLearnOrderDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('学习顺序'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<int>(
              title: const Text('顺序学习'),
              subtitle: const Text('按词库顺序挑选新词'),
              value: 0,
              groupValue: _learnOrder,
              onChanged: (value) async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setInt('learn_order', value!);
                setState(() => _learnOrder = value);
                Navigator.pop(context);
                if (Get.isRegistered<HomeController>()) {
                  Get.find<HomeController>().loadData();
                }
              },
            ),
            RadioListTile<int>(
              title: const Text('随机学习'),
              subtitle: const Text('随机挑选新词'),
              value: 1,
              groupValue: _learnOrder,
              onChanged: (value) async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setInt('learn_order', value!);
                setState(() => _learnOrder = value);
                Navigator.pop(context);
                if (Get.isRegistered<HomeController>()) {
                  Get.find<HomeController>().loadData();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportBackup() async {
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('备份数据'),
          content: const Text('将导出所有学习数据和设置，确定备份吗？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('确认备份'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      final backupService = Get.find<BackupService>();
      final isar = Get.find<Isar>();

      final now = DateTime.now();
      final dateStr =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
          '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
      final fileName = 'english_backup_$dateStr.json';

      // Let user pick directory via system file picker
      final dir = await FilePicker.platform.getDirectoryPath(
        dialogTitle: '选择备份保存位置',
      );
      if (dir == null) return;

      // Show loading dialog
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 20),
                Text('正在备份...'),
              ],
            ),
          ),
        );
      }

      // Stream write directly to file to avoid OOM
      final filePath = '$dir/$fileName';
      await backupService.exportBackupToFile(isar, filePath);

      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('备份已保存')),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('备份失败: $e')),
        );
      }
    }
  }

  Future<void> _importBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result == null || result.files.single.path == null) return;

      final file = File(result.files.single.path!);
      final jsonString = await file.readAsString();

      final backupService = Get.find<BackupService>();
      final summary = backupService.parseSummary(jsonString);

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('恢复数据'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('备份日期: ${_formatBackupDate(summary.exportedAt)}'),
              Text('词库数量: ${summary.booksCount} 个'),
              Text('单词总量: ${summary.wordsCount} 个'),
              Text('学习天数: ${summary.studyDaysCount} 天'),
              const SizedBox(height: 12),
              const Text(
                '恢复将覆盖当前所有数据，确定继续吗？',
                style: TextStyle(color: Colors.red),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('确认恢复'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      final isar = Get.find<Isar>();
      await backupService.importBackup(isar, jsonString);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('数据恢复成功')),
        );
        refreshData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('恢复失败: $e')),
        );
      }
    }
  }

  String _formatBackupDate(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate);
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoDate;
    }
  }
}
