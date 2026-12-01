import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final connectivityProvider = StreamProvider<bool>((ref) async* {
  bool online(List<ConnectivityResult> r) => !r.contains(ConnectivityResult.none) || r.length > 1;
  yield online(await Connectivity().checkConnectivity());
  yield* Connectivity().onConnectivityChanged.map(online);
});

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(connectivityProvider).value ?? true;
    return Scaffold(
      body: Column(children: [
        if (!online)
          Material(
            color: Theme.of(context).colorScheme.errorContainer,
            child: SafeArea(
              bottom: false,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                child: Row(children: [
                  Icon(Icons.wifi_off, size: 16),
                  SizedBox(width: 8),
                  Expanded(child: Text('You are offline. Downloads still work in My Downloads.', style: TextStyle(fontSize: 12))),
                ]),
              ),
            ),
          ),
        Expanded(child: shell),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'Favorites'),
          NavigationDestination(icon: Icon(Icons.download_outlined), selectedIcon: Icon(Icons.download), label: 'Downloads'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
