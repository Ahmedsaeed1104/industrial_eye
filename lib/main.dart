import 'package:flutter/material.dart';
import 'package:predective_maintenance_graduation_app/features/home/home_screen.dart';
import 'package:predective_maintenance_graduation_app/features/onboarding/onboarding_pager.dart';
import 'package:predective_maintenance_graduation_app/features/onboarding/onboarding_sound.dart';
import 'package:predective_maintenance_graduation_app/features/onboarding/onboarding_temp.dart';
import 'package:predective_maintenance_graduation_app/features/onboarding/onboarding_vibration.dart';
import 'package:predective_maintenance_graduation_app/features/onboarding/onboarding_warning.dart';
import 'package:predective_maintenance_graduation_app/features/settings/settings_screen.dart';
import 'package:predective_maintenance_graduation_app/features/splash/splash_screen.dart';
import 'package:predective_maintenance_graduation_app/helpers/routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeService.instance.init();

  // Listen to ThemeService.instance.themeMode so MaterialApp uses the current themeMode
  runApp(
    ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.instance.themeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          routes: {
            Routes.settingsScreen: (context) => SettingsScreen(),
            Routes.splashScreen: (context) => SplashScreen(),
            Routes.onboardingTemp: (context) => OnboardingTempScreen(),
            Routes.onboardingSound: (context) => OnboardingSoundScreen(),
            Routes.onboardingVibration: (context) =>
                OnboardingVibrationScreen(),
            Routes.onboardingWarning: (context) => OnboardingWarningScreen(),
            Routes.home: (context) => HomeScreen(),
            Routes.onboardingPager: (context) => OnboardingPager(),
          },

          initialRoute: Routes.splashScreen,
          debugShowCheckedModeBanner: false,
          //! dynamic mode from ThemeService
          themeMode: mode,
          //! Basic themes
          theme: ThemeData.light(),
          darkTheme: ThemeData.dark(),
        );
      },
    ),
  );
}
