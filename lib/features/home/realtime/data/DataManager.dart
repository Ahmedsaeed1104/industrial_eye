// data_manager.dart
import 'package:predective_maintenance_graduation_app/features/home/realtime/data/service.dart';

class DataManager {
  final FirebaseService _firebaseService = FirebaseService();

  FirebaseService get firebaseService => _firebaseService;

  Future<Map<String, dynamic>> getInitialData({int historyCount = 10}) async {
    try {
      await _firebaseService.fetchInitialData(historyCount: historyCount);

      return {
        'temp': _firebaseService.lastTemperature,
        'sound': _firebaseService.lastSound,
        'vibration': _firebaseService.lastVibration,
        'tempHistory': _firebaseService.temperatureHistory,
        'soundHistory': _firebaseService.soundHistory,
        'vibrationHistory': _firebaseService.vibrationHistory,
        'timestampHistory': _firebaseService.timestampHistory, // أضف هذا
      };
    } catch (e) {
      print('Error fetching initial data: $e');
      return _getDefaultData();
    }
  }

  // Streams للبيانات الحية
  Stream<double> get temperatureStream => _firebaseService.temperatureStream;
  Stream<double> get soundStream => _firebaseService.soundStream;
  Stream<double> get vibrationStream => _firebaseService.vibrationStream;

  Stream<List<double>> get temperatureHistoryStream =>
      _firebaseService.temperatureHistoryStream;
  Stream<List<double>> get soundHistoryStream =>
      _firebaseService.soundHistoryStream;
  Stream<List<double>> get vibrationHistoryStream =>
      _firebaseService.vibrationHistoryStream;

  void dispose() {
    _firebaseService.dispose();
  }

  Map<String, dynamic> _getDefaultData() {
    // إنشاء timestamps افتراضية
    final defaultTimestamps = List.generate(20, (index) {
      final now = DateTime.now();
      final time = now.subtract(Duration(minutes: (20 - index) * 10));
      return "${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')} ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:${time.second.toString().padLeft(2, '0')}";
    });

    return {
      'temp': 33.0,
      'sound': 500.0,
      'vibration': 1.2,
      'tempHistory': [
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
      ],
      'soundHistory': [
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
      ],
      'vibrationHistory': [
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
      ],
      'timestampHistory': defaultTimestamps, // أضف هذا
    };
  }
}
