import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/helpers/routes.dart';

class ThemeService {
  ThemeService._();
  static final ThemeService instance = ThemeService._();

  final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.light);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('isDarkMode') ?? false;
    themeMode.value = isDark ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> setDarkMode(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', isDark);
    themeMode.value = isDark ? ThemeMode.dark : ThemeMode.light;
  }
}

class DetectionSettingsService {
  DetectionSettingsService._();
  static final DetectionSettingsService instance = DetectionSettingsService._();

  static const List<int> detectionIntervalOptions = [5, 10, 20, 30, 60];
  static const List<int> notificationIntervalOptions = [30, 60, 120, 180, 300];

  final ValueNotifier<int> detectionInterval = ValueNotifier(20);
  final ValueNotifier<int> notificationInterval = ValueNotifier(60);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    detectionInterval.value = prefs.getInt('detectionInterval') ?? 20;
    notificationInterval.value = prefs.getInt('notificationInterval') ?? 60;
  }

  Future<void> setDetectionInterval(int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('detectionInterval', seconds);
    detectionInterval.value = seconds;
  }

  Future<void> setNotificationInterval(int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('notificationInterval', seconds);
    notificationInterval.value = seconds;
  }

  String formatInterval(int seconds) {
    if (seconds < 60) {
      return '${seconds}s';
    } else {
      return '${seconds ~/ 60}m';
    }
  }
}

class SettingsScreen extends StatefulWidget {
  static final routeName = Routes.settingsScreen;
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isDarkMode = false;
  bool _loading = true;
  int _detectionInterval = 20;
  int _notificationInterval = 60;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isDarkMode = prefs.getBool('isDarkMode') ?? false;
      _detectionInterval = prefs.getInt('detectionInterval') ?? 20;
      _notificationInterval = prefs.getInt('notificationInterval') ?? 60;
      _loading = false;
    });
    ThemeService.instance.themeMode.value = _isDarkMode
        ? ThemeMode.dark
        : ThemeMode.light;
  }

  Future<void> _toggleDarkMode(bool v) async {
    setState(() => _isDarkMode = v);
    await ThemeService.instance.setDarkMode(v);
  }

  Future<void> _setDetectionInterval(int seconds) async {
    setState(() => _detectionInterval = seconds);
    await DetectionSettingsService.instance.setDetectionInterval(seconds);
  }

  Future<void> _setNotificationInterval(int seconds) async {
    setState(() => _notificationInterval = seconds);
    await DetectionSettingsService.instance.setNotificationInterval(seconds);
  }

  String _formatInterval(int seconds) {
    if (seconds < 60) {
      return '${seconds}s';
    } else {
      return '${seconds ~/ 60}m';
    }
  }

  Future<void> _resetOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seenOnboarding', false);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Onboarding will show on next app start.',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.black,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.all(12),
      ),
    );
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Confirm logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirebaseAuth.instance.signOut();

      final prefs = await SharedPreferences.getInstance();
      final seenOnboarding = prefs.getBool('seenOnboarding') ?? false;
      final isDark = prefs.getBool('isDarkMode') ?? false;

      await prefs.clear();
      await prefs.setBool('seenOnboarding', seenOnboarding);
      await prefs.setBool('isDarkMode', isDark);

      ThemeService.instance.themeMode.value = isDark
          ? ThemeMode.dark
          : ThemeMode.light;

      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        Routes.loginscreen,
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout failed: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(
          onPressed: () {
            Navigator.pushReplacementNamed(context, Routes.home);
          },
          icon: Icon(Icons.arrow_back_ios),
        ),
        elevation: 0,
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          SwitchListTile.adaptive(
                            value: _isDarkMode,
                            onChanged: _toggleDarkMode,
                            title: const Text('Dark Mode'),
                            subtitle: const Text('Toggle light / dark theme'),
                            secondary: const Icon(Icons.brightness_6),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.timer, color: Colors.blueAccent),
                              const SizedBox(width: 12),
                              const Text(
                                'Detection Settings',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Detection Interval',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'How often the model runs detection',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: DetectionSettingsService
                                .detectionIntervalOptions
                                .map((seconds) {
                                  final isSelected =
                                      _detectionInterval == seconds;
                                  return GestureDetector(
                                    onTap: () => _setDetectionInterval(seconds),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? Colors.blueAccent
                                            : Colors.grey[200],
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        _formatInterval(seconds),
                                        style: TextStyle(
                                          color: isSelected
                                              ? Colors.white
                                              : Colors.grey[700],
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  );
                                })
                                .toList(),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Notification Interval',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Minimum time between anomaly notifications',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: DetectionSettingsService
                                .notificationIntervalOptions
                                .map((seconds) {
                                  final isSelected =
                                      _notificationInterval == seconds;
                                  return GestureDetector(
                                    onTap: () =>
                                        _setNotificationInterval(seconds),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? Colors.orange
                                            : Colors.grey[200],
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        _formatInterval(seconds),
                                        style: TextStyle(
                                          color: isSelected
                                              ? Colors.white
                                              : Colors.grey[700],
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  );
                                })
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.refresh),
                      title: const Text('Reset Onboarding'),
                      subtitle: const Text(
                        'Show the tutorial again on next app start',
                      ),
                      trailing: ElevatedButton(
                        onPressed: _resetOnboarding,
                        child: const Text('Reset'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _logout,
                    icon: const Icon(Icons.logout, color: Colors.white),
                    label: const Text(
                      'Logout',
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
