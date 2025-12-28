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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectedIndex == 0
              ? 'Historical Data'
              : _selectedIndex == 1
              ? 'Real-Time'
              : 'Detection',
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.pushReplacementNamed(context, Routes.settingsScreen);
            },
            icon: const Icon(Icons.settings),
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
}
