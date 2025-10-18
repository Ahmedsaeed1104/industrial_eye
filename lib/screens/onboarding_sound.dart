import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:predective_maintenance_graduation_app/helpers/routes.dart';

class OnboardingSoundScreen extends StatelessWidget {
  static final routeName = Routes.onboardingSound;
  const OnboardingSoundScreen({super.key});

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
                Navigator.pushReplacementNamed(context, Routes.home),
            child: const Text('Skip'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: 280, child: Lottie.asset('assets/sound.json')),
            const SizedBox(height: 24),
            const Text(
              'Sound Analysis',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            const Text(
              'We capture machine sound to find abnormal acoustic signatures before problems grow.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // TextButton(
                //   onPressed: () => Navigator.pushReplacementNamed(
                //     context,
                //     Routes.onboardingTemp,
                //   ),
                //   child: const Text('Back'),
                // ),
                // ElevatedButton(
                //   onPressed: () => Navigator.pushReplacementNamed(
                //     context,
                //     Routes.onboardingVibration,
                //   ),
                //   child: const Text('Next'),
                // ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
