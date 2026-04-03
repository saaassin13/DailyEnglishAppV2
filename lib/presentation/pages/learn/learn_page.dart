import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'learn_controller.dart';
import '../study/study_page.dart';

class LearnPage extends GetView<LearnController> {
  const LearnPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StudyPage(
      controller: controller,
      config: const StudyPageConfig(
        titlePrefix: '学习',
        completionTitle: '学习完成！',
        completionMessage: '恭喜你完成了今天的新词学习',
        wordLabel: '新学单词',
      ),
    );
  }
}
