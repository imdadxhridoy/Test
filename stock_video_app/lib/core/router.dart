import 'package:go_router/go_router.dart';
import '../features/editor/editor_screen.dart';
import '../core/models.dart';
import '../features/ai/ai_screen.dart';
import '../features/home/home_screen.dart';
import '../features/library/downloads_screen.dart';
import '../features/library/favorites_screen.dart';
import '../features/preview/preview_screen.dart';
import '../features/search/search_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shell/shell.dart';

final router = GoRouter(
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, __, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/', builder: (_, __) => const HomeScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/favorites', builder: (_, __) => const FavoritesScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/downloads', builder: (_, __) => const DownloadsScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/ai', builder: (_, __) => const AiScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen())]),
      ],
    ),
    GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
    GoRoute(path: '/editor', builder: (_, s) => EditorScreen(item: s.extra as VideoItem)),
    GoRoute(path: '/preview', builder: (_, s) => PreviewScreen(args: s.extra as PreviewArgs)),
  ],
);
