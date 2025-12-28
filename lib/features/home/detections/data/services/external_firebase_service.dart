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

  static Future<Map<String, String>> getPhaseNames() async {
    try {
      final doc = await _firestore.collection('learn_phase').doc('data').get();
      if (doc.exists) {
        final data = doc.data()!;
        return {
          'phase_name': data['phase_name'] ?? 'phase_1',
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
          'audioPeak': data['audioPeak'] ?? 0,
          'audioRMS': data['audioRMS'] ?? 0,
          'audioSpectralCentroid': data['audioSpectralCentroid'] ?? 0,
          'audioZCR': data['audioZCR'] ?? 0,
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
}
