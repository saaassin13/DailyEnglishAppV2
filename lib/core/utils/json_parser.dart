import 'dart:convert';

class JsonParser {
  static List<Map<String, dynamic>> parseTrans(String jsonStr) {
    try {
      final List<dynamic> list = json.decode(jsonStr);
      return list.cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }

  static List<Map<String, dynamic>> parseSentences(String jsonStr) {
    try {
      final List<dynamic> list = json.decode(jsonStr);
      return list.cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }

  static String getFirstPos(String transJson) {
    final trans = parseTrans(transJson);
    if (trans.isEmpty) return '';
    return trans.first['pos'] ?? '';
  }

  static String getFirstCn(String transJson) {
    final trans = parseTrans(transJson);
    if (trans.isEmpty) return '';
    return trans.first['tranCn'] ?? '';
  }

  static String getTransSummary(String transJson) {
    final trans = parseTrans(transJson);
    return trans.map((t) {
      final pos = t['pos'] ?? '';
      final cn = t['tranCn'] ?? '';
      return pos.isNotEmpty ? '$pos. $cn' : cn;
    }).join('; ');
  }
}
