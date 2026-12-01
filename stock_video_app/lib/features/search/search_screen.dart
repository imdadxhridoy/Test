import 'package:flutter/material.dart';
import '../../core/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/analytics.dart';
import '../../core/models.dart';
import '../../core/storage.dart';
import '../home/video_grid.dart';

const _trendingKeywords = ['aesthetic background', 'cinematic', 'motivation', 'gym', 'christmas', 'city night', 'rain', 'ocean', 'sunset', 'neon', 'fall leaves', 'snow'];

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _ctrl = TextEditingController();
  String? _submitted;
  late List<String> _recent = Store.recentSearches;

  void _submit(String q) {
    q = q.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    Store.addRecentSearch(q);
    Analytics.log('search', {'term': q});
    setState(() {
      _ctrl.text = q;
      _submitted = q;
      _recent = Store.recentSearches;
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onSubmitted: _submit,
          onChanged: (_) {
            if (_submitted != null) setState(() => _submitted = null);
          },
          decoration: InputDecoration(
            hintText: context.tr('search_videos'),
            border: InputBorder.none,
            suffixIcon: _ctrl.text.isEmpty
                ? null
                : IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() {
                      _ctrl.clear();
                      _submitted = null;
                    })),
          ),
        ),
      ),
      body: _submitted != null
          ? CustomScrollView(slivers: [VideoGridSliver(query: VideoQuery(q: _submitted!), emptyText: context.tr('no_videos_for', {'q': _submitted!}))])
          : ListView(padding: const EdgeInsets.all(16), children: [
              if (_recent.isNotEmpty) ...[
                Row(children: [
                  Text(context.tr('recent'), style: const TextStyle(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  TextButton(
                      onPressed: () {
                        Store.clearRecentSearches();
                        setState(() => _recent = []);
                      },
                      child: Text(context.tr('clear'))),
                ]),
                for (final r in _recent)
                  ListTile(dense: true, leading: const Icon(Icons.history), title: Text(r), onTap: () => _submit(r)),
                const SizedBox(height: 16),
              ],
              Text(context.tr('trending_keywords'), style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in _trendingKeywords) ActionChip(label: Text(k), onPressed: () => _submit(k)),
              ]),
            ]),
    );
  }
}
