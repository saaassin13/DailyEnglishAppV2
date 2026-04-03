import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/book.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../data/services/book_settings.dart';

class LearnTabPage extends StatefulWidget {
  const LearnTabPage({super.key});

  @override
  State<LearnTabPage> createState() => _LearnTabPageState();
}

class _LearnTabPageState extends State<LearnTabPage> {
  Book? _currentBook;
  int _newWordsCount = 0;
  int _reviewCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload when page becomes visible
    _loadData();
  }

  Future<void> _loadData() async {
    final bookSettings = Get.find<BookSettings>();
    final progressRepo = Get.find<ProgressRepository>();

    final book = await bookSettings.getCurrentBook();
    if (book == null) {
      setState(() => _isLoading = false);
      return;
    }

    final newWords = await progressRepo.getNewWords(book.bookId);
    final dueReview = await progressRepo.getDueForReview(book.bookId);

    if (mounted) {
      setState(() {
        _currentBook = book;
        _newWordsCount = newWords.length.clamp(0, 20);
        _reviewCount = dueReview.length;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('学习'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Current book info
            if (_currentBook != null) ...[
              Row(
                children: [
                  const Icon(Icons.book_rounded,
                      size: 20, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _currentBook!.name,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Get.toNamed('/book-list'),
                    child: const Text('查看词库',
                        style: TextStyle(
                            fontSize: 14, color: AppColors.primary)),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
            // No book selected
            if (_currentBook == null) ...[
              _buildNoBookCard(),
              const SizedBox(height: 16),
            ],
            // New words card
            _buildActionCard(
              '新词学习',
              '今日可学习 $_newWordsCount 个新词',
              Icons.school_rounded,
              AppColors.primary,
              _newWordsCount > 0 && _currentBook != null
                  ? () => Get.toNamed('/learn',
                      arguments: {'bookId': _currentBook!.bookId})
                  : null,
            ),
            const SizedBox(height: 16),
            // Review card
            _buildActionCard(
              '复习巩固',
              '今日需复习 $_reviewCount 个单词',
              Icons.refresh_rounded,
              AppColors.warning,
              _reviewCount > 0 && _currentBook != null
                  ? () => Get.toNamed('/review',
                      arguments: {'bookId': _currentBook!.bookId})
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoBookCard() {
    return GestureDetector(
      onTap: () => Get.toNamed('/book-list'),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primary, width: 2),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05), blurRadius: 10)
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.primaryEdu,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.add_rounded,
                  color: AppColors.primary, size: 28),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('选择词库',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w600)),
                  SizedBox(height: 4),
                  Text('点击选择一个词库开始学习',
                      style: TextStyle(
                          fontSize: 14, color: AppColors.textHint)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 18, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(
      String title, String subtitle, IconData icon, Color color, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: onTap != null ? Colors.white : Colors.grey[100],
          borderRadius: BorderRadius.circular(16),
          boxShadow: onTap != null
              ? [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.05), blurRadius: 10)
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: onTap != null
                              ? AppColors.textPrimary
                              : Colors.grey)),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 14,
                          color: onTap != null
                              ? AppColors.textHint
                              : Colors.grey)),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 18, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }
}
