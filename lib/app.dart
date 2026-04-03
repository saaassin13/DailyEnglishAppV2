import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'core/theme/app_theme.dart';
import 'bindings/home_binding.dart';
import 'bindings/learn_binding.dart';
import 'bindings/review_binding.dart';
import 'bindings/vocabulary_binding.dart';
import 'bindings/statistics_binding.dart';
import 'presentation/pages/home/home_page.dart';
import 'presentation/pages/learn/learn_page.dart';
import 'presentation/pages/review/review_page.dart';
import 'presentation/pages/vocabulary/book_list_page.dart';
import 'presentation/pages/vocabulary/word_list_page.dart';
import 'presentation/pages/vocabulary/word_detail_page.dart';
import 'presentation/pages/statistics/statistics_page.dart';
import 'presentation/pages/profile/profile_page.dart';
import 'presentation/pages/home/home_controller.dart';
import 'presentation/pages/vocabulary/vocabulary_controller.dart';
import 'presentation/pages/statistics/statistics_controller.dart';
import 'presentation/widgets/bottom_nav.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Daily English',
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      getPages: [
        GetPage(
          name: '/',
          page: () => const MainScreen(),
          binding: HomeBinding(),
        ),
        GetPage(
          name: '/learn',
          page: () => const LearnPage(),
          binding: LearnBinding(),
        ),
        GetPage(
          name: '/review',
          page: () => const ReviewPage(),
          binding: ReviewBinding(),
        ),
        GetPage(
          name: '/book-list',
          page: () => const BookListPage(),
          binding: VocabularyBinding(),
        ),
        GetPage(
          name: '/word-list',
          page: () => const WordListPage(),
          binding: VocabularyBinding(),
        ),
        GetPage(
          name: '/word-detail',
          page: () => const WordDetailPage(),
        ),
        GetPage(
          name: '/statistics',
          page: () => const StatisticsPage(),
          binding: StatisticsBinding(),
        ),
      ],
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  final _profileKey = GlobalKey<State<ProfilePage>>();

  @override
  void initState() {
    super.initState();
    _initControllers();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      Get.find<HomeController>().needsRefresh.value = true;
    }
  }

  void _initControllers() {
    if (!Get.isRegistered<HomeController>()) {
      Get.lazyPut(() => HomeController());
    }
    if (!Get.isRegistered<VocabularyController>()) {
      Get.lazyPut(() => VocabularyController());
    }
    if (!Get.isRegistered<StatisticsController>()) {
      Get.lazyPut(() => StatisticsController());
    }
  }

  void _onTabTapped(int index) {
    setState(() => _currentIndex = index);
    if (index == 0) {
      final home = Get.find<HomeController>();
      if (home.needsRefresh.value) home.loadData();
    } else if (index == 2) {
      final stats = Get.find<StatisticsController>();
      if (stats.needsRefresh.value) stats.loadStats();
    } else if (index == 3) {
      (_profileKey.currentState as dynamic)?.refreshData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          const HomePage(),
          const BookListPage(),
          const StatisticsPage(),
          ProfilePage(key: _profileKey),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
    );
  }
}
