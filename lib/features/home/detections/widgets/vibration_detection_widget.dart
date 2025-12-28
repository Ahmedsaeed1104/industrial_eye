import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:industrial_eye/core/services/notification_service.dart';
import 'package:industrial_eye/core/services/arduino_connection_monitor.dart';
import 'package:industrial_eye/features/settings/settings_screen.dart';

import '../data/services/detection_result_service.dart';
import '../data/managers/vibration_detection_manager.dart';

class VibrationDetectionWidget extends StatefulWidget {
  const VibrationDetectionWidget({super.key});

  @override
  State<VibrationDetectionWidget> createState() =>
      _VibrationDetectionWidgetState();
}

class _VibrationDetectionWidgetState extends State<VibrationDetectionWidget> {
  VibrationDetectionService? _service;
  final DetectionResultService _detectionResultService =
      DetectionResultService();
  final NotificationService _notificationService = NotificationService();
  final ArduinoConnectionMonitor _connectionMonitor =
      ArduinoConnectionMonitor();
  Map<String, dynamic> _features = {};
  Map<String, dynamic> _detectionResult = {
    'status': 'INITIALIZING',
    'message': 'Loading model and parameters...',
  };
  bool _isLoading = true;
  bool _hasConnectionError = false;
  bool _hasNetworkError = false;
  String _networkErrorMessage = '';
  Timer? _updateTimer;
  Timer? _retryTimer;
  int _retryCount = 0;
  final int _maxRetries = 3;

  // REDUCED FEATURES: 5 features (removed vibMovingAverage, vibPeak, vibFrequencyPeak)
  final List<Map<String, dynamic>> _featureCategories = [
    {
      'name': 'Vibration Magnitude',
      'keys': ['vibMagnitude', 'vibStdDev'],
      'icons': [Icons.waves, Icons.show_chart],
    },
    {
      'name': 'RMS Values',
      'keys': ['vibRMS_X', 'vibRMS_Y', 'vibRMS_Z'],
      'icons': [Icons.gps_fixed, Icons.gps_fixed, Icons.gps_fixed],
    },
  ];

  @override
  void initState() {
    super.initState();

    // Load saved connection error status immediately (depends on realtime)
    _hasConnectionError = _connectionMonitor.connectionError.value;
    if (_hasConnectionError) {
      _detectionResult = {
        'status': 'CONNECTION_ERROR',
        'message': 'No new data from Arduino',
        'timestamp': DateTime.now().toIso8601String(),
      };
    }

    _startAutoDetection();

    // Listen to connection error changes (from realtime)
    _connectionMonitor.connectionError.addListener(_onConnectionErrorChanged);

    // Listen to detection interval changes
    DetectionSettingsService.instance.detectionInterval.addListener(
      _onDetectionIntervalChanged,
    );
  }

  void _onConnectionErrorChanged() {
    if (mounted) {
      setState(() {
        _hasConnectionError = _connectionMonitor.connectionError.value;
        if (_hasConnectionError) {
          _detectionResult = {
            'status': 'CONNECTION_ERROR',
            'message': 'No new data from Arduino',
            'timestamp': DateTime.now().toIso8601String(),
          };
        }
      });
    }
  }

  void _onDetectionIntervalChanged() {
    // Restart the timer with new interval
    _updateTimer?.cancel();
    final detectionInterval =
        DetectionSettingsService.instance.detectionInterval.value;
    _updateTimer = Timer.periodic(Duration(seconds: detectionInterval), (_) {
      if (!_hasConnectionError) {
        _detectAnomaly();
      }
    });
  }

  void _startAutoDetection() {
    print('🎬 Starting vibration auto-detection system...');

    _service = VibrationDetectionService();
    _service!
        .initialize()
        .then((_) {
          if (!mounted) return;
          print('✅ Vibration service initialized successfully');
          _retryCount = 0;
          setState(() {
            _hasNetworkError = false;
            _networkErrorMessage = '';
          });

          _detectAnomaly();

          final detectionInterval =
              DetectionSettingsService.instance.detectionInterval.value;
          _updateTimer = Timer.periodic(Duration(seconds: detectionInterval), (
            _,
          ) {
            if (!_hasConnectionError && !_hasNetworkError) {
              _detectAnomaly();
            }
          });
        })
        .catchError((error) {
          print('❌ Failed to initialize vibration service: $error');

          if (_retryCount < _maxRetries) {
            _retryCount++;
            _retryTimer = Timer(const Duration(seconds: 5), () {
              if (mounted) {
                _startAutoDetection();
              }
            });
          } else {
            if (mounted) {
              setState(() {
                _hasNetworkError = true;
                _networkErrorMessage = _getNetworkErrorMessage(error);
                _detectionResult = {
                  'status': 'NETWORK_ERROR',
                  'message': _networkErrorMessage,
                  'suggestion': 'Please check your internet connection',
                };
                _isLoading = false;
              });
            }
          }
        });
  }

  String _getNetworkErrorMessage(dynamic error) {
    final errorStr = error.toString().toLowerCase();
    if (errorStr.contains('socketexception') ||
        errorStr.contains('connection refused') ||
        errorStr.contains('network is unreachable') ||
        errorStr.contains('no internet')) {
      return 'No internet connection';
    } else if (errorStr.contains('timeout')) {
      return 'Connection timed out';
    } else if (errorStr.contains('handshake') || errorStr.contains('ssl')) {
      return 'Secure connection failed';
    } else if (errorStr.contains('supabase') || errorStr.contains('storage')) {
      return 'Failed to download model files';
    }
    return 'Network error occurred';
  }

  void _retryConnection() {
    setState(() {
      _hasNetworkError = false;
      _networkErrorMessage = '';
      _retryCount = 0;
      _detectionResult = {
        'status': 'INITIALIZING',
        'message': 'Retrying connection...',
      };
      _isLoading = true;
    });
    _startAutoDetection();
  }

  Future<void> _detectAnomaly() async {
    if (!mounted || _service == null) return;

    // Skip detection if there's a network error
    if (_hasNetworkError) {
      return;
    }

    // Skip detection if there's a connection error (from realtime)
    if (_connectionMonitor.connectionError.value) {
      setState(() {
        _hasConnectionError = true;
        _detectionResult = {
          'status': 'CONNECTION_ERROR',
          'message': 'No new data from Arduino',
          'timestamp': DateTime.now().toIso8601String(),
        };
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = true);

    try {
      _features = await _service!.getLatestVibrationFeatures();

      if (_features.isEmpty) {
        setState(() {
          _detectionResult = {
            'status': 'NO_DATA',
            'message': 'Waiting for vibration data...',
            'timestamp': DateTime.now().toIso8601String(),
          };
          _isLoading = false;
        });
        return;
      }

      _detectionResult = await _service!.detectAnomaly(_features);

      if (_detectionResult['status'] == 'SUCCESS') {
        _saveDetectionResult();
      }
    } catch (e) {
      if (mounted) {
        final errorMessage = _getNetworkErrorMessage(e);
        final isNetworkError =
            errorMessage != 'Network error occurred' ||
            e.toString().toLowerCase().contains('socket') ||
            e.toString().toLowerCase().contains('connection');

        setState(() {
          if (isNetworkError) {
            _hasNetworkError = true;
            _networkErrorMessage = errorMessage;
            _detectionResult = {
              'status': 'NETWORK_ERROR',
              'message': errorMessage,
              'isAnomaly': false,
              'confidence': 0.0,
              'timestamp': DateTime.now().toIso8601String(),
            };
          } else {
            _detectionResult = {
              'status': 'ERROR',
              'message': 'Vibration detection error: $e',
              'isAnomaly': false,
              'confidence': 0.0,
              'timestamp': DateTime.now().toIso8601String(),
            };
          }
        });
      }
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _saveDetectionResult() {
    try {
      final isAnomaly = _detectionResult['isAnomaly'] ?? false;

      final resultToSave = {
        'isAnomaly': isAnomaly,
        'confidence': _detectionResult['confidence'] ?? 0.0,
        'mse': _detectionResult['mse'] ?? 0.0,
        'threshold': _detectionResult['threshold'] ?? 0.0,
        'status': 'SUCCESS',
        'sensorType': 'VIBRATION',
        'message':
            _detectionResult['message'] ?? 'Vibration detection completed',
        'features': Map<String, dynamic>.from(_features),
      };

      _detectionResultService.addResult(resultToSave);

      // Send notification if anomaly detected AND no connection error
      if (isAnomaly && !_connectionMonitor.connectionError.value) {
        _notificationService.showAnomalyNotification(
          title: '📳 Vibration Anomaly !',
          body: 'Abnormal vibration patterns detected. Check your equipment.',
          sensorType: 'VIBRATION',
        );
      }

      if (kDebugMode) {
        print(
          '💾 Vibration detection saved: ${isAnomaly ? 'ANOMALY' : 'NORMAL'}',
        );
      }
    } catch (e) {
      print('❌ Error saving vibration detection result: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeader(isDarkMode),
            SizedBox(height: 20.h),
            _buildContent(isDarkMode),
            // Training image section removed
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDarkMode) {
    final status = _detectionResult['status'] ?? 'UNKNOWN';
    final statusColor = _getStatusColor(status);
    final statusIcon = _getStatusIcon(status);

    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(10.r),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF9C27B0), Color(0xFF673AB7)],
            ),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: const Icon(Icons.vibration, color: Colors.white, size: 22),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Vibration Detection',
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w700,
                  color: isDarkMode ? Colors.white : Colors.grey[900],
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                'Autoencoder ML Model',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(isDarkMode ? 0.2 : 0.1),
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(statusIcon, size: 14, color: statusColor),
              SizedBox(width: 4.w),
              Text(
                _getStatusText(status),
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'SUCCESS':
        return Colors.green;
      case 'INITIALIZING':
        return Colors.blue;
      case 'NO_DATA':
        return Colors.amber;
      case 'CONNECTION_ERROR':
      case 'NETWORK_ERROR':
      case 'ERROR':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'SUCCESS':
        return Icons.check_circle;
      case 'INITIALIZING':
        return Icons.sync;
      case 'NO_DATA':
        return Icons.hourglass_empty;
      case 'CONNECTION_ERROR':
        return Icons.sensors_off;
      case 'NETWORK_ERROR':
        return Icons.wifi_off;
      case 'ERROR':
        return Icons.error_outline;
      default:
        return Icons.help_outline;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'SUCCESS':
        return 'Active';
      case 'INITIALIZING':
        return 'Loading';
      case 'NO_DATA':
        return 'Waiting';
      case 'CONNECTION_ERROR':
        return 'No Data';
      case 'NETWORK_ERROR':
        return 'Offline';
      case 'ERROR':
        return 'Error';
      default:
        return status;
    }
  }

  Widget _buildContent(bool isDarkMode) {
    final status = _detectionResult['status'] ?? 'UNKNOWN';

    switch (status) {
      case 'INITIALIZING':
        return _buildLoadingState('Loading from Supabase...', isDarkMode);
      case 'NO_DATA':
        return _buildNoDataState(isDarkMode);
      case 'CONNECTION_ERROR':
        return _buildConnectionErrorState(isDarkMode);
      case 'NETWORK_ERROR':
        return _buildNetworkErrorState(isDarkMode);
      case 'NOT_READY':
      case 'ERROR':
        return _buildErrorState(
          _detectionResult['message'] ?? 'Error',
          isDarkMode,
        );
      case 'SUCCESS':
        return _buildSuccessState(isDarkMode);
      default:
        return _buildLoadingState('Loading...', isDarkMode);
    }
  }

  Widget _buildNetworkErrorState(bool isDarkMode) {
    return Container(
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDarkMode
              ? [const Color(0xFF3D2E1F), const Color(0xFF2D2418)]
              : [Colors.orange.shade50, Colors.orange.shade100],
        ),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDarkMode ? Colors.orange.shade700 : Colors.orange.shade200,
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: isDarkMode
                  ? Colors.orange.withValues(alpha: 0.2)
                  : Colors.orange.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.wifi_off_rounded,
              size: 32,
              color: Colors.orange.shade600,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'Network Error',
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
              color: isDarkMode
                  ? Colors.orange.shade300
                  : Colors.orange.shade800,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            _networkErrorMessage.isNotEmpty
                ? _networkErrorMessage
                : 'Unable to download model files',
            style: TextStyle(
              fontSize: 13.sp,
              color: isDarkMode
                  ? Colors.orange.shade200
                  : Colors.orange.shade700,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 16.h),
          OutlinedButton.icon(
            onPressed: _retryConnection,
            icon: Icon(Icons.refresh, size: 18, color: Colors.orange.shade600),
            label: Text(
              'Retry',
              style: TextStyle(
                color: Colors.orange.shade600,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.orange.shade400, width: 1.5),
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 10.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25.r),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionErrorState(bool isDarkMode) {
    return Container(
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDarkMode
              ? [const Color(0xFF3D1F1F), const Color(0xFF2D1818)]
              : [Colors.red.shade50, Colors.red.shade100],
        ),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDarkMode ? Colors.red.shade700 : Colors.red.shade200,
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: isDarkMode
                  ? Colors.red.withValues(alpha: 0.2)
                  : Colors.red.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.sensors_off_rounded,
              size: 32,
              color: Colors.red.shade500,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'No Arduino Data',
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
              color: isDarkMode ? Colors.red.shade300 : Colors.red.shade800,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Waiting for sensor data...',
            style: TextStyle(
              fontSize: 13.sp,
              color: isDarkMode ? Colors.red.shade200 : Colors.red.shade600,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 12.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Colors.red.shade400,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                'Auto-retry enabled',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: isDarkMode ? Colors.red.shade300 : Colors.red.shade500,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState(String message, bool isDarkMode) {
    return Container(
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDarkMode
              ? [const Color(0xFF2D1F3D), const Color(0xFF231835)]
              : [Colors.purple.shade50, Colors.deepPurple.shade50],
        ),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDarkMode ? Colors.purple.shade700 : Colors.purple.shade200,
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(
                const Color(0xFF9C27B0),
              ),
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            message,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: isDarkMode
                  ? Colors.purple.shade200
                  : Colors.purple.shade700,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            'Downloading model from Supabase...',
            style: TextStyle(
              fontSize: 12.sp,
              color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoDataState(bool isDarkMode) {
    return Container(
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDarkMode
              ? [const Color(0xFF2D2D1F), const Color(0xFF252518)]
              : [Colors.amber.shade50, Colors.yellow.shade50],
        ),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDarkMode ? Colors.amber.shade700 : Colors.amber.shade200,
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: isDarkMode
                  ? Colors.amber.withValues(alpha: 0.2)
                  : Colors.amber.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.hourglass_empty_rounded,
              size: 32,
              color: Colors.amber.shade600,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'Waiting for Data',
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
              color: isDarkMode ? Colors.amber.shade300 : Colors.amber.shade800,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Model ready, waiting for vibration readings',
            style: TextStyle(
              fontSize: 13.sp,
              color: isDarkMode ? Colors.amber.shade200 : Colors.amber.shade700,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message, bool isDarkMode) {
    return Container(
      padding: EdgeInsets.all(24.r),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDarkMode
              ? [const Color(0xFF3D1F1F), const Color(0xFF2D1818)]
              : [Colors.red.shade50, Colors.red.shade100],
        ),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDarkMode ? Colors.red.shade700 : Colors.red.shade200,
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: isDarkMode
                  ? Colors.red.withValues(alpha: 0.2)
                  : Colors.red.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.error_outline_rounded,
              size: 32,
              color: Colors.red.shade500,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'Error',
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
              color: isDarkMode ? Colors.red.shade300 : Colors.red.shade800,
            ),
          ),
          SizedBox(height: 8.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13.sp,
                color: isDarkMode ? Colors.red.shade200 : Colors.red.shade600,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(height: 16.h),
          OutlinedButton.icon(
            onPressed: _detectAnomaly,
            icon: Icon(Icons.refresh, size: 18, color: Colors.red.shade500),
            label: Text(
              'Retry',
              style: TextStyle(
                color: Colors.red.shade500,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.red.shade400, width: 1.5),
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 10.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25.r),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessState(bool isDarkMode) {
    final isAnomaly = _detectionResult['isAnomaly'] ?? false;
    final magnitude = _features['vibMagnitude'] ?? 0;

    return Column(
      children: [
        _buildAnomalyCard(isAnomaly, magnitude, isDarkMode),
        SizedBox(height: 20.h),
        _buildFeaturesGrid(isDarkMode),
      ],
    );
  }

  Widget _buildAnomalyCard(bool isAnomaly, double magnitude, bool isDarkMode) {
    return Container(
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isAnomaly
              ? [Colors.red.shade600, Colors.orange.shade600]
              : [Colors.green.shade600, Colors.teal.shade600],
        ),
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: (isAnomaly ? Colors.red : Colors.green).withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isAnomaly ? Icons.warning : Icons.check_circle,
                color: Colors.white,
                size: 24,
              ),
              SizedBox(width: 12.w),
              Text(
                isAnomaly ? 'VIBRATION ANOMALY' : 'VIBRATION NORMAL',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Text(
            'Magnitude: ${magnitude.toStringAsFixed(2)} g',
            style: TextStyle(
              fontSize: 24.sp,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            isAnomaly
                ? 'Unusual vibration patterns detected'
                : 'Vibration within normal limits',
            style: TextStyle(
              fontSize: 13.sp,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesGrid(bool isDarkMode) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vibration Features',
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
            color: isDarkMode ? Colors.white : Colors.grey[900],
          ),
        ),

        SizedBox(height: 12.h),

        ..._featureCategories.map((category) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Text(
                  category['name'],
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w500,
                    color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
              ),

              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                childAspectRatio: 3,
                crossAxisSpacing: 12.w,
                mainAxisSpacing: 8.h,
                children: List.generate(category['keys'].length, (index) {
                  final key = category['keys'][index];
                  final icon = category['icons'][index];
                  final value = _features[key] ?? 0;

                  return Container(
                    padding: EdgeInsets.all(3.r),
                    decoration: BoxDecoration(
                      color: isDarkMode
                          ? const Color(0xFF0F172A)
                          : Colors.grey[50],
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Row(
                      children: [
                        Icon(icon, size: 16, color: Colors.purple),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _formatFeatureName(key.toString()),
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: isDarkMode
                                      ? Colors.grey[400]
                                      : Colors.grey[600],
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                _formatValue(value),
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w700,
                                  color: isDarkMode
                                      ? Colors.white
                                      : Colors.grey[900],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),

              SizedBox(height: 16.h),
            ],
          );
        }),
      ],
    );
  }

  String _formatFeatureName(String key) {
    final Map<String, String> featureNames = {
      'vibFrequencyPeak': 'Freq Peak',
      'vibMagnitude': 'Magnitude',
      'vibMovingAverage': 'Moving Avg',
      'vibPeak': 'Peak',
      'vibRMS_X': 'RMS X',
      'vibRMS_Y': 'RMS Y',
      'vibRMS_Z': 'RMS Z',
      'vibStdDev': 'Std Dev',
    };

    return featureNames[key] ?? key;
  }

  String _formatValue(dynamic value) {
    if (value is num) {
      return value.toStringAsFixed(2);
    }
    return value.toString();
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    _retryTimer?.cancel();
    _connectionMonitor.connectionError.removeListener(
      _onConnectionErrorChanged,
    );
    DetectionSettingsService.instance.detectionInterval.removeListener(
      _onDetectionIntervalChanged,
    );
    _service?.dispose();
    super.dispose();
  }
}
