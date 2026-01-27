import 'package:cloud_firestore/cloud_firestore.dart';

class LearningService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Updates the learn phase name in Firestore
  static Future<void> updatePhaseName(String phaseName) async {
    await _firestore.collection('learn_phase').doc('data').update({
      'phase_name': phaseName,
    });
  }

  /// Updates the log phase name in Firestore
  static Future<void> updateLogPhaseName(String logPhaseName) async {
    await _firestore.collection('learn_phase').doc('data').update({
      'logphase_name': logPhaseName,
    });
  }

  /// Updates sound time only (for logging)
  static Future<void> updateSoundTime(int time) async {
    await _firestore.collection('sound').doc('data').update({'time': time});
  }

  /// Updates temp time only (for logging)
  static Future<void> updateTempTime(int time) async {
    await _firestore.collection('temp').doc('data').update({'time': time});
  }

  /// Updates vibration time only (for logging)
  static Future<void> updateVibrationTime(int time) async {
    await _firestore.collection('vibration').doc('data').update({'time': time});
  }

  /// Updates sound learning settings
  static Future<void> updateSoundLearning({
    required bool learn,
    required int time,
  }) async {
    await _firestore.collection('sound').doc('data').update({
      'learn': learn,
      'time': time,
    });
  }

  /// Updates temperature learning settings
  static Future<void> updateTempLearning({
    required bool learn,
    required int time,
  }) async {
    await _firestore.collection('temp').doc('data').update({
      'learn': learn,
      'time': time,
    });
  }

  /// Updates vibration learning settings
  static Future<void> updateVibrationLearning({
    required bool learn,
    required int time,
  }) async {
    await _firestore.collection('vibration').doc('data').update({
      'learn': learn,
      'time': time,
    });
  }

  /// Starts learning by updating all selected sensors
  static Future<void> startLearning({
    required bool soundSelected,
    required bool tempSelected,
    required bool vibrationSelected,
    required int timeMinutes,
    required String phaseName,
  }) async {
    // Update phase name
    if (phaseName.isNotEmpty) {
      await updatePhaseName(phaseName);
    }

    // Update sound if selected
    if (soundSelected) {
      await updateSoundLearning(learn: true, time: timeMinutes);
    }

    // Update temp if selected
    if (tempSelected) {
      await updateTempLearning(learn: true, time: timeMinutes);
    }

    // Update vibration if selected
    if (vibrationSelected) {
      await updateVibrationLearning(learn: true, time: timeMinutes);
    }
  }

  /// Resets all learning values to false after timer ends
  static Future<void> resetLearning({
    required bool soundSelected,
    required bool tempSelected,
    required bool vibrationSelected,
  }) async {
    if (soundSelected) {
      await _firestore.collection('sound').doc('data').update({'learn': false});
    }

    if (tempSelected) {
      await _firestore.collection('temp').doc('data').update({'learn': false});
    }

    if (vibrationSelected) {
      await _firestore.collection('vibration').doc('data').update({
        'learn': false,
      });
    }
  }
}
