// lib/screens/settings_screen.dart
// Settings screen with: Dark/Light mode switch, Notifications toggle,
// Reset Onboarding, and Logout button.
// Also includes a small ThemeService to help main.dart apply theme changes live.

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/routes.dart';

/// Simple ThemeService singleton. Use this to read/update theme and
/// to listen to theme changes from main.dart.
class ThemeService {
  ThemeService._();
  static final ThemeService instance = ThemeService._();

  /// ValueNotifier that holds the current ThemeMode. Main can listen to this
  /// with ValueListenableBuilder and rebuild MaterialApp when it changes.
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

class SettingsScreen extends StatefulWidget {
  static final routeName = Routes.settingsScreen;
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isDarkMode = false;
  bool _notificationsEnabled = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isDarkMode = prefs.getBool('isDarkMode') ?? false;
      _notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;
      _loading = false;
    });
    // Ensure ThemeService is initialized so main can use it if desired
    ThemeService.instance.themeMode.value = _isDarkMode
        ? ThemeMode.dark
        : ThemeMode.light;
  }

  Future<void> _toggleDarkMode(bool v) async {
    setState(() => _isDarkMode = v);
    await ThemeService.instance.setDarkMode(v);
  }

  Future<void> _toggleNotifications(bool v) async {
    setState(() => _notificationsEnabled = v);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notificationsEnabled', v);
  }

  Future<void> _resetOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seenOnboarding', false);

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
      // 1️⃣ Log out from Firebase
      await FirebaseAuth.instance.signOut();

      // 2️⃣ Keep theme + onboarding preference, clear other data
      final prefs = await SharedPreferences.getInstance();
      final seenOnboarding = prefs.getBool('seenOnboarding') ?? false;
      final isDark = prefs.getBool('isDarkMode') ?? false;

      await prefs.clear(); // clears everything
      await prefs.setBool('seenOnboarding', seenOnboarding);
      await prefs.setBool('isDarkMode', isDark); // restore theme setting

      // 3️⃣ Update ThemeService so it applies immediately
      ThemeService.instance.themeMode.value = isDark
          ? ThemeMode.dark
          : ThemeMode.light;

      // 4️⃣ Navigate back to login screen
      if (context.mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          Routes.loginscreen,
          (route) => false,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logout failed: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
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
                          const Divider(height: 1),
                          SwitchListTile.adaptive(
                            value: _notificationsEnabled,
                            onChanged: _toggleNotifications,
                            title: const Text('Notifications'),
                            subtitle: const Text(
                              'Enable or disable alerts for failures',
                            ),
                            secondary: const Icon(Icons.notifications),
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

                  // Logout button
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
