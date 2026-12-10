import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  PermissionStatus _locationWhenInUse = PermissionStatus.denied;
  PermissionStatus _locationAlways = PermissionStatus.denied;
  PermissionStatus _notifications = PermissionStatus.denied;
  PermissionStatus _batteryOpt = PermissionStatus.denied;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _checkAll();
  }

  Future<void> _checkAll() async {
    if (kIsWeb) {
      setState(() => _loading = false);
      return;
    }
    final results = await Future.wait([
      Permission.locationWhenInUse.status,
      Permission.locationAlways.status,
      Permission.notification.status,
      Permission.ignoreBatteryOptimizations.status,
    ]);
    if (!mounted) return;
    setState(() {
      _locationWhenInUse = results[0];
      _locationAlways = results[1];
      _notifications = results[2];
      _batteryOpt = results[3];
      _loading = false;
    });
  }

  Future<void> _requestLocation() async {
    final inUse = await Permission.locationWhenInUse.request();
    if (inUse.isGranted) {
      await Permission.locationAlways.request();
    } else if (inUse.isPermanentlyDenied) {
      await openAppSettings();
    }
    await _checkAll();
  }

  Future<void> _requestNotifications() async {
    final res = await Permission.notification.request();
    if (res.isPermanentlyDenied) {
      await openAppSettings();
    }
    await _checkAll();
  }

  Future<void> _requestBatteryOpt() async {
    final res = await Permission.ignoreBatteryOptimizations.request();
    if (res.isPermanentlyDenied || !res.isGranted) {
      await openAppSettings();
    }
    await _checkAll();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Permissions Health-Check'),
        actions: [
          IconButton(
            onPressed: _checkAll,
            icon: const Icon(Icons.refresh),
            tooltip: 'Recheck',
          ),
        ],
      ),
      body: kIsWeb
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Background location, geofencing, and battery optimization '
                  'checks are disabled on Web. Use the Android app for '
                  'automatic background attendance.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _PermissionTile(
                      step: 'Step 1',
                      title: 'Location (While Using App)',
                      subtitle: 'Required before requesting background access.',
                      granted: _locationWhenInUse.isGranted,
                      onAction: _requestLocation,
                      actionLabel: 'Grant',
                    ),
                    _PermissionTile(
                      step: 'Step 2',
                      title: 'Location ("Allow all the time")',
                      subtitle:
                          'Required for automatic geofence & scheduled checks.',
                      granted: _locationAlways.isGranted,
                      onAction: () async {
                        if (!_locationWhenInUse.isGranted) {
                          await _requestLocation();
                        } else {
                          await Permission.locationAlways.request();
                          if (!await Permission.locationAlways.isGranted) {
                            await openAppSettings();
                          }
                          await _checkAll();
                        }
                      },
                      actionLabel: 'Allow Always',
                    ),
                    _PermissionTile(
                      step: 'Step 3',
                      title: 'Notifications (Android 13+)',
                      subtitle:
                          'Alerts you 5 min after class if no proof was recorded.',
                      granted: _notifications.isGranted,
                      onAction: _requestNotifications,
                      actionLabel: 'Allow',
                    ),
                    _PermissionTile(
                      step: 'Step 4',
                      title: 'Ignore Battery Optimization (Recommended)',
                      subtitle:
                          'Prevents Doze from delaying WorkManager checks. '
                          'Optional: geofencing & Check-in still work if left on.',
                      granted: _batteryOpt.isGranted,
                      onAction: _requestBatteryOpt,
                      actionLabel: 'Disable Opt.',
                    ),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.battery_alert,
                                  color: theme.colorScheme.error,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'OEM Battery Killers',
                                  style: theme.textTheme.titleMedium,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Xiaomi (MIUI/HyperOS), Vivo (FuntouchOS), Oppo '
                              '(ColorOS), and Samsung (OneUI) aggressively kill '
                              'background apps even when battery optimization '
                              'is off:\n'
                              '• Enable Autostart / Background activity for PresentMe.\n'
                              '• Lock PresentMe in the Recent Apps switcher.\n'
                              '• Set Battery saver to "No restrictions".',
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () {
                                Clipboard.setData(
                                  const ClipboardData(
                                    text: 'https://dontkillmyapp.com',
                                  ),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Copied https://dontkillmyapp.com to clipboard',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.copy),
                              label: const Text('Copy dontkillmyapp.com link'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.step,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onAction,
    required this.actionLabel,
  });

  final String step;
  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onAction;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final color = granted ? Colors.green : Colors.red;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(
            granted ? Icons.check_circle : Icons.error_outline,
            color: color,
          ),
        ),
        title: Text('$step: $title'),
        subtitle: Text(subtitle),
        trailing: granted
            ? Chip(
                label: const Text('OK'),
                backgroundColor: color.withValues(alpha: 0.15),
              )
            : FilledButton(
                onPressed: onAction,
                child: Text(actionLabel),
              ),
      ),
    );
  }
}
