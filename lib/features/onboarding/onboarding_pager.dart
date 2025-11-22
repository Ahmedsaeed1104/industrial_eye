import 'package:flutter/material.dart';
import 'package:predective_maintenance_graduation_app/features/onboarding/onboarding_sound.dart';
import 'package:predective_maintenance_graduation_app/features/onboarding/onboarding_temp.dart';
import 'package:predective_maintenance_graduation_app/features/onboarding/onboarding_vibration.dart';
import 'package:predective_maintenance_graduation_app/features/onboarding/onboarding_warning.dart';
import 'package:predective_maintenance_graduation_app/helpers/routes.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class OnboardingPager extends StatefulWidget {
  const OnboardingPager({super.key});

  @override
  State<OnboardingPager> createState() => _OnboardingPagerState();
}

Future<void> _finish(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('seenOnboarding', true);
  if (context.mounted)
    Navigator.pushReplacementNamed(context, Routes.loginscreen);
}

class _OnboardingPagerState extends State<OnboardingPager> {
  final PageController _controller = PageController();
  int _currentPage = 0;

  final pages = const [
    OnboardingTempScreen(),
    OnboardingSoundScreen(),
    OnboardingVibrationScreen(),
    OnboardingWarningScreen(),
  ];

  void _goNext(BuildContext context) {
    if (_currentPage < pages.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pushReplacementNamed(context, Routes.onboardingWarning);
    }
  }

  void _goBack() {
    if (_currentPage > 0) {
      _controller.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: PageView(
              controller: _controller,
              onPageChanged: (index) => setState(() => _currentPage = index),
              children: pages,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            child: Column(
              children: [
                SmoothPageIndicator(
                  controller: _controller,
                  count: pages.length,
                  effect: const WormEffect(
                    dotColor: Colors.grey,
                    activeDotColor: Colors.blue,
                    dotHeight: 10,
                    dotWidth: 10,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ElevatedButton(
                      onPressed: _goBack,
                      child: const Text('Back'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        if (_currentPage == pages.length - 1) {
                          _finish(context);
                        } else {
                          _goNext(context);
                        }
                      },
                      child: Text(
                        _currentPage == pages.length - 1 ? 'Finish' : 'Next',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
