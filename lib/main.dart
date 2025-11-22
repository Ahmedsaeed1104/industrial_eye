import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:predective_maintenance_graduation_app/auth/login.dart';
import 'package:predective_maintenance_graduation_app/features/home/home_screen.dart';
import 'package:predective_maintenance_graduation_app/features/onboarding/onboarding_pager.dart';
import 'package:predective_maintenance_graduation_app/features/onboarding/onboarding_sound.dart';
import 'package:predective_maintenance_graduation_app/features/onboarding/onboarding_temp.dart';
import 'package:predective_maintenance_graduation_app/features/onboarding/onboarding_vibration.dart';
import 'package:predective_maintenance_graduation_app/features/onboarding/onboarding_warning.dart';
import 'package:predective_maintenance_graduation_app/features/settings/settings_screen.dart';
import 'package:predective_maintenance_graduation_app/features/splash/splash_screen.dart';
import 'package:predective_maintenance_graduation_app/firebase_options.dart';
import 'package:predective_maintenance_graduation_app/helpers/routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ThemeService.instance.init();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Listen to ThemeService.instance.themeMode so MaterialApp uses the current themeMode
  runApp(
    ScreenUtilInit(
      designSize: const Size(375, 812), // adjust based on your design reference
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
