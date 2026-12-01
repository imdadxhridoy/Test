import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'config.dart';
import 'models.dart';

class SearchResult {
  SearchResult(this.items, this.totalHits);
  final List<VideoItem> items;
  final int totalHits;
}

class VideoApi {
  VideoApi(this._dio);
  final Dio _dio;

  Future<SearchResult> search(VideoQuery query, {int page = 1}) async {
    final res = await _dio.get('/search', queryParameters: {
      if (query.q.isNotEmpty) 'q': query.q,
      if (query.category.isNotEmpty) 'category': query.category,
      if (query.order.isNotEmpty) 'order': query.order,
      'page': page,
    });
    final data = res.data as Map<String, dynamic>;
    final hits = (data['hits'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
        .map(VideoItem.fromPixabay)
        .where((v) => v.preview != null)
        .toList();
    return SearchResult(hits, (data['totalHits'] ?? 0) as int);
  }
}

final dioProvider = Provider<Dio>((_) => Dio(BaseOptions(
      baseUrl: Config.workerUrl,
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 20),
    )));

final videoApiProvider = Provider((ref) => VideoApi(ref.watch(dioProvider)));

class PagedState {
  const PagedState({this.items = const [], this.loading = false, this.end = false, this.error, this.page = 0});
  final List<VideoItem> items;
  final bool loading, end;
  final Object? error;
  final int page;

  PagedState copyWith({List<VideoItem>? items, bool? loading, bool? end, Object? error, bool clearError = false, int? page}) =>
      PagedState(
        items: items ?? this.items,
        loading: loading ?? this.loading,
        end: end ?? this.end,
        error: clearError ? null : (error ?? this.error),
        page: page ?? this.page,
      );
}

class PagedVideosNotifier extends StateNotifier<PagedState> {
  PagedVideosNotifier(this._api, this.query) : super(const PagedState()) {
    loadMore();
  }
  final VideoApi _api;
  final VideoQuery query;

  Future<void> loadMore() async {
    if (state.loading || state.end) return;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final next = state.page + 1;
      final r = await _api.search(query, page: next);
      if (!mounted) return;
      final seen = state.items.map((e) => e.id).toSet();
      final merged = [...state.items, ...r.items.where((e) => !seen.contains(e.id))];
      state = state.copyWith(
        items: merged,
        page: next,
        loading: false,
        end: r.items.isEmpty || merged.length >= r.totalHits,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(loading: false, error: e);
    }
  }

  Future<void> refresh() async {
    state = const PagedState();
    await loadMore();
  }
}

final pagedVideosProvider = StateNotifierProvider.autoDispose.family<PagedVideosNotifier, PagedState, VideoQuery>(
  (ref, q) {
    final link = ref.keepAlive();
    // Keep recent lists alive briefly so going back is instant.
    Future.delayed(const Duration(minutes: 10), link.close);
    return PagedVideosNotifier(ref.watch(videoApiProvider), q);
  },
);
