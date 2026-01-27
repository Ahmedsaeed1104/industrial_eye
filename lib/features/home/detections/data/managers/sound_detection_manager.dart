import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:industrial_eye/core/services/supabase_storage_service.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class SoundDetectionService {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref().child(
    "soundSensorDataFeatures",
  );
  final SupabaseStorageService _storage = SupabaseStorageService();
  Interpreter? _interpreter;

  List<double> _mean = [];
  List<double> _std = [];
  double _threshold = 0.0;
  String? _trainingImagePath;

  bool _isModelLoaded = false;
  bool _isParamsLoaded = false;

  Future<void> initialize() async {
    debugPrint('Starting sound detection service (Supabase)...');

    await Future.wait([
      _loadModel(),
      _loadNormalizationParams(),
      _loadTrainingImage(),
    ]);

    debugPrint('Sound detection service initialized');
  }

  Future<void> _loadModel() async {
    try {
      debugPrint('Loading TFLite model from Supabase...');

      const bucketName = 'sound';
      const modelName = 'sound_anomaly_detector.tflite';

      final modelFile = await _storage.downloadFile(
        bucketName: bucketName,
        fileName: modelName,
      );

      _interpreter = Interpreter.fromFile(modelFile);
      _isModelLoaded = true;

      debugPrint('Sound model loaded successfully!');
    } catch (e) {
      debugPrint('Error loading sound model: $e');
      _isModelLoaded = false;
    }
  }

  Future<void> _loadNormalizationParams() async {
    try {
      debugPrint('Loading normalization params from Supabase...');

      const bucketName = 'sound';
      const paramsName = 'sound_params.json';

      final params = await _storage.downloadJsonParams(
        bucketName: bucketName,
        fileName: paramsName,
      );

      _mean = (params['mean'] as List)
          .map((e) => (e as num).toDouble())
          .toList();
      _std = (params['std'] as List).map((e) => (e as num).toDouble()).toList();
      _threshold = (params['threshold'] as num).toDouble();

      _isParamsLoaded = true;

      debugPrint('Sound normalization params loaded');
    } catch (e) {
      debugPrint('Error loading sound normalization params: $e');
      _isParamsLoaded = false;
    }
  }

  Future<void> _loadTrainingImage() async {
    try {
      debugPrint('Loading training image from Supabase...');

      const bucketName = 'sound';
      const imageName = 'sound_training_history.png';

      _trainingImagePath = await _storage.downloadTrainingImage(
        bucketName: bucketName,
        fileName: imageName,
      );

      debugPrint('Sound training image loaded: $_trainingImagePath');
    } catch (e) {
      debugPrint('Error loading sound training image: $e');
    }
  }

  String? getTrainingImagePath() => _trainingImagePath;

  Future<Map<String, dynamic>> getLatestSoundFeatures() async {
    try {
      final snapshot = await _dbRef
          .orderByKey()
          .limitToLast(1)
          .get()
          .timeout(const Duration(seconds: 5));

      if (snapshot.exists) {
        final data = snapshot.children.first.value as Map<dynamic, dynamic>;

        return {
          'audioMFCC1': (data['audioMFCC1'] ?? 0) as num,
          'audioMFCC2': (data['audioMFCC2'] ?? 0) as num,
          'audioMFCC3': (data['audioMFCC3'] ?? 0) as num,
          'audioMFCC4': (data['audioMFCC4'] ?? 0) as num,
          'audioMFCC5': (data['audioMFCC5'] ?? 0) as num,
          'audioMFCC6': (data['audioMFCC6'] ?? 0) as num,
          'audioMFCC7': (data['audioMFCC7'] ?? 0) as num,
          'audioMFCC8': (data['audioMFCC8'] ?? 0) as num,
          'audioPeak': (data['audioPeak'] ?? 0) as num,
          'audioRMS': (data['audioRMS'] ?? 0) as num,
          'audioEnergy': (data['audioEnergy'] ?? 0) as num,
          'audioSpectralCentroid': (data['audioSpectralCentroid'] ?? 0) as num,
          'audioSpectralFlatness': (data['audioSpectralFlatness'] ?? 0) as num,
          'audioSpectralBandwidth':
              (data['audioSpectralBandwidth'] ?? 0) as num,
          'audioSpectralRolloff': (data['audioSpectralRolloff'] ?? 0) as num,
          'audioCrestFactor': (data['audioCrestFactor'] ?? 0) as num,
          'timestamp': (data['timestamp'] ?? DateTime.now().toString())
              .toString(),
        };
      }
      return {};
    } catch (e) {
      debugPrint('Error fetching sound features: $e');
      return {};
    }
  }

  Future<Map<String, dynamic>> detectAnomaly(
    Map<String, dynamic> features,
  ) async {
    if (!_isModelLoaded || !_isParamsLoaded || _interpreter == null) {
      return {
        'status': 'NOT_READY',
        'message': 'Model or params not loaded',
        'isAnomaly': false,
        'confidence': 0.0,
      };
    }

    try {
      final inputShape = _interpreter!.getInputTensor(0).shape;
      final expectedFeatureCount = inputShape[1];

      final List<double> inputFeatures = [
        (features['audioMFCC1'] as num).toDouble(),
        (features['audioMFCC2'] as num).toDouble(),
        (features['audioMFCC3'] as num).toDouble(),
        (features['audioMFCC4'] as num).toDouble(),
        (features['audioMFCC5'] as num).toDouble(),
        (features['audioMFCC6'] as num).toDouble(),
        (features['audioMFCC7'] as num).toDouble(),
        (features['audioMFCC8'] as num).toDouble(),
        (features['audioPeak'] as num).toDouble(),
        (features['audioRMS'] as num).toDouble(),
        (features['audioEnergy'] as num).toDouble(),
        (features['audioSpectralCentroid'] as num).toDouble(),
        (features['audioSpectralFlatness'] as num).toDouble(),
        (features['audioSpectralBandwidth'] as num).toDouble(),
        (features['audioSpectralRolloff'] as num).toDouble(),
        (features['audioCrestFactor'] as num).toDouble(),
      ];

      if (expectedFeatureCount != inputFeatures.length) {
        debugPrint(
          'Model expects $expectedFeatureCount features but got ${inputFeatures.length}',
        );
        return {
          'status': 'ERROR',
          'message':
              'Model needs retraining. Expected $expectedFeatureCount features, got ${inputFeatures.length}',
          'isAnomaly': false,
          'confidence': 0.0,
        };
      }

      final List<double> normalizedFeatures = _normalizeFeatures(inputFeatures);

      final input = [normalizedFeatures];
      final output = List<double>.filled(
        expectedFeatureCount,
        0.0,
      ).reshape([1, expectedFeatureCount]);

      _interpreter!.run(input, output);

      final mse = _calculateMSE(normalizedFeatures, output[0]);
      final isAnomaly = mse > _threshold;

      return {
        'status': 'SUCCESS',
        'isAnomaly': isAnomaly,
        'confidence': mse,
        'mse': mse,
        'threshold': _threshold,
        'normalizedFeatures': normalizedFeatures,
        'rawFeatures': inputFeatures,
        'trainingImagePath': _trainingImagePath,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      debugPrint('Error in sound anomaly detection: $e');
      return {
        'status': 'ERROR',
        'message': e.toString(),
        'isAnomaly': false,
        'confidence': 0.0,
      };
    }
  }

  List<double> _normalizeFeatures(List<double> features) {
    final normalized = List<double>.filled(features.length, 0.0);
    for (int i = 0; i < features.length; i++) {
      if (_std[i] != 0) {
        normalized[i] = (features[i] - _mean[i]) / _std[i];
      } else {
        normalized[i] = features[i] - _mean[i];
      }
    }
    return normalized;
  }

  double _calculateMSE(List<double> input, List<double> output) {
    double sum = 0.0;
    for (int i = 0; i < input.length; i++) {
      final diff = input[i] - output[i];
      sum += diff * diff;
    }
    return sum / input.length;
  }

  void dispose() {
    _interpreter?.close();
  }
}
