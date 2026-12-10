import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers/app_providers.dart';
import 'screens/auth_screen.dart';
import 'screens/backup_screen.dart';
import 'screens/history_screen.dart';
import 'screens/setup_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/today_screen.dart';
import 'screens/weekly_report_screen.dart';
import 'services/background_service.dart';
import 'services/cloud_sync_service.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageService.instance.init();
  await CloudSyncService.instance.init();
  if (!kIsWeb) {
    await BackgroundService.instance.syncGeofencesAndSchedule();
  }
  runApp(const ProviderScope(child: PresentMeApp()));
}

class PresentMeApp extends StatefulWidget {
  const PresentMeApp({super.key});

  @override
  State<PresentMeApp> createState() => _PresentMeAppState();
}

class _PresentMeAppState extends State<PresentMeApp> {
  @override
  Widget build(BuildContext context) {
    final needsAuth =
        CloudSyncService.instance.isEnabled &&
        CloudSyncService.instance.currentUser == null;

    return MaterialApp(
      title: 'PresentMe',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: needsAuth
          ? AuthScreen(onAuthenticated: () => setState(() {}))
          : HomeShell(onSignedOut: () => setState(() {})),
    );
  }
}

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, this.onSignedOut});

  final VoidCallback? onSignedOut;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell>
    with WidgetsBindingObserver {
  int _index = 0;

  static const _titles = [
    'Today',
    'History',
    'Stats',
    'Weekly Report',
    'Setup',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(proofsProvider.notifier).reloadFromDisk();
    }
  }

  Future<void> _syncNow() async {
    await ref.read(proofsProvider.notifier).reloadFromDisk();
    if (CloudSyncService.instance.isEnabled &&
        CloudSyncService.instance.currentUser != null) {
      await CloudSyncService.instance.pushAllFromLocal();
      await CloudSyncService.instance.pullAllToLocal();
      ref.read(zonesProvider.notifier).refresh();
      ref.read(subjectsProvider.notifier).refresh();
      ref.read(slotsProvider.notifier).refresh();
      ref.read(proofsProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const TodayScreen(),
      const HistoryScreen(),
      const StatsScreen(),
      const WeeklyReportScreen(),
      SetupScreen(
        onTimetableChanged: BackgroundService.instance.syncGeofencesAndSchedule,
        onOpenBackup: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const BackupScreen()),
        ),
        onSignedOut: widget.onSignedOut,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('PresentMe • ${_titles[_index]}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: 'Sync & refresh',
            onPressed: _syncNow,
          ),
        ],
      ),
      body: SafeArea(child: pages[_index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Stats',
          ),
          NavigationDestination(
            icon: Icon(Icons.summarize_outlined),
            selectedIcon: Icon(Icons.summarize),
            label: 'Report',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune),
            label: 'Setup',
          ),
        ],
      ),
    );
  }
}
