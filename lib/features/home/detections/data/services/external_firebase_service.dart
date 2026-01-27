import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ExternalFirebaseService {
  static const String _externalDatabaseUrl =
      'https://graduation2-75f83-default-rtdb.firebaseio.com/';

  static final DatabaseReference _soundRef = FirebaseDatabase.instance
      .ref()
      .child('soundSensorDataFeatures');
  static final DatabaseReference _tempRef = FirebaseDatabase.instance
      .ref()
      .child('tempSensorDataFeatures');
  static final DatabaseReference _vibrationRef = FirebaseDatabase.instance
      .ref()
      .child('vibrationSensorDataFeatures');

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<Map<String, String?>> getPhaseNames() async {
    try {
      final doc = await _firestore.collection('learn_phase').doc('data').get();
      if (doc.exists) {
        final data = doc.data()!;
        return {
          'phase_name': data['phase_name'] ?? 'phase_1',
          'logphase_name': data['logphase_name'],
          'sound_name': data['sound_name'] ?? 'sound_data',
          'temp_name': data['temp_name'] ?? 'temp_data',
          'vibration_name': data['vibration_name'] ?? 'vibration_data',
        };
      }
    } catch (e) {
      debugPrint('Error getting phase names: $e');
    }
    return {
      'phase_name': 'phase_1',
      'logphase_name': null,
      'sound_name': 'sound_data',
      'temp_name': 'temp_data',
      'vibration_name': 'vibration_data',
    };
  }

  static Future<Map<String, dynamic>> getLatestSoundData() async {
    try {
      final snapshot = await _soundRef
          .orderByKey()
          .limitToLast(1)
          .get()
          .timeout(const Duration(seconds: 5));

      if (snapshot.exists) {
        final data = snapshot.children.first.value as Map<dynamic, dynamic>;
        return {
          'audioMFCC1': data['audioMFCC1'] ?? 0,
          'audioMFCC2': data['audioMFCC2'] ?? 0,
          'audioMFCC3': data['audioMFCC3'] ?? 0,
          'audioMFCC4': data['audioMFCC4'] ?? 0,
          'audioMFCC5': data['audioMFCC5'] ?? 0,
          'audioMFCC6': data['audioMFCC6'] ?? 0,
          'audioMFCC7': data['audioMFCC7'] ?? 0,
          'audioMFCC8': data['audioMFCC8'] ?? 0,
          'audioPeak': data['audioPeak'] ?? 0,
          'audioRMS': data['audioRMS'] ?? 0,
          'audioEnergy': data['audioEnergy'] ?? 0,
          'audioSpectralCentroid': data['audioSpectralCentroid'] ?? 0,
          'audioSpectralFlatness': data['audioSpectralFlatness'] ?? 0,
          'audioSpectralBandwidth': data['audioSpectralBandwidth'] ?? 0,
          'audioSpectralRolloff': data['audioSpectralRolloff'] ?? 0,
          'audioCrestFactor': data['audioCrestFactor'] ?? 0,
          'timestamp': DateTime.now().toIso8601String(),
        };
      }
    } catch (e) {
      debugPrint('Error getting sound data: $e');
    }
    return {};
  }

  static Future<Map<String, dynamic>> getLatestTempData() async {
    try {
      final snapshot = await _tempRef
          .orderByKey()
          .limitToLast(1)
          .get()
          .timeout(const Duration(seconds: 5));

      if (snapshot.exists) {
        final data = snapshot.children.first.value as Map<dynamic, dynamic>;
        return {
          'tempCurrent': data['tempCurrent'] ?? 0,
          'tempDerivative': data['tempDerivative'] ?? 0,
          'tempMovingAverage': data['tempMovingAverage'] ?? 0,
          'tempStdDev': data['tempStdDev'] ?? 0,
          'timestamp': DateTime.now().toIso8601String(),
        };
      }
    } catch (e) {
      debugPrint('Error getting temp data: $e');
    }
    return {};
  }

  static Future<Map<String, dynamic>> getLatestVibrationData() async {
    try {
      final snapshot = await _vibrationRef
          .orderByKey()
          .limitToLast(1)
          .get()
          .timeout(const Duration(seconds: 5));

      if (snapshot.exists) {
        final data = snapshot.children.first.value as Map<dynamic, dynamic>;
        return {
          'vibMagnitude': data['vibMagnitude'] ?? 0,
          'vibRMS_X': data['vibRMS_X'] ?? 0,
          'vibRMS_Y': data['vibRMS_Y'] ?? 0,
          'vibRMS_Z': data['vibRMS_Z'] ?? 0,
          'vibStdDev': data['vibStdDev'] ?? 0,
          'timestamp': DateTime.now().toIso8601String(),
        };
      }
    } catch (e) {
      debugPrint('Error getting vibration data: $e');
    }
    return {};
  }

  static Future<bool> sendToExternalFirebase({
    required String path,
    required Map<String, dynamic> data,
  }) async {
    try {
      final url = '$_externalDatabaseUrl$path.json';
      final response = await http.put(
        Uri.parse(url),
        body: json.encode(data),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        debugPrint('✅ Data sent to external Firebase: $path');
        return true;
      } else {
        debugPrint(
          'Error sending data: ${response.statusCode} ${response.body}',
        );
        return false;
      }
    } catch (e) {
      debugPrint('Error sending to external Firebase: $e');
      return false;
    }
  }

  /// Gets the count of existing readings for a specific sensor and phase
  static Future<int> getExistingReadingCount({
    required String sensorName,
    required String phaseName,
  }) async {
    try {
      final path = '${sensorName}_$phaseName';
      final url = '$_externalDatabaseUrl$path.json?shallow=true';
      final response = await http
          .get(Uri.parse(url), headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 && response.body != 'null') {
        final data = json.decode(response.body) as Map<String, dynamic>?;
        if (data != null) {
          debugPrint('📊 Found ${data.length} existing readings in $path');
          return data.length;
        }
      }
    } catch (e) {
      debugPrint('Error getting existing reading count: $e');
    }
    return 0;
  }

  /// Gets the maximum existing reading count across all selected sensors for a phase
  static Future<int> getMaxExistingReadingCount({
    required bool soundSelected,
    required bool tempSelected,
    required bool vibrationSelected,
  }) async {
    final phaseNames = await getPhaseNames();
    final phaseName = phaseNames['phase_name']!;
    int maxCount = 0;

    if (soundSelected) {
      final soundName = phaseNames['sound_name']!;
      final count = await getExistingReadingCount(
        sensorName: soundName,
        phaseName: phaseName,
      );
      if (count > maxCount) maxCount = count;
    }

    if (tempSelected) {
      final tempName = phaseNames['temp_name']!;
      final count = await getExistingReadingCount(
        sensorName: tempName,
        phaseName: phaseName,
      );
      if (count > maxCount) maxCount = count;
    }

    if (vibrationSelected) {
      final vibrationName = phaseNames['vibration_name']!;
      final count = await getExistingReadingCount(
        sensorName: vibrationName,
        phaseName: phaseName,
      );
      if (count > maxCount) maxCount = count;
    }

    debugPrint('📊 Max existing reading count: $maxCount');
    return maxCount;
  }

  /// Sends sensor reading to external Firebase with proper naming
  static Future<void> sendSensorReading({
    required bool soundSelected,
    required bool tempSelected,
    required bool vibrationSelected,
    required int readingIndex,
  }) async {
    final phaseNames = await getPhaseNames();
    final phaseName = phaseNames['phase_name']!;

    if (soundSelected) {
      final soundData = await getLatestSoundData();
      if (soundData.isNotEmpty) {
        final soundName = phaseNames['sound_name']!;
        final path = '${soundName}_$phaseName/reading_$readingIndex';
        await sendToExternalFirebase(path: path, data: soundData);
      }
    }

    if (tempSelected) {
      final tempData = await getLatestTempData();
      if (tempData.isNotEmpty) {
        final tempName = phaseNames['temp_name']!;
        final path = '${tempName}_$phaseName/reading_$readingIndex';
        await sendToExternalFirebase(path: path, data: tempData);
      }
    }

    if (vibrationSelected) {
      final vibrationData = await getLatestVibrationData();
      if (vibrationData.isNotEmpty) {
        final vibrationName = phaseNames['vibration_name']!;
        final path = '${vibrationName}_$phaseName/reading_$readingIndex';
        await sendToExternalFirebase(path: path, data: vibrationData);
      }
    }
  }

  /// Gets the maximum existing reading count for logging across all selected sensors
  static Future<int> getMaxExistingLogReadingCount({
    required bool soundSelected,
    required bool tempSelected,
    required bool vibrationSelected,
  }) async {
    final phaseNames = await getPhaseNames();
    final logPhaseName = phaseNames['logphase_name'];
    if (logPhaseName == null || logPhaseName.isEmpty) return 0;

    int maxCount = 0;

    if (soundSelected) {
      final soundName = phaseNames['sound_name']!;
      final count = await getExistingReadingCount(
        sensorName: soundName,
        phaseName: logPhaseName,
      );
      if (count > maxCount) maxCount = count;
    }

    if (tempSelected) {
      final tempName = phaseNames['temp_name']!;
      final count = await getExistingReadingCount(
        sensorName: tempName,
        phaseName: logPhaseName,
      );
      if (count > maxCount) maxCount = count;
    }

    if (vibrationSelected) {
      final vibrationName = phaseNames['vibration_name']!;
      final count = await getExistingReadingCount(
        sensorName: vibrationName,
        phaseName: logPhaseName,
      );
      if (count > maxCount) maxCount = count;
    }

    debugPrint('📊 Max existing log reading count: $maxCount');
    return maxCount;
  }

  /// Sends sensor reading to external Firebase for logging (uses logphase_name)
  static Future<void> sendLogSensorReading({
    required bool soundSelected,
    required bool tempSelected,
    required bool vibrationSelected,
    required int readingIndex,
  }) async {
    final phaseNames = await getPhaseNames();
    final logPhaseName = phaseNames['logphase_name'];
    if (logPhaseName == null || logPhaseName.isEmpty) {
      debugPrint('❌ No log phase name set');
      return;
    }

    if (soundSelected) {
      final soundData = await getLatestSoundData();
      if (soundData.isNotEmpty) {
        final soundName = phaseNames['sound_name']!;
        final path = '${soundName}_$logPhaseName/reading_$readingIndex';
        await sendToExternalFirebase(path: path, data: soundData);
      }
    }

    if (tempSelected) {
      final tempData = await getLatestTempData();
      if (tempData.isNotEmpty) {
        final tempName = phaseNames['temp_name']!;
        final path = '${tempName}_$logPhaseName/reading_$readingIndex';
        await sendToExternalFirebase(path: path, data: tempData);
      }
    }

    if (vibrationSelected) {
      final vibrationData = await getLatestVibrationData();
      if (vibrationData.isNotEmpty) {
        final vibrationName = phaseNames['vibration_name']!;
        final path = '${vibrationName}_$logPhaseName/reading_$readingIndex';
        await sendToExternalFirebase(path: path, data: vibrationData);
      }
    }
  }
}
