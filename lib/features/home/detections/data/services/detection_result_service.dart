import 'dart:async';

import 'package:flutter/foundation.dart';

class DetectionResultService {
  static final DetectionResultService _instance =
      DetectionResultService._internal();
  factory DetectionResultService() => _instance;
  DetectionResultService._internal();

  final Map<String, Map<String, dynamic>> _detectionHistory = {};
  final StreamController<List<Map<String, dynamic>>> _controller =
      StreamController<List<Map<String, dynamic>>>.broadcast();

  void addResult(Map<String, dynamic> result) {
    final timestamp = DateTime.now();
    final timestampKey = _formatDateTime(timestamp);

    _detectionHistory[timestampKey] = {
      ...result,
      'timestamp': timestamp,
      'formattedTimestamp': timestampKey,
    };

    final resultsList = _detectionHistory.values.toList()
      ..sort(
        (a, b) =>
            (b['timestamp'] as DateTime).compareTo(a['timestamp'] as DateTime),
      );

    _controller.add(resultsList);

    if (kDebugMode) {
      debugPrint(
        'Detection saved: ${result['sensorType']} - ${result['isAnomaly'] ? 'ANOMALY' : 'NORMAL'} at $timestampKey',
      );
    }
  }

  Map<String, dynamic>? getResultForSensorAndTimestamp(
    String sensorType,
    DateTime timestamp, {
    Duration tolerance = const Duration(minutes: 10),
  }) {
    final targetTime = timestamp;

    MapEntry<String, Map<String, dynamic>>? closestEntry;
    Duration? closestDiff;

    for (final entry in _detectionHistory.entries) {
      final entryData = entry.value;
      final entryTime = entryData['timestamp'] as DateTime;
      final entrySensorType = entryData['sensorType'];

      if (entrySensorType == sensorType) {
        final diff = entryTime.difference(targetTime).abs();

        if (diff <= tolerance) {
          if (closestDiff == null || diff < closestDiff) {
            closestDiff = diff;
            closestEntry = entry;
          }
        }
      }
    }

    return closestEntry?.value;
  }

  List<Map<String, dynamic>> getResultsForSensor(String sensorType) {
    return _detectionHistory.values
        .where((result) => result['sensorType'] == sensorType)
        .toList()
      ..sort(
        (a, b) =>
            (b['timestamp'] as DateTime).compareTo(a['timestamp'] as DateTime),
      );
  }

  List<Map<String, dynamic>> getAllResults() {
    return _detectionHistory.values.toList()..sort(
      (a, b) =>
          (b['timestamp'] as DateTime).compareTo(a['timestamp'] as DateTime),
    );
  }

  Map<String, dynamic>? getLatestResultForSensor(String sensorType) {
    final sensorResults = getResultsForSensor(sensorType);
    if (sensorResults.isEmpty) return null;
    return sensorResults.first;
  }

  Map<String, Map<String, dynamic>> getLatestResultsForAllSensors() {
    final Map<String, Map<String, dynamic>> latestResults = {};

    final sensorTypes = {'SOUND', 'TEMPERATURE', 'VIBRATION'};

    for (final sensorType in sensorTypes) {
      final latestResult = getLatestResultForSensor(sensorType);
      if (latestResult != null) {
        latestResults[sensorType] = latestResult;
      }
    }

    return latestResults;
  }

  Stream<List<Map<String, dynamic>>> get resultsStream => _controller.stream;

  String _formatDateTime(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
  }

  void clearResults() {
    _detectionHistory.clear();
    _controller.add([]);
  }

  bool hasRecentAnomalies({Duration lookback = const Duration(minutes: 30)}) {
    final cutoff = DateTime.now().subtract(lookback);

    for (final result in _detectionHistory.values) {
      final timestamp = result['timestamp'] as DateTime;
      if (timestamp.isAfter(cutoff) && result['isAnomaly'] == true) {
        return true;
      }
    }

    return false;
  }

  void dispose() {
    _controller.close();
  }
}
