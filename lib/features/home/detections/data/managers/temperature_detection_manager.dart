import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:industrial_eye/core/services/supabase_storage_service.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class TemperatureDetectionService {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref().child(
    "tempSensorDataFeatures",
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
    debugPrint('Starting temperature detection service (Supabase)...');

    await Future.wait([
      _loadModel(),
      _loadNormalizationParams(),
      _loadTrainingImage(),
    ]);

    debugPrint('Temperature detection service initialized');
  }

  Future<void> _loadModel() async {
    try {
      debugPrint('Loading temperature TFLite model from Supabase...');

      const bucketName = 'temp';
      const modelName = 'temperature_anomaly_detector.tflite';

      final modelFile = await _storage.downloadFile(
        bucketName: bucketName,
        fileName: modelName,
      );

      _interpreter = Interpreter.fromFile(modelFile);
      _isModelLoaded = true;

      debugPrint('Temperature model loaded successfully!');
    } catch (e) {
      debugPrint('Error loading temperature model: $e');
      _isModelLoaded = false;
    }
  }

  Future<void> _loadNormalizationParams() async {
    try {
      debugPrint('Loading temperature normalization params from Supabase...');

      const bucketName = 'temp';
      const paramsName = 'temperature_params.json';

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

      debugPrint('Temperature normalization params loaded');
    } catch (e) {
      debugPrint('Error loading temperature normalization params: $e');
      _isParamsLoaded = false;
    }
  }

  Future<void> _loadTrainingImage() async {
    try {
      debugPrint('Loading temperature training image from Supabase...');

      const bucketName = 'temp';
      const imageName = 'temperature_training_history.png';

      _trainingImagePath = await _storage.downloadTrainingImage(
        bucketName: bucketName,
        fileName: imageName,
      );

      debugPrint('Temperature training image loaded: $_trainingImagePath');
    } catch (e) {
      debugPrint('❌ Error loading temperature training image: $e');
    }
  }

  String? getTrainingImagePath() => _trainingImagePath;

  Future<Map<String, dynamic>> getLatestTemperatureFeatures() async {
    try {
      final snapshot = await _dbRef
          .orderByKey()
          .limitToLast(1)
          .get()
          .timeout(const Duration(seconds: 5));

      if (snapshot.exists) {
        final data = snapshot.children.first.value as Map<dynamic, dynamic>;

        return {
          'tempCurrent': (data['tempCurrent'] ?? 0) as num,
          'tempDerivative': (data['tempDerivative'] ?? 0) as num,
          'tempMovingAverage': (data['tempMovingAverage'] ?? 0) as num,
          'tempStdDev': (data['tempStdDev'] ?? 0) as num,
          'timestamp': (data['timestamp'] ?? DateTime.now().toString())
              .toString(),
        };
      }
      return {};
    } catch (e) {
      debugPrint('Error fetching temperature features: $e');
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
        (features['tempCurrent'] as num).toDouble(),
        (features['tempDerivative'] as num).toDouble(),
        (features['tempMovingAverage'] as num).toDouble(),
        (features['tempStdDev'] as num).toDouble(),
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
      debugPrint('Error in temperature anomaly detection: $e');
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
