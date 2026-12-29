import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'history_item.dart';

class HistoryStore extends ChangeNotifier {
  HistoryStore._();

  static final HistoryStore instance = HistoryStore._();
  static const String _storageKey = 'calcverse_history_v1';

  final List<HistoryItem> _items = [];
  bool _loaded = false;

  List<HistoryItem> get items => List.unmodifiable(_items);

  Future<void> load() async {
    if (_loaded) {
      return;
    }
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
        _items
          ..clear()
          ..addAll(
            decoded
                .whereType<Map>()
                .map((e) => HistoryItem.fromJson(Map<String, dynamic>.from(e))),
          );
      }
    } catch (_) {
      // Leave in-memory list empty if storage is unreadable.
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String encoded = jsonEncode(
        _items.map((item) => item.toJson()).toList(),
      );
      await prefs.setString(_storageKey, encoded);
    } catch (_) {
      // Ignore storage errors so UI stays responsive.
    }
  }

  Future<void> add(HistoryItem item) async {
    _items.add(item);
    notifyListeners();
    await _persist();
  }

  Future<void> deleteAt(int index) async {
    if (index < 0 || index >= _items.length) {
      return;
    }
    _items.removeAt(index);
    notifyListeners();
    await _persist();
  }

  Future<void> clear() async {
    _items.clear();
    notifyListeners();
    await _persist();
  }

  @visibleForTesting
  void resetForTesting() {
    _items.clear();
    _loaded = false;
    notifyListeners();
  }
}
