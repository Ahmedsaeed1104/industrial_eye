import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:predective_maintenance_graduation_app/helpers/routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingWarningScreen extends StatelessWidget {
  static final routeName = Routes.onboardingWarning;
  const OnboardingWarningScreen({super.key});

  Future<void> _finish(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seenOnboarding', true);
    if (context.mounted)
      Navigator.pushReplacementNamed(context, Routes.loginscreen);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pushReplacementNamed(context, Routes.loginscreen),
            child: const Text('Skip'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: 280, child: Lottie.asset('assets/warning.json')),
            const SizedBox(height: 24),
            const Text(
              'Failure Alerts',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            const Text(
              'We provide alerts when the system detects likely failures so you can act fast.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // TextButton(
                //   onPressed: () => Navigator.pushReplacementNamed(
                //     context,
                //     Routes.onboardingVibration,
                //   ),
                //   child: const Text('Back'),
                // ),
                // ElevatedButton(
                //   onPressed: () => _finish(context),
                //   child: const Text('Get Started'),
                // ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
