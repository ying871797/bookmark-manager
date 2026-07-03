import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'screens/home_screen.dart';
import 'screens/bookmarks_screen.dart';
import 'screens/tags_screen.dart';
import 'services/sync_service.dart';
import 'utils/constants.dart';

class SelectedTagId extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? id) => state = id;
}

final selectedTagIdProvider = NotifierProvider<SelectedTagId, String?>(SelectedTagId.new);

class CurrentTabIndex extends Notifier<int> {
  @override
  int build() => 0;
  void set(int index) => state = index;
}

final currentTabIndexProvider = NotifierProvider<CurrentTabIndex, int>(CurrentTabIndex.new);

void main() {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  SyncService.instance.start();
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends ConsumerWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(currentTabIndexProvider);

    final screens = [
      const HomeScreen(),
      const BookmarksScreen(),
      const TagsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) {
          ref.read(currentTabIndexProvider.notifier).set(index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.recommend),
            selectedIcon: Icon(Icons.recommend, color: Colors.blue),
            label: '推荐',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark, color: Colors.blue),
            label: '收藏',
          ),
          NavigationDestination(
            icon: Icon(Icons.label_outline),
            selectedIcon: Icon(Icons.label, color: Colors.blue),
            label: '标签',
          ),
        ],
      ),
    );
  }
}
