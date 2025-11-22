import 'package:flutter/material.dart';
import 'package:predective_maintenance_graduation_app/features/home/detections/detect.dart';
import 'package:predective_maintenance_graduation_app/features/home/history/histo.dart';
import 'package:predective_maintenance_graduation_app/features/home/realtime/realtime.dart';
import 'package:predective_maintenance_graduation_app/helpers/routes.dart';

class HomeScreen extends StatefulWidget {
  static final routeName = Routes.home;
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _pageController = PageController(initialPage: 1);
  int _selectedIndex = 1;

  final List<Widget> _pages = [
    HistoricalScreen(), // Left: Historical Data
    RealtimeScreen(), // Middle: Real-time
    DetectionsScreen(), // Right: Predictions
  ];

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
              : 'Predictions',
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
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.speed), label: 'Real-Time'),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics),
            label: 'Predict',
          ),
        ],
      ),
    );
  }
}
