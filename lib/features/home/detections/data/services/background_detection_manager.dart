import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:industrial_eye/core/services/notification_service.dart';
import 'package:industrial_eye/features/home/detections/data/managers/sound_detection_manager.dart';
import 'package:industrial_eye/features/home/detections/data/managers/temperature_detection_manager.dart';
import 'package:industrial_eye/features/home/detections/data/managers/vibration_detection_manager.dart';
import 'package:industrial_eye/core/services/arduino_connection_monitor.dart';

class BackgroundDetectionManager {
  static final BackgroundDetectionManager _instance =
      BackgroundDetectionManager._internal();
  factory BackgroundDetectionManager() => _instance;
  BackgroundDetectionManager._internal();

  late SoundDetectionService _soundService;
  late TemperatureDetectionService _tempService;
  late VibrationDetectionService _vibrationService;
  final NotificationService _notificationService = NotificationService();
  final ArduinoConnectionMonitor _connectionMonitor =
      ArduinoConnectionMonitor();

  Timer? _detectionTimer;

  bool _isInitialized = false;
  bool _isRunning = false;

  Map<String, dynamic> soundResult = {'status': 'NOT_STARTED'};
  Map<String, dynamic> tempResult = {'status': 'NOT_STARTED'};
  Map<String, dynamic> vibrationResult = {'status': 'NOT_STARTED'};

  final List<VoidCallback> _listeners = [];

  void addListener(VoidCallback listener) {
    _listeners.add(listener);
  }

  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  void _notifyListeners() {
    for (final listener in _listeners) {
      listener();
    }
  }

  Future<void> initialize() async {
    if (_isInitialized) return;

    debugPrint('Initializing Background Detection Manager...');

    _soundService = SoundDetectionService();
    _tempService = TemperatureDetectionService();
    _vibrationService = VibrationDetectionService();

    try {
      await Future.wait([
        _soundService.initialize(),
        _tempService.initialize(),
        _vibrationService.initialize(),
      ]);

      _isInitialized = true;
      debugPrint('Background Detection Manager initialized');
    } catch (e) {
      debugPrint('Error initializing Background Detection Manager: $e');
    }
  }

  void start() {
    if (_isRunning) return;
    if (!_isInitialized) {
      debugPrint('Cannot start - not initialized');
      return;
    }

    debugPrint('Starting background detection...');
    _isRunning = true;

    _runAllDetections();

    _detectionTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _runAllDetections();
    });
  }

  void stop() {
    debugPrint('Stopping background detection...');
    _detectionTimer?.cancel();
    _detectionTimer = null;
    _isRunning = false;
  }

  Future<void> _runAllDetections() async {
    if (!_isInitialized) return;

    debugPrint('Running all detections...');

    await Future.wait([
      _runSoundDetection(),
      _runTempDetection(),
      _runVibrationDetection(),
    ]);

    _notifyListeners();
  }

  Future<void> _runSoundDetection() async {
    try {
      final features = await _soundService.getLatestSoundFeatures();
      if (features.isEmpty) {
        soundResult = {'status': 'NO_DATA', 'message': 'No sensor data'};
        return;
      }

      soundResult = await _soundService.detectAnomaly(features);

      if (soundResult['status'] == 'SUCCESS' &&
          soundResult['isAnomaly'] == true &&
          !_connectionMonitor.connectionError.value) {
        _notificationService.showAnomalyNotification(
          title: '🔊 Sound Anomaly Detected!',
          body: 'Unusual sound patterns detected. Check your equipment.',
          sensorType: 'SOUND',
        );
      }

      if (kDebugMode) {
        debugPrint(
          'Sound: ${soundResult['isAnomaly'] == true ? 'ANOMALY' : 'NORMAL'}',
        );
      }
    } catch (e) {
      soundResult = {'status': 'ERROR', 'message': e.toString()};
      debugPrint('Sound detection error: $e');
    }
  }

  Future<void> _runTempDetection() async {
    try {
      final features = await _tempService.getLatestTemperatureFeatures();
      if (features.isEmpty) {
        tempResult = {'status': 'NO_DATA', 'message': 'No sensor data'};
        return;
      }

      tempResult = await _tempService.detectAnomaly(features);

      if (tempResult['status'] == 'SUCCESS' &&
          tempResult['isAnomaly'] == true &&
          !_connectionMonitor.connectionError.value) {
        _notificationService.showAnomalyNotification(
          title: '🌡️ Temperature Anomaly Detected!',
          body: 'Unusual temperature readings detected. Check your equipment.',
          sensorType: 'TEMPERATURE',
        );
      }

      if (kDebugMode) {
        debugPrint(
          'Temp: ${tempResult['isAnomaly'] == true ? 'ANOMALY' : 'NORMAL'}',
        );
      }
    } catch (e) {
      tempResult = {'status': 'ERROR', 'message': e.toString()};
      debugPrint('Temperature detection error: $e');
    }
  }

  Future<void> _runVibrationDetection() async {
    try {
      final features = await _vibrationService.getLatestVibrationFeatures();
      if (features.isEmpty) {
        vibrationResult = {'status': 'NO_DATA', 'message': 'No sensor data'};
        return;
      }

      vibrationResult = await _vibrationService.detectAnomaly(features);

      if (vibrationResult['status'] == 'SUCCESS' &&
          vibrationResult['isAnomaly'] == true &&
          !_connectionMonitor.connectionError.value) {
        _notificationService.showAnomalyNotification(
          title: '📳 Vibration Anomaly Detected!',
          body: 'Unusual vibration patterns detected. Check your equipment.',
          sensorType: 'VIBRATION',
        );
      }

      if (kDebugMode) {
        debugPrint(
          'Vibration: ${vibrationResult['isAnomaly'] == true ? 'ANOMALY' : 'NORMAL'}',
        );
      }
    } catch (e) {
      vibrationResult = {'status': 'ERROR', 'message': e.toString()};
      debugPrint('Vibration detection error: $e');
    }
  }

  bool get isRunning => _isRunning;
  bool get isInitialized => _isInitialized;

  void dispose() {
    stop();
    _soundService.dispose();
    _tempService.dispose();
    _vibrationService.dispose();
    _listeners.clear();
  }
}
