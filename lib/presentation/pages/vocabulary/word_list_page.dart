import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/word.dart';
import '../../../data/services/audio_service.dart';
import 'vocabulary_controller.dart';

class WordListPage extends GetView<VocabularyController> {
  const WordListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Get.back(),
        ),
        title: Obx(
            () => Text(controller.selectedBook.value?.name ?? '词库')),
      ),
      body: Obx(() {
        if (controller.selectedBook.value == null) {
          return const Center(child: Text('请选择一个词库'));
        }

        return Column(
          children: [
            _buildStatsRow(),
            _buildSearchBar(),
            _buildFilterTabs(),
            Expanded(child: _buildWordList()),
          ],
        );
      }),
    );
  }

  Widget _buildStatsRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Obx(() => Row(
            children: [
              _buildStatCard(
                  '${controller.totalWords.value}', '全部', AppColors.textPrimary),
              const SizedBox(width: 10),
              _buildStatCard(
                  '${controller.newWordsCount.value}', '未学', const Color(0xFF1565C0)),
              const SizedBox(width: 10),
              _buildStatCard(
                  '${controller.learningCount.value}', '学习中', const Color(0xFFE65100)),
              const SizedBox(width: 10),
              _buildStatCard(
                  '${controller.masteredCount.value}', '已掌握', const Color(0xFF2E7D32)),
            ],
          )),
    );
  }

  Widget _buildStatCard(String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceBackground,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: color)),
            const SizedBox(height: 2),
            Text(label,
                style:
                    const TextStyle(fontSize: 10, color: AppColors.textHint)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: TextField(
        onChanged: controller.setSearch,
        decoration: InputDecoration(
          hintText: '搜索单词...',
          hintStyle:
              const TextStyle(fontSize: 14, color: AppColors.textHint),
          prefixIcon: const Icon(Icons.search_rounded,
              size: 18, color: AppColors.textHint),
          filled: true,
          fillColor: AppColors.background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
      ),
    );
  }

  Widget _buildFilterTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Obx(() => Row(
            children: WordFilter.values.map((filter) {
              final isActive = controller.currentFilter.value == filter;
              final label = {
                WordFilter.all: '全部',
                WordFilter.newWords: '未学',
                WordFilter.learning: '学习中',
                WordFilter.mastered: '已掌握',
                WordFilter.favorite: '收藏',
              }[filter]!;

              return GestureDetector(
                onTap: () => controller.setFilter(filter),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: isActive ? AppColors.primary : AppColors.background,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      color:
                          isActive ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          )),
    );
  }

  Widget _buildWordList() {
    return Obx(() {
      return NotificationListener<ScrollNotification>(
        onNotification: (scrollInfo) {
          if (scrollInfo.metrics.pixels >=
                  scrollInfo.metrics.maxScrollExtent - 200 &&
              controller.hasMore.value) {
            controller.loadMore();
          }
          return false;
        },
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: controller.displayedWords.length +
              (controller.hasMore.value ? 1 : 0),
          itemBuilder: (context, index) {
            // Loading indicator at bottom
            if (index == controller.displayedWords.length) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final word = controller.displayedWords[index];
            return _AnimatedListItem(
              index: index,
              child: _buildWordItem(word),
            );
          },
        ),
      );
    });
  }

  Widget _buildWordItem(Word word) {
    final progress = controller.getProgress(word.wordId);
    Color dotColor;
    if (progress?.isMastered ?? false) {
      dotColor = AppColors.mastered;
    } else if (progress != null && !progress.isNew) {
      dotColor = AppColors.learning;
    } else {
      dotColor = AppColors.newWord;
    }

    return _PressableListItem(
      onTap: () {
        Get.toNamed('/word-detail', arguments: word);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFF5F5F5))),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(word.headWord,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                  if (word.ukphone != null)
                    Text('/${word.ukphone}/',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textHint)),
                ],
              ),
            ),
            GestureDetector(
              onTap: () {
                Get.find<AudioService>().playWord(word.headWord, us: true);
              },
              child: const Icon(Icons.volume_up_rounded,
                  size: 14, color: AppColors.textHint),
            ),
            if (progress?.isFavorite ?? false) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () => controller.toggleFavorite(word.wordId),
                child: const Icon(Icons.star_rounded, size: 14, color: Colors.amber),
              ),
            ],
            const SizedBox(width: 8),
            Container(
              width: 8,
              height: 8,
              decoration:
                  BoxDecoration(shape: BoxShape.circle, color: dotColor),
            ),
          ],
        ),
      ),
    );
  }
}

class _PressableListItem extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const _PressableListItem({required this.child, this.onTap});

  @override
  State<_PressableListItem> createState() => _PressableListItemState();
}

class _PressableListItemState extends State<_PressableListItem> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _isPressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 80),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class _AnimatedListItem extends StatefulWidget {
  final int index;
  final Widget child;

  const _AnimatedListItem({required this.index, required this.child});

  @override
  State<_AnimatedListItem> createState() => _AnimatedListItemState();
}

class _AnimatedListItemState extends State<_AnimatedListItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _opacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _slide = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    Future.delayed(Duration(milliseconds: widget.index * 30), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
    );
  }
}
