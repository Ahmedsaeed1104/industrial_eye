import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ArduinoConnectionMonitor {
  static final ArduinoConnectionMonitor _instance =
      ArduinoConnectionMonitor._internal();
  factory ArduinoConnectionMonitor() => _instance;
  ArduinoConnectionMonitor._internal() {
    _loadSavedStatus();
  }

  static const String _connectionErrorKey = 'arduino_connection_error';
  static const String _lastCountKey = 'arduino_last_count';
  static const String _streakKey = 'arduino_streak';

  final DatabaseReference _sensorDataRef = FirebaseDatabase.instance
      .ref()
      .child('sensorData');

  int _lastCount = -1;
  int _sameCountStreak = 0;
  static const int _connectionThreshold = 5;

  final ValueNotifier<bool> connectionError = ValueNotifier<bool>(false);

  ValueNotifier<bool> get realtimeConnectionError => connectionError;
  ValueNotifier<bool> get soundConnectionError => connectionError;
  ValueNotifier<bool> get tempConnectionError => connectionError;
  ValueNotifier<bool> get vibrationConnectionError => connectionError;

  Future<void> _loadSavedStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      connectionError.value = prefs.getBool(_connectionErrorKey) ?? false;
      _lastCount = prefs.getInt(_lastCountKey) ?? -1;
      _sameCountStreak = prefs.getInt(_streakKey) ?? 0;

      debugPrint('Loaded connection status: ${connectionError.value}');
    } catch (e) {
      debugPrint('Error loading saved status: $e');
    }
  }

  Future<void> _saveStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setBool(_connectionErrorKey, connectionError.value);
      await prefs.setInt(_lastCountKey, _lastCount);
      await prefs.setInt(_streakKey, _sameCountStreak);
    } catch (e) {
      debugPrint('Error saving status: $e');
    }
  }

  Future<bool> checkRealtimeConnection() async {
    try {
      final snapshot = await _sensorDataRef.get();
      final currentCount = snapshot.children.length;

      if (_lastCount == -1) {
        _lastCount = currentCount;
        _sameCountStreak = 0;
        connectionError.value = false;
        await _saveStatus();
        return false;
      }

      if (currentCount == _lastCount) {
        _sameCountStreak++;
        if (_sameCountStreak >= _connectionThreshold) {
          connectionError.value = true;
          await _saveStatus();
          return true;
        }
      } else {
        _lastCount = currentCount;
        _sameCountStreak = 0;
        connectionError.value = false;
      }

      await _saveStatus();
      return connectionError.value;
    } catch (e) {
      debugPrint('Error checking realtime connection: $e');
      return connectionError.value;
    }
  }

  Future<bool> checkSoundConnection() async => connectionError.value;
  Future<bool> checkTempConnection() async => connectionError.value;
  Future<bool> checkVibrationConnection() async => connectionError.value;

  Future<void> resetConnectionError() async {
    _sameCountStreak = 0;
    _lastCount = -1;
    connectionError.value = false;
    await _saveStatus();
  }

  Future<void> resetRealtimeError() async => resetConnectionError();
  Future<void> resetSoundError() async => resetConnectionError();
  Future<void> resetTempError() async => resetConnectionError();
  Future<void> resetVibrationError() async => resetConnectionError();

  bool get hasConnectionError => connectionError.value;

  void dispose() {}
}
