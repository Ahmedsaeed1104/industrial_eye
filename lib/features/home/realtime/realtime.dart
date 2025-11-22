// realtime_screen.dart
import 'dart:async' show Timer;

import 'package:flutter/material.dart';
import 'package:predective_maintenance_graduation_app/features/home/realtime/data/DataManager.dart';
import 'package:predective_maintenance_graduation_app/features/home/realtime/widgets/SoundCard.dart';
import 'package:predective_maintenance_graduation_app/features/home/realtime/widgets/TempCard.dart';
import 'package:predective_maintenance_graduation_app/features/home/realtime/widgets/VibrationCard.dart';

class RealtimeScreen extends StatefulWidget {
  const RealtimeScreen({super.key});

  @override
  State<RealtimeScreen> createState() => _RealtimeScreenState();
}

class _RealtimeScreenState extends State<RealtimeScreen> {
  late final DataManager dataManager;

  @override
  void initState() {
    super.initState();
    dataManager = DataManager();
    // جلب البيانات الأولية بدون انتظار
    _loadInitialData();
    Timer.periodic(Duration(seconds: 1), (timer) {
      // الكود اللي يتنفذ كل ثانية
      print("Running in background while app is open");
      _loadInitialData();
    });
  }

  void _loadInitialData() async {
    // نستخدم Future بدون await حتى لا نوقف الواجهة
    dataManager
        .getInitialData(historyCount: 10)
        .then((_) {
          print('Initial data loaded successfully');
        })
        .catchError((error) {
          print('Error loading initial data: $error');
        });
  }

  String getLeveltemp(double v) {
    if (v < 45) return "LOW";
    if (v < 70) return "MID";
    if (v < 85) return "HIGH";
    return "CRITICAL";
  }

  String getLevelsound(double v) {
    if (v < 90) return "LOW";
    if (v < 350) return "MID";
    if (v < 900) return "HIGH";
    return "CRITICAL";
  }

  String getLevelvibration(double v) {
    if (v < 1.020) return "LOW";
    if (v < 1.060) return "MID";
    if (v < 1.150) return "HIGH";
    return "CRITICAL";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // backgroundColor: Colors.grey.shade100,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Temperature Card
            StreamBuilder<double>(
              stream: dataManager.temperatureStream,
              initialData: 33.0,
              builder: (context, tempSnapshot) {
                return StreamBuilder<List<double>>(
                  stream: dataManager.temperatureHistoryStream,
                  initialData: _getDefaultTempHistory(),
                  builder: (context, historySnapshot) {
                    return Tempcard(
                      title: "Temperature",
                      value: tempSnapshot.data!,
                      unit: "°C",
                      history: historySnapshot.data!,
                      level: getLeveltemp(tempSnapshot.data!),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 20),

            // Sound Card
            StreamBuilder<double>(
              stream: dataManager.soundStream,
              initialData: 500.0,
              builder: (context, soundSnapshot) {
                return StreamBuilder<List<double>>(
                  stream: dataManager.soundHistoryStream,
                  initialData: _getDefaultSoundHistory(),
                  builder: (context, historySnapshot) {
                    return Soundcard(
                      title: "Sound Level",
                      value: soundSnapshot.data!,
                      unit: "dB",
                      history: historySnapshot.data!,
                      level: getLevelsound(soundSnapshot.data!),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 20),

            // Vibration Card
            StreamBuilder<double>(
              stream: dataManager.vibrationStream,
              initialData: 1.2,
              builder: (context, vibrationSnapshot) {
                return StreamBuilder<List<double>>(
                  stream: dataManager.vibrationHistoryStream,
                  initialData: _getDefaultVibrationHistory(),
                  builder: (context, historySnapshot) {
                    return Vibrationcard(
                      title: "Vibration",
                      value: vibrationSnapshot.data!,
                      unit: "Hz",
                      history: historySnapshot.data!,
                      level: getLevelvibration(vibrationSnapshot.data!),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  List<double> _getDefaultTempHistory() => [
    32.5,
    45.8,
    78.2,
    64.9,
    39.1,
    52.4,
    71.6,
    33.0,
    59.7,
    47.3,
    80.0,
    36.9,
    68.4,
    74.2,
    41.5,
    55.6,
    62.1,
    38.7,
    49.9,
    73.3,
  ];

  List<double> _getDefaultSoundHistory() => [
    145.0,
    230.5,
    389.2,
    512.8,
    678.4,
    799.1,
    845.6,
    290.3,
    410.7,
    560.9,
    720.2,
    880.0,
    305.4,
    465.8,
    599.3,
    752.1,
    821.7,
    134.9,
    267.5,
    905.0,
  ];

  List<double> _getDefaultVibrationHistory() => [
    0.903,
    0.917,
    0.928,
    0.941,
    0.955,
    0.969,
    0.982,
    0.995,
    1.008,
    1.020,
    1.033,
    1.045,
    1.058,
    1.069,
    1.082,
    1.095,
    1.107,
    1.118,
    1.132,
    1.147,
  ];

  @override
  void dispose() {
    // التصحيح الصحيح هنا - استخدام دالة dispose في DataManager
    dataManager.dispose();
    super.dispose();
  }
}
