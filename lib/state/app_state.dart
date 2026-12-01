import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/dhikr_item.dart';

/// One highlighted character range `[start, end)` within a single mutoon
/// text block, painted in `kHighlightColors[colorIndex]`.
class TextHighlight {
  final int start;
  final int end;
  final int colorIndex;
  const TextHighlight(this.start, this.end, this.colorIndex);

  Map<String, dynamic> toJson() => {'s': start, 'e': end, 'c': colorIndex};
  static TextHighlight fromJson(Map<String, dynamic> json) =>
      TextHighlight(json['s'] as int, json['e'] as int, json['c'] as int);

  @override
  bool operator ==(Object other) =>
      other is TextHighlight &&
      start == other.start &&
      end == other.end &&
      colorIndex == other.colorIndex;

  @override
  int get hashCode => Object.hash(start, end, colorIndex);
}

/// Holds favorites, per-item repetition progress, recently-read ids and
/// simple personalization settings. Everything is local to the device —
/// no account, no server, no tracking of religious usage.
class AppState extends ChangeNotifier {
  AppState(this._prefs);

  final SharedPreferences _prefs;

  static const _kFavorites = 'favorites';
  static const _kRecent = 'recent';
  static const _kTextScale = 'text_scale';
  static const _kHaptics = 'haptics';
  static const _kDarkMode = 'dark_mode';
  static const _kQuranLastPage = 'quran_last_page';
  static const _kQuranBookmarks = 'quran_bookmarks';
  static const _kMutoonHighlights = 'mutoon_text_highlights';

  Set<String> _favorites = {};
  List<String> _recent = [];
  final Map<String, int> _progress = {};
  double _textScale = 1.0;
  bool _haptics = true;
  bool _darkMode = true;
  int? _quranLastPage;
  Set<int> _quranBookmarks = {};
  final Map<String, List<TextHighlight>> _mutoonHighlights = {};

  Set<String> get favorites => _favorites;
  List<String> get recent => _recent;
  double get textScale => _textScale;
  bool get haptics => _haptics;
  bool get darkMode => _darkMode;
  int? get quranLastPage => _quranLastPage;
  Set<int> get quranBookmarks => _quranBookmarks;

  static Future<AppState> create() async {
    final prefs = await SharedPreferences.getInstance();
    final state = AppState(prefs);
    state._favorites = (prefs.getStringList(_kFavorites) ?? []).toSet();
    state._recent = prefs.getStringList(_kRecent) ?? [];
    state._textScale = prefs.getDouble(_kTextScale) ?? 1.0;
    state._haptics = prefs.getBool(_kHaptics) ?? true;
    state._darkMode = prefs.getBool(_kDarkMode) ?? true;
    state._quranLastPage = prefs.getInt(_kQuranLastPage);
    state._quranBookmarks =
        (prefs.getStringList(_kQuranBookmarks) ?? []).map(int.parse).toSet();
    final rawHighlights = prefs.getString(_kMutoonHighlights);
    if (rawHighlights != null) {
      final decoded = jsonDecode(rawHighlights) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        state._mutoonHighlights[entry.key] = (entry.value as List<dynamic>)
            .map((e) => TextHighlight.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    }
    return state;
  }

  bool isFavorite(String itemId) => _favorites.contains(itemId);

  void toggleFavorite(String itemId) {
    if (_favorites.contains(itemId)) {
      _favorites.remove(itemId);
    } else {
      _favorites.add(itemId);
    }
    _prefs.setStringList(_kFavorites, _favorites.toList());
    notifyListeners();
  }

  void markRecent(String itemId) {
    _recent.remove(itemId);
    _recent.insert(0, itemId);
    if (_recent.length > 50) _recent = _recent.sublist(0, 50);
    _prefs.setStringList(_kRecent, _recent);
    notifyListeners();
  }

  int progressFor(String itemId) => _progress[itemId] ?? 0;

  /// Advances the counter for [item] and returns the new count.
  /// Caps at the target repeat count so the completed state (e.g. "1/1")
  /// stays visible instead of silently snapping back to 0.
  int advance(DhikrItem item) {
    final current = _progress[item.id] ?? 0;
    if (!item.repeatCount.isOpen && current >= item.repeatCount.n) {
      return current;
    }
    final next = current + 1;
    _progress[item.id] = next;
    notifyListeners();
    return next;
  }

  void resetProgress(String itemId) {
    _progress[itemId] = 0;
    notifyListeners();
  }

  void setTextScale(double value) {
    _textScale = value;
    _prefs.setDouble(_kTextScale, value);
    notifyListeners();
  }

  void setHaptics(bool value) {
    _haptics = value;
    _prefs.setBool(_kHaptics, value);
    notifyListeners();
  }

  void setDarkMode(bool value) {
    _darkMode = value;
    _prefs.setBool(_kDarkMode, value);
    notifyListeners();
  }

  void setQuranLastPage(int page) {
    _quranLastPage = page;
    _prefs.setInt(_kQuranLastPage, page);
    notifyListeners();
  }

  bool isQuranPageBookmarked(int page) => _quranBookmarks.contains(page);

  void toggleQuranBookmark(int page) {
    if (_quranBookmarks.contains(page)) {
      _quranBookmarks.remove(page);
    } else {
      _quranBookmarks.add(page);
    }
    _prefs.setStringList(_kQuranBookmarks, _quranBookmarks.map((e) => e.toString()).toList());
    notifyListeners();
  }

  // Returns the SAME list instance across calls for a given blockKey until
  // that block's highlights actually change — a watcher using
  // context.select relies on this reference stability to skip rebuilding
  // when some *other* block's highlights changed, instead of re-wrapping
  // (and so always returning a "new" list) on every call.
  List<TextHighlight> highlightsFor(String blockKey) =>
      _mutoonHighlights[blockKey] ?? const [];

  // The live text selection a mutoon reader screen's persistent color bar
  // should act on, reported by whichever HighlightableText block currently
  // has a non-collapsed selection. A screen-level bar (rather than the
  // platform text-selection toolbar) is the reliable way to offer a color
  // picker on mobile web: on a real phone, selecting text there is native
  // browser selection, so the browser shows its own floating menu (e.g. a
  // "Translate" bubble) over the selection instead of our painted toolbar.
  String? _activeHighlightBlockKey;
  TextSelection? _activeHighlightSelection;

  String? get activeHighlightBlockKey => _activeHighlightBlockKey;
  TextSelection? get activeHighlightSelection => _activeHighlightSelection;

  /// Called from a block's `onSelectionChanged`. Keeps the widest
  /// non-collapsed selection seen for [blockKey] since the last clear, so a
  /// stray later event that re-selects a single word (the same mobile
  /// "ghost click"/desktop right-click quirk `_toolbarSelection` guards
  /// against) can't quietly shrink what the user actually dragged out.
  void reportSelectionChange(String blockKey, TextSelection selection) {
    if (selection.isCollapsed) {
      if (_activeHighlightBlockKey == blockKey) {
        _activeHighlightBlockKey = null;
        _activeHighlightSelection = null;
        notifyListeners();
      }
      return;
    }
    final current = _activeHighlightSelection;
    if (_activeHighlightBlockKey == blockKey &&
        current != null &&
        (current.end - current.start) >= (selection.end - selection.start)) {
      return;
    }
    _activeHighlightBlockKey = blockKey;
    _activeHighlightSelection = selection;
    notifyListeners();
  }

  void clearActiveHighlightSelection() {
    if (_activeHighlightBlockKey == null) return;
    _activeHighlightBlockKey = null;
    _activeHighlightSelection = null;
    notifyListeners();
  }

  /// Paints `[start, end)` in `kHighlightColors[colorIndex]`, trimming away
  /// any part of an existing highlight it overlaps so ranges never overlap.
  void addTextHighlight(String blockKey, int start, int end, int colorIndex) {
    final trimmed = _trimOverlaps(_mutoonHighlights[blockKey] ?? [], start, end);
    trimmed.add(TextHighlight(start, end, colorIndex));
    _mutoonHighlights[blockKey] = List.unmodifiable(trimmed);
    _saveMutoonHighlights();
    notifyListeners();
  }

  /// Removes whatever highlighted ranges overlap `[start, end)` (trimming
  /// their non-overlapping remainder instead of dropping them outright).
  void removeTextHighlight(String blockKey, int start, int end) {
    final existing = _mutoonHighlights[blockKey];
    if (existing == null || existing.isEmpty) return;
    _mutoonHighlights[blockKey] = List.unmodifiable(_trimOverlaps(existing, start, end));
    _saveMutoonHighlights();
    notifyListeners();
  }

  List<TextHighlight> _trimOverlaps(List<TextHighlight> ranges, int start, int end) {
    final result = <TextHighlight>[];
    for (final r in ranges) {
      if (r.end <= start || r.start >= end) {
        result.add(r);
        continue;
      }
      if (r.start < start) result.add(TextHighlight(r.start, start, r.colorIndex));
      if (r.end > end) result.add(TextHighlight(end, r.end, r.colorIndex));
    }
    return result;
  }

  void _saveMutoonHighlights() {
    final encoded = jsonEncode(_mutoonHighlights.map(
      (key, value) => MapEntry(key, value.map((h) => h.toJson()).toList()),
    ));
    _prefs.setString(_kMutoonHighlights, encoded);
  }
}
