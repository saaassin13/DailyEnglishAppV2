import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/book.dart';
import '../../../data/services/book_settings.dart';
import '../home/home_controller.dart';
import 'vocabulary_controller.dart';

class BookListPage extends GetView<VocabularyController> {
  const BookListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Get.back(),
        ),
        title: const Text('词库'),
      ),
      body: Obx(() {
        if (controller.books.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('选择一个词库开始学习',
                  style: TextStyle(fontSize: 13, color: AppColors.textHint)),
              const SizedBox(height: 16),
              ...controller.categories
                  .map((category) => _buildCategorySection(category)),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildCategorySection(String category) {
    final books = controller.getBooksByCategory(category);
    if (books.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(category,
            style: const TextStyle(
                fontSize: 13,
                color: AppColors.textHint,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 10),
        ...books.map((book) => _buildBookCard(book)),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildBookCard(Book book) {
    final bookSettings = Get.find<BookSettings>();
    final isCurrentBook = bookSettings.currentBookId == book.bookId;

    return GestureDetector(
      onTap: () => _onBookTap(book),
      onLongPress: () => _showSetCurrentDialog(book),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isCurrentBook ? AppColors.primaryEdu : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: isCurrentBook
              ? Border.all(color: AppColors.primary, width: 2)
              : null,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05), blurRadius: 10)
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isCurrentBook
                    ? AppColors.primary.withOpacity(0.15)
                    : AppColors.primaryEdu,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.book_rounded,
                  color: isCurrentBook
                      ? AppColors.primary
                      : AppColors.textHint),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(book.name,
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: isCurrentBook
                                    ? AppColors.primary
                                    : AppColors.textPrimary)),
                      ),
                      if (isCurrentBook)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text('正在学习',
                              style: TextStyle(
                                  fontSize: 10, color: Colors.white)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _buildTag('${book.totalWords} 词',
                          const Color(0xFFF5F5F5), AppColors.textSecondary),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textHint),
          ],
        ),
      ),
    );
  }

  Future<void> _onBookTap(Book book) async {
    // Tap: just view word list
    controller.selectBook(book);
    Get.toNamed('/word-list');
  }

  Future<void> _showSetCurrentDialog(Book book) async {
    final bookSettings = Get.find<BookSettings>();
    final isCurrentBook = bookSettings.currentBookId == book.bookId;

    if (isCurrentBook) return; // Already current book

    final result = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('切换词库'),
        content: Text('将「${book.name}」设为当前学习词库？'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if (result == true) {
      await bookSettings.setCurrentBook(book.bookId);

      // Refresh home controller
      if (Get.isRegistered<HomeController>()) {
        await Get.find<HomeController>().loadData();
      }

      // Refresh this page
      controller.loadBooks();

      Get.snackbar(
        '已切换',
        '当前词库: ${book.name}',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Widget _buildTag(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
          color: bg, borderRadius: BorderRadius.circular(4)),
      child: Text(text, style: TextStyle(fontSize: 10, color: fg)),
    );
  }
}
