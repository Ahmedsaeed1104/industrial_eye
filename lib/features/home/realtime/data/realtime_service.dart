import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:industrial_eye/core/services/arduino_connection_monitor.dart';

class FirebaseService {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref().child(
    "sensorData",
  );

  final ArduinoConnectionMonitor _connectionMonitor =
      ArduinoConnectionMonitor();

  double lastTemperature = 33.0;
  double lastSound = 500.0;
  double lastVibration = 1.2;

  List<double> temperatureHistory = [];
  List<double> soundHistory = [];
  List<double> vibrationHistory = [];
  List<String> timestampHistory = [];

  final StreamController<double> _temperatureController =
      StreamController<double>.broadcast();
  final StreamController<double> _soundController =
      StreamController<double>.broadcast();
  final StreamController<double> _vibrationController =
      StreamController<double>.broadcast();

  final StreamController<List<double>> _temperatureHistoryController =
      StreamController<List<double>>.broadcast();
  final StreamController<List<double>> _soundHistoryController =
      StreamController<List<double>>.broadcast();
  final StreamController<List<double>> _vibrationHistoryController =
      StreamController<List<double>>.broadcast();

  final StreamController<bool> _connectionErrorController =
      StreamController<bool>.broadcast();
  Stream<bool> get connectionErrorStream => _connectionErrorController.stream;

  Stream<double> get temperatureStream => _temperatureController.stream;
  Stream<double> get soundStream => _soundController.stream;
  Stream<double> get vibrationStream => _vibrationController.stream;

  Stream<List<double>> get temperatureHistoryStream =>
      _temperatureHistoryController.stream;
  Stream<List<double>> get soundHistoryStream => _soundHistoryController.stream;
  Stream<List<double>> get vibrationHistoryStream =>
      _vibrationHistoryController.stream;

  ArduinoConnectionMonitor get connectionMonitor => _connectionMonitor;

  StreamSubscription? _dataSubscription;
  bool _isDisposed = false;

  FirebaseService() {
    _initializeData();
  }

  void _initializeData() {
    _setDefaultData();
    _setupRealtimeListeners();
  }

  void _setDefaultData() {
    temperatureHistory = [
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

    soundHistory = [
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

    vibrationHistory = [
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

    timestampHistory = _generateDefaultTimestamps();

    if (!_isDisposed) {
      _temperatureController.add(lastTemperature);
      _soundController.add(lastSound);
      _vibrationController.add(lastVibration);

      _temperatureHistoryController.add(List.from(temperatureHistory));
      _soundHistoryController.add(List.from(soundHistory));
      _vibrationHistoryController.add(List.from(vibrationHistory));
    }
  }

  List<String> _generateDefaultTimestamps() {
    final now = DateTime.now();
    return List.generate(20, (index) {
      final time = now.subtract(Duration(minutes: (20 - index) * 10));
      return "${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')} ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:${time.second.toString().padLeft(2, '0')}";
    });
  }

  void _setupRealtimeListeners() {
    if (_isDisposed) return;

    try {
      _dataSubscription = _dbRef
          .orderByKey()
          .limitToLast(1)
          .onValue
          .listen(
            (event) {
              if (!_isDisposed) {
                _handleDataUpdate(event);
              }
            },
            onError: (error) {
              debugPrint('Firebase listen error: $error');
              if (!_isDisposed) {
                Future.delayed(Duration(seconds: 5), () {
                  _setupRealtimeListeners();
                });
              }
            },
          );
    } catch (e) {
      debugPrint('Error setting up listeners: $e');
      if (!_isDisposed) {
        Future.delayed(Duration(seconds: 5), () {
          _setupRealtimeListeners();
        });
      }
    }
  }

  void _handleDataUpdate(DatabaseEvent event) {
    if (_isDisposed) return;

    if (event.snapshot.exists) {
      final data = event.snapshot.children.first.value as Map<dynamic, dynamic>;

      final temp =
          double.tryParse(data["temperature"]?.toString() ?? '33.0') ?? 33.0;
      final sound =
          double.tryParse(data["sound"]?.toString() ?? '500.0') ?? 500.0;
      final vibration =
          double.tryParse(data["vibration"]?.toString() ?? '1.2') ?? 1.2;
      final timestamp = data["timestamp"]?.toString() ?? _getCurrentTimestamp();

      debugPrint(
        'New data received - Temp: $temp, Sound: $sound, Vibration: $vibration, Time: $timestamp',
      );

      lastTemperature = temp;
      lastSound = sound;
      lastVibration = vibration;

      _temperatureController.add(temp);
      _soundController.add(sound);
      _vibrationController.add(vibration);

      _updateHistory(temp, sound, vibration, timestamp);
    }
  }

  Future<bool> checkConnection() async {
    return await _connectionMonitor.checkRealtimeConnection();
  }

  void _updateHistory(
    double temp,
    double sound,
    double vibration,
    String timestamp,
  ) {
    if (_isDisposed) return;

    temperatureHistory.add(temp);
    if (temperatureHistory.length > 20) {
      temperatureHistory.removeAt(0);
    }

    soundHistory.add(sound);
    if (soundHistory.length > 20) {
      soundHistory.removeAt(0);
    }

    vibrationHistory.add(vibration);
    if (vibrationHistory.length > 20) {
      vibrationHistory.removeAt(0);
    }

    timestampHistory.add(timestamp);
    if (timestampHistory.length > 20) {
      timestampHistory.removeAt(0);
    }

    _temperatureHistoryController.add(List.from(temperatureHistory));
    _soundHistoryController.add(List.from(soundHistory));
    _vibrationHistoryController.add(List.from(vibrationHistory));
  }

  Future<void> fetchInitialData({int historyCount = 10}) async {
    if (_isDisposed) return;

    try {
      final snapshot = await _dbRef
          .orderByKey()
          .limitToLast(historyCount)
          .get()
          .timeout(const Duration(seconds: 10));

      if (snapshot.exists && !_isDisposed) {
        temperatureHistory.clear();
        soundHistory.clear();
        vibrationHistory.clear();
        timestampHistory.clear();

        for (var element in snapshot.children) {
          final data = element.value as Map<dynamic, dynamic>;

          final temp =
              double.tryParse(data["temperature"]?.toString() ?? '33.0') ??
              33.0;
          final sound =
              double.tryParse(data["sound"]?.toString() ?? '500.0') ?? 500.0;
          final vibration =
              double.tryParse(data["vibration"]?.toString() ?? '1.2') ?? 1.2;
          final timestamp =
              data["timestamp"]?.toString() ?? _getCurrentTimestamp();

          temperatureHistory.add(temp);
          soundHistory.add(sound);
          vibrationHistory.add(vibration);
          timestampHistory.add(timestamp);
        }

        if (temperatureHistory.isNotEmpty && !_isDisposed) {
          lastTemperature = temperatureHistory.last;
          lastSound = soundHistory.last;
          lastVibration = vibrationHistory.last;

          _temperatureController.add(lastTemperature);
          _soundController.add(lastSound);
          _vibrationController.add(lastVibration);

          _temperatureHistoryController.add(List.from(temperatureHistory));
          _soundHistoryController.add(List.from(soundHistory));
          _vibrationHistoryController.add(List.from(vibrationHistory));
        }
      }
    } catch (e) {
      debugPrint('Error fetching initial data: $e');
    }
  }

  String _getCurrentTimestamp() {
    final now = DateTime.now();
    return "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}";
  }

  void dispose() {
    _isDisposed = true;
    _dataSubscription?.cancel();

    if (!_temperatureController.isClosed) {
      _temperatureController.close();
    }
    if (!_soundController.isClosed) {
      _soundController.close();
    }
    if (!_vibrationController.isClosed) {
      _vibrationController.close();
    }
    if (!_temperatureHistoryController.isClosed) {
      _temperatureHistoryController.close();
    }
    if (!_soundHistoryController.isClosed) {
      _soundHistoryController.close();
    }
    if (!_vibrationHistoryController.isClosed) {
      _vibrationHistoryController.close();
    }
    if (!_connectionErrorController.isClosed) {
      _connectionErrorController.close();
    }
  }
}
