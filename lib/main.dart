import 'package:flutter/material.dart';
import 'package:predective_maintenance_graduation_app/helpers/routes.dart';
import 'package:predective_maintenance_graduation_app/screens/home_screen.dart';
import 'package:predective_maintenance_graduation_app/screens/onboarding_sound.dart';
import 'package:predective_maintenance_graduation_app/screens/onboarding_temp.dart';
import 'package:predective_maintenance_graduation_app/screens/onboarding_vibration.dart';
import 'package:predective_maintenance_graduation_app/screens/onboarding_warning.dart';
import 'package:predective_maintenance_graduation_app/screens/settings_screen.dart';
import 'package:predective_maintenance_graduation_app/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized(); // <<-- important
  // If you ever need to pre-load plugins (optional):
  // final prefs = await SharedPreferences.getInstance();
  runApp(
    MaterialApp(
      routes: {
        Routes.settingsScreen: (context) => SettingsScreen(),
        Routes.splashScreen: (context) => SplashScreen(),
        Routes.onboardingTemp: (context) => OnboardingTempScreen(),
        Routes.onboardingSound: (context) => OnboardingSoundScreen(),
        Routes.onboardingVibration: (context) => OnboardingVibrationScreen(),
        Routes.onboardingWarning: (context) => OnboardingWarningScreen(),
        Routes.home: (context) => HomeScreen(),
      },

      initialRoute: Routes.splashScreen,
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
    ),
  );
}
