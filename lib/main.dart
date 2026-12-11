import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers/app_providers.dart';
import 'screens/auth_screen.dart';
import 'screens/backup_screen.dart';
import 'screens/history_screen.dart';
import 'screens/landing_home_screen.dart';
import 'screens/onboarding_screen.dart';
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

enum _EntryView { landing, onboarding, auth, app }

class PresentMeApp extends StatefulWidget {
  const PresentMeApp({super.key});

  @override
  State<PresentMeApp> createState() => _PresentMeAppState();
}

class _PresentMeAppState extends State<PresentMeApp> {
  late _EntryView _view = _initialView();
  bool _authSignUp = false;

  _EntryView _initialView() {
    final authed =
        !CloudSyncService.instance.isEnabled ||
        CloudSyncService.instance.currentUser != null;
    if (kIsWeb) {
      return authed && StorageService.instance.hasSeenOnboarding()
          ? _EntryView.app
          : _EntryView.landing;
    }
    if (!StorageService.instance.hasSeenOnboarding()) {
      return _EntryView.onboarding;
    }
    return authed ? _EntryView.app : _EntryView.auth;
  }

  void _finishOnboarding({required bool signUp}) {
    StorageService.instance.setHasSeenOnboarding(true);
    setState(() {
      _authSignUp = signUp;
      _view = CloudSyncService.instance.isEnabled &&
              CloudSyncService.instance.currentUser == null
          ? _EntryView.auth
          : _EntryView.app;
    });
  }

  @override
  Widget build(BuildContext context) {
    final home = switch (_view) {
      _EntryView.landing => LandingHomeScreen(
          onOpenWebApp: () => _finishOnboarding(signUp: false),
          onOpenTutorial: () => setState(() => _view = _EntryView.onboarding),
        ),
      _EntryView.onboarding => OnboardingScreen(
          onLogin: () => _finishOnboarding(signUp: false),
          onCreateAccount: () => _finishOnboarding(signUp: true),
        ),
      _EntryView.auth => AuthScreen(
          initialSignUp: _authSignUp,
          onAuthenticated: () => setState(() => _view = _EntryView.app),
        ),
      _EntryView.app => HomeShell(
          onSignedOut: () => setState(
            () => _view = kIsWeb ? _EntryView.landing : _EntryView.auth,
          ),
        ),
    };

    return MaterialApp(
      title: 'PresentMe',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      home: home,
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
    await ref.read(proofsProvider.notifier).reloadFromDisk(force: true);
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
