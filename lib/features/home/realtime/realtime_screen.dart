import 'dart:async' show Timer;

import 'package:flutter/material.dart';
import 'package:industrial_eye/features/home/realtime/data/data_manager.dart';
import 'package:industrial_eye/features/home/realtime/widgets/sound_card.dart';
import 'package:industrial_eye/features/home/realtime/widgets/temp_card.dart';
import 'package:industrial_eye/features/home/realtime/widgets/vibration_card.dart';
import 'package:industrial_eye/core/services/arduino_connection_monitor.dart';

class RealtimeScreen extends StatefulWidget {
  const RealtimeScreen({super.key});

  @override
  State<RealtimeScreen> createState() => _RealtimeScreenState();
}

class _RealtimeScreenState extends State<RealtimeScreen> {
  late final DataManager dataManager;
  final ArduinoConnectionMonitor _connectionMonitor =
      ArduinoConnectionMonitor();
  bool _hasConnectionError = false;
  Timer? _dataTimer;

  @override
  void initState() {
    super.initState();
    dataManager = DataManager();

    _hasConnectionError = _connectionMonitor.connectionError.value;

    _loadInitialData();
    _dataTimer = Timer.periodic(Duration(seconds: 2), (timer) {
      _loadInitialData();
    });

    _connectionMonitor.connectionError.addListener(_onConnectionErrorChanged);
  }

  void _onConnectionErrorChanged() {
    if (mounted) {
      setState(() {
        _hasConnectionError = _connectionMonitor.connectionError.value;
      });
    }
  }

  void _loadInitialData() async {
    dataManager
        .getInitialData(historyCount: 10)
        .then((_) {
          debugPrint('Initial data loaded successfully');
        })
        .catchError((error) {
          debugPrint('Error loading initial data: $error');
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
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (_hasConnectionError) _buildConnectionErrorBanner(isDark),
            StreamBuilder<double>(
              stream: dataManager.temperatureStream,
              initialData: 33.0,
              builder: (context, tempSnapshot) {
                return StreamBuilder<List<double>>(
                  stream: dataManager.temperatureHistoryStream,
                  initialData: _getDefaultTempHistory(),
                  builder: (context, historySnapshot) {
                    return TempCard(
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
            StreamBuilder<double>(
              stream: dataManager.soundStream,
              initialData: 500.0,
              builder: (context, soundSnapshot) {
                return StreamBuilder<List<double>>(
                  stream: dataManager.soundHistoryStream,
                  initialData: _getDefaultSoundHistory(),
                  builder: (context, historySnapshot) {
                    return SoundCard(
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
            StreamBuilder<double>(
              stream: dataManager.vibrationStream,
              initialData: 1.2,
              builder: (context, vibrationSnapshot) {
                return StreamBuilder<List<double>>(
                  stream: dataManager.vibrationHistoryStream,
                  initialData: _getDefaultVibrationHistory(),
                  builder: (context, historySnapshot) {
                    return VibrationCard(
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

  Widget _buildConnectionErrorBanner(bool isDark) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade300, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: Colors.red.shade700,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Connection Error',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'No new data from Arduino. Checking every 2 seconds...',
                  style: TextStyle(fontSize: 13, color: Colors.red.shade700),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.red.shade400),
            ),
          ),
        ],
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
    _dataTimer?.cancel();
    _connectionMonitor.connectionError.removeListener(
      _onConnectionErrorChanged,
    );
    dataManager.dispose();
    super.dispose();
  }
}
