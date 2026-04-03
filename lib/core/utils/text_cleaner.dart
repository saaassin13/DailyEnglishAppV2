class TextCleaner {
  static String clean(String? text) {
    if (text == null || text.isEmpty) return '';

    String result = text.trim();
    result = result.replaceAll(RegExp(r'\s+'), ' ');
    return result.trim();
  }

  static String cleanPhrase(String? text) {
    if (text == null || text.isEmpty) return '';

    String result = text.trim();
    result = result.replaceFirst(RegExp(r'^[;；,，.。…]+'), '');
    result = result.replaceFirst(RegExp(r'[;；,，.。…]+$'), '');
    return result.trim();
  }

  static String cleanSentence(String? text) {
    if (text == null || text.isEmpty) return '';

    String result = text.trim();
    // 移除开头的省略号（英文...和中文…）
    result = result.replaceFirst(RegExp(r'^[.]{3,}'), '');
    result = result.replaceFirst(RegExp(r'^…+'), '');
    // 移除结尾的省略号
    result = result.replaceFirst(RegExp(r'[.]{3,}$'), '');
    result = result.replaceFirst(RegExp(r'…+$'), '');
    // 清理多余的空格
    result = result.trim();
    return result;
  }
}
