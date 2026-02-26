import 'package:shared_preferences/shared_preferences.dart';

class SearchHistoryService {
  SearchHistoryService._();

  static final SearchHistoryService instance = SearchHistoryService._();
  static const _historyKey = 'home_feed_search_history';
  static const _maxItems = 10;

  Future<List<String>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_historyKey) ?? <String>[];
  }

  Future<void> addQuery(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_historyKey) ?? <String>[];
    existing.removeWhere((item) => item.toLowerCase() == trimmed.toLowerCase());
    existing.insert(0, trimmed);

    if (existing.length > _maxItems) {
      existing.removeRange(_maxItems, existing.length);
    }
    await prefs.setStringList(_historyKey, existing);
  }

  Future<void> removeQuery(String query) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_historyKey) ?? <String>[];
    existing.removeWhere((item) => item.toLowerCase() == query.toLowerCase());
    await prefs.setStringList(_historyKey, existing);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }
}
