import 'dart:async';

import 'package:flutter/material.dart';
import 'package:industrial_eye/core/helpers/routes.dart';
import 'package:industrial_eye/core/services/arduino_connection_monitor.dart';
import 'package:industrial_eye/features/home/detections/data/services/background_detection_manager.dart';
import 'package:industrial_eye/features/home/detections/detections_screen.dart';
import 'package:industrial_eye/features/home/history/history_screen.dart';
import 'package:industrial_eye/features/home/realtime/realtime_screen.dart';

class HomeScreen extends StatefulWidget {
  static final routeName = Routes.home;
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _pageController = PageController(initialPage: 1);
  int _selectedIndex = 1;
  final BackgroundDetectionManager _detectionManager =
      BackgroundDetectionManager();
  final ArduinoConnectionMonitor _connectionMonitor =
      ArduinoConnectionMonitor();
  Timer? _connectionCheckTimer;

  final List<Widget> _pages = [
    HistoricalScreen(),
    RealtimeScreen(),
    DetectionsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _initializeBackgroundDetection();
    _startConnectionMonitoring();
  }

  Future<void> _initializeBackgroundDetection() async {
    await _detectionManager.initialize();
    _detectionManager.start();
  }

  void _startConnectionMonitoring() {
    _connectionMonitor.checkRealtimeConnection();

    _connectionCheckTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      _connectionMonitor.checkRealtimeConnection();
    });
  }

  @override
  void dispose() {
    _detectionManager.stop();
    _connectionCheckTimer?.cancel();
    super.dispose();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    });
  }

  void _onPageChanged(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        elevation: 0,
        backgroundColor: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _getAppBarColor().withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_getAppBarIcon(), color: _getAppBarColor(), size: 20),
            ),
            const SizedBox(width: 12),
            Text(
              _getAppBarTitle(),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: isDarkMode ? Colors.white : Colors.grey[900],
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: isDarkMode ? const Color(0xFF334155) : Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              onPressed: () {
                Navigator.pushReplacementNamed(context, Routes.settingsScreen);
              },
              icon: Icon(
                Icons.settings_outlined,
                color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
              ),
            ),
          ),
        ],
      ),
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.lightBlueAccent
            : Theme.of(context).primaryColor,
        unselectedItemColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.grey[400]
            : Colors.grey,
        selectedIconTheme: const IconThemeData(size: 30),
        unselectedIconTheme: const IconThemeData(size: 24),
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.speed), label: 'Real-Time'),
          BottomNavigationBarItem(icon: Icon(Icons.analytics), label: 'Detect'),
        ],
      ),
    );
  }

  String _getAppBarTitle() {
    switch (_selectedIndex) {
      case 0:
        return 'History';
      case 1:
        return 'Real-Time';
      case 2:
        return 'Detection';
      default:
        return 'Industrial Eye';
    }
  }

  IconData _getAppBarIcon() {
    switch (_selectedIndex) {
      case 0:
        return Icons.history;
      case 1:
        return Icons.speed;
      case 2:
        return Icons.analytics;
      default:
        return Icons.home;
    }
  }

  Color _getAppBarColor() {
    switch (_selectedIndex) {
      case 0:
        return Colors.orange;
      case 1:
        return Colors.green;
      case 2:
        return Colors.blueAccent;
      default:
        return Colors.blueAccent;
    }
  }
}
