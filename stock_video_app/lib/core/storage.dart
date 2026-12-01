import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter_riverpod/legacy.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models.dart';

/// Local persistence (Hive). Values are JSON strings so no adapters are needed.
class Store {
  static late Box _prefs, _favs, _downs;

  static Future<void> init() async {
    await Hive.initFlutter();
    _prefs = await Hive.openBox('prefs');
    _favs = await Hive.openBox('favorites');
    _downs = await Hive.openBox('downloads');
    _prefs.put('sessions', sessions + 1);
  }

  static int get sessions => _prefs.get('sessions', defaultValue: 0) as int;
  static bool get adsRemoved => _prefs.get('adsRemoved', defaultValue: false) as bool;
  static set adsRemoved(bool v) => _prefs.put('adsRemoved', v);
  static int get downloadCount => _prefs.get('downloadCount', defaultValue: 0) as int;
  static set downloadCount(int v) => _prefs.put('downloadCount', v);
  static String? get language => _prefs.get('lang') as String?;
  static set language(String? v) => v == null ? _prefs.delete('lang') : _prefs.put('lang', v);
  /// Random anonymous id used only to rate-limit AI requests.
  static String get deviceId {
    var id = _prefs.get('deviceId') as String?;
    if (id == null) {
      final r = Random.secure();
      id = List.generate(32, (_) => r.nextInt(16).toRadixString(16)).join();
      _prefs.put('deviceId', id);
    }
    return id;
  }

  static bool get reviewPrompted => _prefs.get('reviewPrompted', defaultValue: false) as bool;
  static set reviewPrompted(bool v) => _prefs.put('reviewPrompted', v);

  static List<String> get recentSearches => List<String>.from(_prefs.get('recent', defaultValue: <String>[]) as List);
  static void addRecentSearch(String q) {
    final list = recentSearches..removeWhere((e) => e.toLowerCase() == q.toLowerCase());
    list.insert(0, q);
    _prefs.put('recent', list.take(10).toList());
  }

  static void clearRecentSearches() => _prefs.put('recent', <String>[]);

  static List<VideoItem> loadFavorites() => _favs.values
      .map((e) => VideoItem.fromJson(jsonDecode(e as String) as Map<String, dynamic>))
      .toList()
      .reversed
      .toList();
  static void putFavorite(VideoItem v) => _favs.put(v.id, jsonEncode(v.toJson()));
  static void removeFavorite(int id) => _favs.delete(id);

  static List<DownloadedVideo> loadDownloads() {
    final out = <DownloadedVideo>[];
    for (final e in _downs.values) {
      try {
        final d = DownloadedVideo.fromJson(jsonDecode(e as String) as Map<String, dynamic>);
        if (File(d.path).existsSync()) out.add(d);
      } catch (_) {}
    }
    out.sort((a, b) => b.at.compareTo(a.at));
    return out;
  }

  static void putDownload(DownloadedVideo d) => _downs.put(d.item.id, d.encode());
  static void removeDownload(int id) => _downs.delete(id);
}

class FavoritesNotifier extends StateNotifier<List<VideoItem>> {
  FavoritesNotifier() : super(Store.loadFavorites());
  bool isFav(int id) => state.any((e) => e.id == id);
  void toggle(VideoItem v) {
    if (isFav(v.id)) {
      Store.removeFavorite(v.id);
      state = state.where((e) => e.id != v.id).toList();
    } else {
      Store.putFavorite(v);
      state = [v, ...state];
    }
  }
}

final favoritesProvider = StateNotifierProvider<FavoritesNotifier, List<VideoItem>>((_) => FavoritesNotifier());

class DownloadsNotifier extends StateNotifier<List<DownloadedVideo>> {
  DownloadsNotifier() : super(Store.loadDownloads());
  void add(DownloadedVideo d) {
    Store.putDownload(d);
    state = [d, ...state.where((e) => e.item.id != d.item.id)];
  }

  Future<void> remove(DownloadedVideo d) async {
    Store.removeDownload(d.item.id);
    try {
      final f = File(d.path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
    state = state.where((e) => e.item.id != d.item.id).toList();
  }
}

final downloadsProvider = StateNotifierProvider<DownloadsNotifier, List<DownloadedVideo>>((_) => DownloadsNotifier());

class AdsRemovedNotifier extends StateNotifier<bool> {
  AdsRemovedNotifier() : super(Store.adsRemoved);
  void set(bool v) {
    Store.adsRemoved = v;
    state = v;
  }
}

final adsRemovedProvider = StateNotifierProvider<AdsRemovedNotifier, bool>((_) => AdsRemovedNotifier());
