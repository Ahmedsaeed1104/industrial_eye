import 'package:flutter/material.dart';
import 'package:predective_maintenance_graduation_app/helpers/routes.dart';

class HomeScreen extends StatelessWidget {
  static final routeName = Routes.home;
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.pushReplacementNamed(context, Routes.settingsScreen);
            },
            icon: Icon(Icons.settings),
          ),
        ],
      ),
      body: const Center(child: Text('main app screen goes here')),
    );
  }
}
