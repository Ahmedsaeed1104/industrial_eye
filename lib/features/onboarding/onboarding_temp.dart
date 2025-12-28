import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:industrial_eye/core/helpers/routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingTempScreen extends StatelessWidget {
  static final routeName = Routes.onboardingTemp;
  const OnboardingTempScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('seenOnboarding', true);
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, Routes.loginscreen);
              }
            },
            child: const Text('Skip'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: 280, child: Lottie.asset('assets/temp.json')),
            const SizedBox(height: 24),
            const Text(
              'Temperature Monitoring',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            const Text(
              'We read machine temperature to detect overheating and patterns that lead to failure.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [],
            ),
          ],
        ),
      ),
    );
  }
}
