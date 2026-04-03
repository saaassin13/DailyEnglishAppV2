import 'package:get/get.dart';
import '../../../data/models/book.dart';
import '../../../data/models/word.dart';
import '../../../data/models/word_progress.dart';
import '../../../data/repositories/book_repository.dart';
import '../../../data/repositories/word_repository.dart';
import '../../../data/repositories/progress_repository.dart';

enum WordFilter { all, newWords, learning, mastered, favorite }

enum SortBy { alpha, time, familiarity }

class VocabularyController extends GetxController {
  final _bookRepo = Get.find<BookRepository>();
  final _wordRepo = Get.find<WordRepository>();
  final _progressRepo = Get.find<ProgressRepository>();

  final books = <Book>[].obs;
  final categories = <String>[].obs;

  final selectedBook = Rx<Book?>(null);

  // Pagination
  static const int pageSize = 50;
  final allWords = <Word>[].obs;
  final displayedWords = <Word>[].obs;
  final currentPage = 0.obs;
  final hasMore = true.obs;
  final isLoadingMore = false.obs;

  final progressMap = <String, WordProgress>{}.obs;

  final currentFilter = WordFilter.all.obs;
  final currentSort = SortBy.alpha.obs;
  final searchQuery = ''.obs;

  // Stats
  final totalWords = 0.obs;
  final newWordsCount = 0.obs;
  final learningCount = 0.obs;
  final masteredCount = 0.obs;

  @override
  void onInit() {
    super.onInit();
    loadBooks();
  }

  Future<void> loadBooks() async {
    books.value = await _bookRepo.getAll();
    final cats = await _bookRepo.getCategories();
    categories.value = cats;
  }

  List<Book> getBooksByCategory(String category) {
    return books.where((b) => b.category == category).toList();
  }

  Future<void> selectBook(Book book) async {
    selectedBook.value = book;
    await loadWords(book.bookId);
  }

  Future<void> loadWords(String bookId) async {
    // Load all words (but only display paginated)
    allWords.value = await _wordRepo.getByBookId(bookId);

    // Load all progress for stats
    final progressList = await _progressRepo.getByBookId(bookId);
    progressMap.clear();
    for (final p in progressList) {
      progressMap[p.wordId] = p;
    }

    // Calculate stats
    _updateStats();

    // Reset pagination and apply filter
    currentPage.value = 0;
    _applyFilter(reset: true);
  }

  void _updateStats() {
    totalWords.value = allWords.length;
    newWordsCount.value =
        allWords.where((w) => progressMap[w.wordId]?.isNew ?? true).length;
    learningCount.value = allWords.where((w) {
      final p = progressMap[w.wordId];
      return p != null && !p.isNew && !p.isMastered;
    }).length;
    masteredCount.value = allWords
        .where((w) => progressMap[w.wordId]?.isMastered ?? false)
        .length;
  }

  void setFilter(WordFilter filter) {
    currentFilter.value = filter;
    _applyFilter(reset: true);
  }

  void setSort(SortBy sort) {
    currentSort.value = sort;
    _applyFilter(reset: true);
  }

  void setSearch(String query) {
    searchQuery.value = query;
    _applyFilter(reset: true);
  }

  List<Word> _filteredAndSorted = [];

  void _applyFilter({bool reset = false}) {
    var result = allWords.toList();

    // Apply search
    if (searchQuery.value.isNotEmpty) {
      result = result
          .where((w) => w.headWord
              .toLowerCase()
              .contains(searchQuery.value.toLowerCase()))
          .toList();
    }

    // Apply filter
    switch (currentFilter.value) {
      case WordFilter.newWords:
        result = result.where((w) {
          final p = progressMap[w.wordId];
          return p?.isNew ?? true;
        }).toList();
      case WordFilter.learning:
        result = result.where((w) {
          final p = progressMap[w.wordId];
          return p != null && !p.isNew && !p.isMastered;
        }).toList();
      case WordFilter.mastered:
        result = result.where((w) {
          final p = progressMap[w.wordId];
          return p?.isMastered ?? false;
        }).toList();
      case WordFilter.favorite:
        result = result.where((w) {
          final p = progressMap[w.wordId];
          return p?.isFavorite ?? false;
        }).toList();
      case WordFilter.all:
        break;
    }

    // Apply sort
    switch (currentSort.value) {
      case SortBy.alpha:
        result.sort((a, b) =>
            a.headWord.toLowerCase().compareTo(b.headWord.toLowerCase()));
      case SortBy.time:
        result.sort((a, b) => a.wordRank.compareTo(b.wordRank));
      case SortBy.familiarity:
        result.sort((a, b) {
          final pa = progressMap[a.wordId]?.familiarity ?? 0;
          final pb = progressMap[b.wordId]?.familiarity ?? 0;
          return pb.compareTo(pa);
        });
    }

    _filteredAndSorted = result;

    // Reset pagination
    if (reset) {
      currentPage.value = 0;
      displayedWords.clear();
    }

    // Load first page
    _loadNextPage();
  }

  void _loadNextPage() {
    final start = currentPage.value * pageSize;
    final end = (start + pageSize).clamp(0, _filteredAndSorted.length);

    if (start >= _filteredAndSorted.length) {
      hasMore.value = false;
      return;
    }

    final newItems = _filteredAndSorted.sublist(start, end);
    displayedWords.addAll(newItems);
    hasMore.value = end < _filteredAndSorted.length;
  }

  void loadMore() {
    if (isLoadingMore.value || !hasMore.value) return;

    isLoadingMore.value = true;
    currentPage.value++;
    _loadNextPage();
    isLoadingMore.value = false;
  }

  WordProgress? getProgress(String wordId) {
    return progressMap[wordId];
  }

  Future<void> toggleFavorite(String wordId) async {
    final progress = progressMap[wordId];
    if (progress == null) return;

    progress.isFavorite = !progress.isFavorite;
    await _progressRepo.update(progress);
    progressMap[wordId] = progress;

    // If currently viewing favorites and unfavorited, refresh the list
    if (currentFilter.value == WordFilter.favorite && !progress.isFavorite) {
      _applyFilter(reset: true);
    }

    _updateStats();
  }
}
