import 'dart:async';

import 'package:flutter/material.dart';
import 'package:industrial_eye/core/services/arduino_connection_monitor.dart';
import 'package:industrial_eye/core/services/notification_service.dart';
import 'package:industrial_eye/features/home/detections/data/services/background_detection_manager.dart';
import 'package:industrial_eye/features/home/detections/widgets/learning_dialog.dart';
import 'package:industrial_eye/features/home/detections/widgets/logging_dialog.dart';
import 'package:industrial_eye/features/home/detections/widgets/sound_detection_widget.dart';
import 'package:industrial_eye/features/home/detections/widgets/temperature_detection_widget.dart';
import 'package:industrial_eye/features/home/detections/widgets/vibration_detection_widget.dart';
import 'package:industrial_eye/features/settings/settings_screen.dart';

class DetectionsScreen extends StatefulWidget {
  const DetectionsScreen({super.key});

  @override
  State<DetectionsScreen> createState() => _DetectionsScreenState();
}

class _DetectionsScreenState extends State<DetectionsScreen>
    with SingleTickerProviderStateMixin {
  bool _isSystemExpanded = false;
  int _currentTab = 0;
  final List<String> _tabs = ['Sound', 'Temperature', 'Vibration'];
  final ArduinoConnectionMonitor _connectionMonitor =
      ArduinoConnectionMonitor();
  final BackgroundDetectionManager _detectionManager =
      BackgroundDetectionManager();

  int _countdownSeconds = 30;
  Timer? _countdownTimer;
  bool _isDetecting = false;

  late AnimationController _notificationAnimationController;
  late Animation<double> _notificationAnimation;
  bool _hasNotification = false;

  int _detectionInterval = 20;
  int _notificationInterval = 60;

  bool _hasArduinoConnection = true;

  @override
  void initState() {
    super.initState();
    _loadDetectionSettings();
    _startCountdownTimer();
    _initializeNotificationAnimation();
    _hasArduinoConnection = !_connectionMonitor.connectionError.value;
    NotificationService.hasNewNotification.addListener(_onNotificationReceived);
    _connectionMonitor.connectionError.addListener(_onConnectionChanged);
    DetectionSettingsService.instance.detectionInterval.addListener(
      _onDetectionSettingsChanged,
    );
    DetectionSettingsService.instance.notificationInterval.addListener(
      _onDetectionSettingsChanged,
    );
  }

  void _onConnectionChanged() {
    if (mounted) {
      setState(() {
        _hasArduinoConnection = !_connectionMonitor.connectionError.value;
      });
    }
  }

  void _loadDetectionSettings() {
    _detectionInterval =
        DetectionSettingsService.instance.detectionInterval.value;
    _notificationInterval =
        DetectionSettingsService.instance.notificationInterval.value;
  }

  void _onDetectionSettingsChanged() {
    if (mounted) {
      setState(() {
        _detectionInterval =
            DetectionSettingsService.instance.detectionInterval.value;
        _notificationInterval =
            DetectionSettingsService.instance.notificationInterval.value;
        _countdownSeconds = _detectionInterval;
      });
      _startCountdownTimer();
    }
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownSeconds = _detectionInterval;

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdownSeconds > 0) {
        setState(() {
          _countdownSeconds--;
        });
      } else {
        setState(() {
          _countdownSeconds = _detectionInterval;
          _isDetecting = true;
        });

        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            setState(() {
              _isDetecting = false;
            });
          }
        });
      }
    });
  }

  void _initializeNotificationAnimation() {
    _notificationAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _notificationAnimation = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: 1.0,
          end: 1.3,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(
          begin: 1.3,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
    ]).animate(_notificationAnimationController);
  }

  void _triggerNotificationAnimation() {
    setState(() {
      _hasNotification = true;
    });

    _notificationAnimationController.repeat(reverse: true);

    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        _notificationAnimationController.stop();
        setState(() {
          _hasNotification = false;
        });
      }
    });
  }

  void _onNotificationReceived() {
    if (NotificationService.hasNewNotification.value) {
      _triggerNotificationAnimation();
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _notificationAnimationController.dispose();
    NotificationService.hasNewNotification.removeListener(
      _onNotificationReceived,
    );
    _connectionMonitor.connectionError.removeListener(_onConnectionChanged);
    DetectionSettingsService.instance.detectionInterval.removeListener(
      _onDetectionSettingsChanged,
    );
    DetectionSettingsService.instance.notificationInterval.removeListener(
      _onDetectionSettingsChanged,
    );
    super.dispose();
  }

  String _formatInterval(int seconds) {
    if (seconds < 60) {
      return '${seconds}s';
    } else {
      return '${seconds ~/ 60}m';
    }
  }

  void _showLearningDialog() {
    if (_connectionMonitor.hasConnectionError) {
      _showNoConnectionSnackBar();
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const LearningDialog(),
    );
  }

  void _showLoggingDialog() {
    if (_connectionMonitor.hasConnectionError) {
      _showNoConnectionSnackBar();
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const LoggingDialog(),
    );
  }

  void _showNoConnectionSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.wifi_off, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            const Text(
              'No Arduino Connection',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showDataAcquisitionOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
        return Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Data Acquisition',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDarkMode ? Colors.white : Colors.grey[900],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose an option',
                style: TextStyle(
                  fontSize: 14,
                  color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildOptionCard(
                        icon: Icons.model_training,
                        label: 'Learning',
                        description: 'Train ML models',
                        color: Colors.blueAccent,
                        onTap: () {
                          Navigator.pop(context);
                          _showLearningDialog();
                        },
                        isDarkMode: isDarkMode,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildOptionCard(
                        icon: Icons.save_alt,
                        label: 'Logging',
                        description: 'Record sensor data',
                        color: Colors.teal,
                        onTap: () {
                          Navigator.pop(context);
                          _showLoggingDialog();
                        },
                        isDarkMode: isDarkMode,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOptionCard({
    required IconData icon,
    required String label,
    required String description,
    required Color color,
    required VoidCallback onTap,
    required bool isDarkMode,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF334155) : Colors.grey[50],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3), width: 1),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isDarkMode ? Colors.white : Colors.grey[900],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(
                fontSize: 12,
                color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showDataAcquisitionOptions,
        backgroundColor: Colors.indigo,
        icon: const Icon(Icons.data_usage, color: Colors.white),
        label: const Text(
          'Data Acquisition',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: isDarkMode
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                )
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFF8FAFC), Color(0xFFE2E8F0)],
                ),
        ),
        child: Column(
          children: [
            _buildHeader(isDarkMode),
            _buildTabs(isDarkMode),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      _buildCurrentWidget(),
                      const SizedBox(height: 24),
                      _buildSystemStatusCard(isDarkMode),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentWidget() {
    switch (_currentTab) {
      case 0:
        return const SoundDetectionWidget();
      case 1:
        return const TemperatureDetectionWidget();
      case 2:
        return const VibrationDetectionWidget();
      default:
        return const SoundDetectionWidget();
    }
  }

  Widget _buildHeader(bool isDarkMode) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Icon(Icons.security, color: Colors.blueAccent, size: 32),
              Row(children: [_buildAnimatedNotificationBadge(isDarkMode)]),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'ML Anomaly Detection',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: isDarkMode ? Colors.white : Colors.grey[900],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Real-time autoencoder models from Supabase',
            style: TextStyle(
              fontSize: 14,
              color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blueAccent, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.timer, size: 14, color: Colors.blueAccent),
                    const SizedBox(width: 4),
                    Text(
                      'Detection: ${_formatInterval(_detectionInterval)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.blueAccent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.notifications,
                      size: 14,
                      color: Colors.orange,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Notify: ${_formatInterval(_notificationInterval)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.orange,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedNotificationBadge(bool isDarkMode) {
    return AnimatedBuilder(
      animation: _notificationAnimation,
      builder: (context, child) {
        return Container(
          padding: EdgeInsets.all(_hasNotification ? 10 : 8),
          decoration: BoxDecoration(
            color: _hasNotification
                ? Colors.red.withOpacity(0.2)
                : Colors.red.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(
              color: _hasNotification ? Colors.red : Colors.red.shade600,
              width: _hasNotification ? 2 : 1,
            ),
            boxShadow: _hasNotification
                ? [
                    BoxShadow(
                      color: Colors.red.withOpacity(0.4),
                      blurRadius: 8,
                      spreadRadius: 1,
                      offset: const Offset(0, 0),
                    ),
                  ]
                : [],
          ),
          child: Transform.scale(
            scale: _notificationAnimation.value,
            child: Icon(
              _hasNotification
                  ? Icons.notifications_active
                  : Icons.notifications_none,
              color: _hasNotification ? Colors.red : Colors.red.shade600,
              size: 20,
            ),
          ),
        );
      },
    );
  }

  Widget _buildTabs(bool isDarkMode) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF334155) : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: List.generate(_tabs.length, (index) {
            final isSelected = _currentTab == index;
            Color tabColor;
            switch (index) {
              case 0:
                tabColor = const Color(0xFF4F46E5);
                break;
              case 1:
                tabColor = Colors.orange;
                break;
              case 2:
                tabColor = Colors.purple;
                break;
              default:
                tabColor = Colors.blueAccent;
            }

            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _currentTab = index),
                child: Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isSelected ? tabColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _getTabIcon(index),
                          size: 16,
                          color: isSelected
                              ? Colors.white
                              : isDarkMode
                              ? Colors.grey[300]
                              : Colors.grey[600],
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _tabs[index],
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : isDarkMode
                                ? Colors.grey[300]
                                : Colors.grey[600],
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  IconData _getTabIcon(int index) {
    switch (index) {
      case 0:
        return Icons.volume_up;
      case 1:
        return Icons.thermostat;
      case 2:
        return Icons.vibration;
      default:
        return Icons.sensors;
    }
  }

  Widget _buildSystemStatusCard(bool isDarkMode) {
    final isModelsInitialized = _detectionManager.isInitialized;
    final isDetectionRunning = _detectionManager.isRunning;
    final soundStatus =
        _detectionManager.soundResult['status'] ?? 'NOT_STARTED';
    final tempStatus = _detectionManager.tempResult['status'] ?? 'NOT_STARTED';
    final vibrationStatus =
        _detectionManager.vibrationResult['status'] ?? 'NOT_STARTED';

    int activeModels = 0;
    if (soundStatus == 'SUCCESS' || soundStatus == 'NO_DATA') activeModels++;
    if (tempStatus == 'SUCCESS' || tempStatus == 'NO_DATA') activeModels++;
    if (vibrationStatus == 'SUCCESS' || vibrationStatus == 'NO_DATA')
      activeModels++;

    final hasNetworkError =
        soundStatus == 'ERROR' ||
        tempStatus == 'ERROR' ||
        vibrationStatus == 'ERROR';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          ListTile(
            onTap: () => setState(() => _isSystemExpanded = !_isSystemExpanded),
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _getOverallStatusColor(
                  isModelsInitialized,
                  _hasArduinoConnection,
                  hasNetworkError,
                ).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _getOverallStatusIcon(
                  isModelsInitialized,
                  _hasArduinoConnection,
                  hasNetworkError,
                ),
                color: _getOverallStatusColor(
                  isModelsInitialized,
                  _hasArduinoConnection,
                  hasNetworkError,
                ),
              ),
            ),
            title: Text(
              'System Status',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isDarkMode ? Colors.white : Colors.grey[900],
              ),
            ),
            subtitle: Text(
              _getOverallStatusText(
                isModelsInitialized,
                _hasArduinoConnection,
                hasNetworkError,
              ),
              style: TextStyle(
                color: _getOverallStatusColor(
                  isModelsInitialized,
                  _hasArduinoConnection,
                  hasNetworkError,
                ),
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing: Icon(
              _isSystemExpanded ? Icons.expand_less : Icons.expand_more,
              color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          if (_isSystemExpanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  const SizedBox(height: 12),
                  _buildStatusItem(
                    'Arduino Connection',
                    _hasArduinoConnection
                        ? 'Connected - Receiving data'
                        : 'Disconnected - No new data',
                    _hasArduinoConnection ? Colors.green : Colors.red,
                    _hasArduinoConnection,
                  ),
                  _buildStatusItem(
                    'ML Models',
                    isModelsInitialized
                        ? 'Loaded from Supabase ($activeModels/3 active)'
                        : 'Loading from Supabase...',
                    isModelsInitialized ? Colors.green : Colors.orange,
                    isModelsInitialized,
                  ),
                  _buildStatusItem(
                    'Sound Detection',
                    _getModelStatusText(soundStatus),
                    _getModelStatusColor(soundStatus),
                    soundStatus == 'SUCCESS',
                  ),
                  _buildStatusItem(
                    'Temperature Detection',
                    _getModelStatusText(tempStatus),
                    _getModelStatusColor(tempStatus),
                    tempStatus == 'SUCCESS',
                  ),
                  _buildStatusItem(
                    'Vibration Detection',
                    _getModelStatusText(vibrationStatus),
                    _getModelStatusColor(vibrationStatus),
                    vibrationStatus == 'SUCCESS',
                  ),
                  _buildStatusItem(
                    'Background Detection',
                    isDetectionRunning
                        ? 'Running every ${_formatInterval(_detectionInterval)}'
                        : 'Stopped',
                    isDetectionRunning ? Colors.green : Colors.grey,
                    isDetectionRunning,
                  ),
                  _buildStatusItem(
                    'Notifications',
                    _hasNotification
                        ? 'New alert received!'
                        : 'Enabled - Min interval ${_formatInterval(_notificationInterval)}',
                    _hasNotification ? Colors.red : Colors.green,
                    true,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDarkMode
                          ? const Color(0xFF0F172A)
                          : Colors.grey[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SYSTEM DETAILS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isDarkMode
                                ? Colors.grey[400]
                                : Colors.grey[500],
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildDetailRow(
                          Icons.cloud_download,
                          'Models: Supabase Storage',
                          isModelsInitialized ? Colors.green : Colors.orange,
                          isDarkMode,
                        ),
                        const SizedBox(height: 4),
                        _buildDetailRow(
                          Icons.storage,
                          'Data: Firebase Realtime DB',
                          _hasArduinoConnection ? Colors.green : Colors.red,
                          isDarkMode,
                        ),
                        const SizedBox(height: 4),
                        _buildDetailRow(
                          Icons.auto_awesome,
                          '$activeModels/3 Autoencoder Models Active',
                          activeModels == 3 ? Colors.green : Colors.orange,
                          isDarkMode,
                        ),
                        const SizedBox(height: 4),
                        _buildDetailRow(
                          _hasNotification
                              ? Icons.notifications_active
                              : Icons.notifications,
                          _hasNotification
                              ? 'Alert: Check equipment!'
                              : 'Background alerts enabled',
                          _hasNotification ? Colors.red : Colors.grey,
                          isDarkMode,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Color _getOverallStatusColor(
    bool modelsInit,
    bool arduinoConn,
    bool hasError,
  ) {
    if (!arduinoConn) return Colors.red;
    if (hasError) return Colors.orange;
    if (!modelsInit) return Colors.orange;
    return Colors.green;
  }

  IconData _getOverallStatusIcon(
    bool modelsInit,
    bool arduinoConn,
    bool hasError,
  ) {
    if (!arduinoConn) return Icons.wifi_off;
    if (hasError) return Icons.warning_amber;
    if (!modelsInit) return Icons.hourglass_empty;
    return Icons.check_circle;
  }

  String _getOverallStatusText(
    bool modelsInit,
    bool arduinoConn,
    bool hasError,
  ) {
    if (!arduinoConn) return 'No Arduino connection';
    if (hasError) return 'Some models have errors';
    if (!modelsInit) return 'Initializing models...';
    return 'All systems operational';
  }

  String _getModelStatusText(String status) {
    switch (status) {
      case 'SUCCESS':
        return 'Running - Model active';
      case 'NO_DATA':
        return 'Waiting for sensor data';
      case 'ERROR':
        return 'Error - Check connection';
      case 'NETWORK_ERROR':
        return 'Network error - Retry needed';
      case 'NOT_READY':
        return 'Model not loaded';
      case 'NOT_STARTED':
        return 'Not started yet';
      case 'INITIALIZING':
        return 'Loading model...';
      case 'CONNECTION_ERROR':
        return 'No Arduino data';
      default:
        return status;
    }
  }

  Color _getModelStatusColor(String status) {
    switch (status) {
      case 'SUCCESS':
        return Colors.green;
      case 'NO_DATA':
        return Colors.orange;
      case 'ERROR':
      case 'NETWORK_ERROR':
      case 'CONNECTION_ERROR':
        return Colors.red;
      case 'NOT_READY':
      case 'NOT_STARTED':
        return Colors.grey;
      case 'INITIALIZING':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  Widget _buildDetailRow(
    IconData icon,
    String text,
    Color color,
    bool isDarkMode,
  ) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusItem(
    String title,
    String subtitle,
    Color color,
    bool isActive,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? color : Colors.grey,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Icon(
            isActive ? Icons.check_circle : Icons.error_outline,
            color: isActive ? color : Colors.grey,
            size: 20,
          ),
        ],
      ),
    );
  }
}
