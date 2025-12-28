import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:industrial_eye/core/helpers/routes.dart';
import 'package:industrial_eye/features/auth/login_screen.dart';
import 'package:industrial_eye/features/home/home_screen.dart';
import 'package:industrial_eye/features/onboarding/onboarding_pager.dart';
import 'package:industrial_eye/features/onboarding/onboarding_sound.dart';
import 'package:industrial_eye/features/onboarding/onboarding_temp.dart';
import 'package:industrial_eye/features/onboarding/onboarding_vibration.dart';
import 'package:industrial_eye/features/onboarding/onboarding_warning.dart';
import 'package:industrial_eye/features/settings/settings_screen.dart';
import 'package:industrial_eye/features/splash/splash_screen.dart';
import 'package:industrial_eye/firebase_options.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeService.instance.init();
  await DetectionSettingsService.instance.init();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await Supabase.initialize(
    url: 'https://oyjcytbsblgcgnktlnbh.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im95amN5dGJzYmxnY2dua3RsbmJoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQ4NDY0MzcsImV4cCI6MjA4MDQyMjQzN30.Ws7JQliOynykTy10Gow181qu6jsEpfCtM8x2I_adfis',
  );

  runApp(
    ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: ThemeService.instance.themeMode,
          builder: (context, mode, _) {
            return MaterialApp(
              routes: {
                Routes.settingsScreen: (context) => SettingsScreen(),
                Routes.splashScreen: (context) => SplashScreen(),
                Routes.loginscreen: (context) => LoginScreen(),
                Routes.onboardingTemp: (context) => OnboardingTempScreen(),
                Routes.onboardingSound: (context) => OnboardingSoundScreen(),
                Routes.onboardingVibration: (context) =>
                    OnboardingVibrationScreen(),
                Routes.onboardingWarning: (context) =>
                    OnboardingWarningScreen(),
                Routes.home: (context) => HomeScreen(),
                Routes.onboardingPager: (context) => OnboardingPager(),
              },
              initialRoute: Routes.splashScreen,
              debugShowCheckedModeBanner: false,
              themeMode: mode,
              theme: ThemeData.light(),
              darkTheme: ThemeData.dark(),
              home: child,
            );
          },
        );
      },
    ),
  );
}
