import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:industrial_eye/features/home/detections/data/services/external_firebase_service.dart';
import 'package:industrial_eye/features/home/detections/data/services/learning_service.dart';
import 'package:industrial_eye/core/services/notification_service.dart';
import 'package:industrial_eye/features/home/detections/data/managers/sound_detection_manager.dart';
import 'package:industrial_eye/features/home/detections/data/managers/temperature_detection_manager.dart';
import 'package:industrial_eye/features/home/detections/data/managers/vibration_detection_manager.dart';
import 'package:industrial_eye/core/services/supabase_storage_service.dart';

class LearningDialog extends StatefulWidget {
  const LearningDialog({super.key});

  @override
  State<LearningDialog> createState() => _LearningDialogState();
}

class _LearningDialogState extends State<LearningDialog> {
  bool _soundSelected = false;
  bool _tempSelected = false;
  bool _vibrationSelected = false;

  // Sensor-specific settings
  int _soundTime = 30;
  int _soundThreshold = 95;
  int _soundEpochs = 150;
  int _soundBatchSize = 16;
  bool _soundEarlyStop = false;
  bool _soundDataAugmentation = true;

  int _tempTime = 30;
  int _tempThreshold = 95;
  int _tempEpochs = 150;
  int _tempBatchSize = 32;
  bool _tempEarlyStop = true;
  bool _tempDataAugmentation = true;

  int _vibrationTime = 30;
  int _vibrationThreshold = 95;
  int _vibrationEpochs = 150;
  int _vibrationBatchSize = 32;
  bool _vibrationEarlyStop = false;
  bool _vibrationDataAugmentation = true;

  final TextEditingController _phaseNameController = TextEditingController();
  bool _isLearning = false;
  bool _isUploading = false;
  int _remainingSeconds = 0;
  Timer? _learningTimer;
  Timer? _dataSendTimer;
  Timer? _uploadTimer;
  int _readingIndex = 0;
  int _totalReadingsSent = 0;
  String? _previousPhaseName;
  Map<String, dynamic>? _learningResults;

  // Options
  final List<int> _timeOptions = [5, 15, 30, 60, 120];
  final List<int> _thresholdOptions = [90, 93, 95, 97, 99];
  final List<int> _epochsOptions = [50, 100, 150, 200];
  final List<int> _batchSizeOptions = [4, 8, 16, 32, 64];

  // Upload time based on epochs: 50->60s, 100->90s, 150->120s, 200->180s
  int _getUploadTimeForEpochs(int epochs) {
    switch (epochs) {
      case 50:
        return 60;
      case 100:
        return 90;
      case 150:
        return 120;
      case 200:
        return 180;
      default:
        return 90;
    }
  }

  @override
  void dispose() {
    _phaseNameController.dispose();
    _learningTimer?.cancel();
    _dataSendTimer?.cancel();
    _uploadTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadPreviousPhaseName();
  }

  Future<void> _loadPreviousPhaseName() async {
    try {
      final phaseNames = await ExternalFirebaseService.getPhaseNames();
      setState(() {
        _previousPhaseName = phaseNames['phase_name'];
      });
    } catch (e) {
      debugPrint('Error loading previous phase name: $e');
    }
  }

  int _getMaxLearningTime() {
    int maxTime = 0;
    if (_soundSelected && _soundTime > maxTime) maxTime = _soundTime;
    if (_tempSelected && _tempTime > maxTime) maxTime = _tempTime;
    if (_vibrationSelected && _vibrationTime > maxTime)
      maxTime = _vibrationTime;
    return maxTime;
  }

  int _getMaxUploadTime() {
    int maxUpload = 0;
    if (_soundSelected) {
      final uploadTime = _getUploadTimeForEpochs(_soundEpochs);
      if (uploadTime > maxUpload) maxUpload = uploadTime;
    }
    if (_tempSelected) {
      final uploadTime = _getUploadTimeForEpochs(_tempEpochs);
      if (uploadTime > maxUpload) maxUpload = uploadTime;
    }
    if (_vibrationSelected) {
      final uploadTime = _getUploadTimeForEpochs(_vibrationEpochs);
      if (uploadTime > maxUpload) maxUpload = uploadTime;
    }
    return maxUpload;
  }

  Future<void> _updateSensorConfig(
    String collection,
    int epochs,
    int threshold,
    int batchSize,
    bool useEarlyStop,
    bool useDataAugmentation,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection(collection)
          .doc('config')
          .set({
            'epochs': epochs,
            'threshold_percentile': threshold,
            'batch_size': batchSize,
            'use_early_stopping': useEarlyStop,
            'use_data_augmentation': useDataAugmentation,
          }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error updating $collection config: $e');
    }
  }

  void _startLearning() async {
    if (!_soundSelected && !_tempSelected && !_vibrationSelected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one sensor')),
      );
      return;
    }

    // Check if phase name is provided
    if (_phaseNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a phase name')),
      );
      return;
    }

    // Check if using previous phase name
    if (_phaseNameController.text == _previousPhaseName) {
      final shouldContinue = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Continue Previous Phase?'),
          content: Text(
            'You are using the same phase name "$_previousPhaseName". '
            'This will continue collecting data in the same folder in Firebase Realtime Database. '
            'Do you want to continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      );

      if (shouldContinue != true) return;
    }

    try {
      // Update config for each selected sensor
      if (_soundSelected) {
        await _updateSensorConfig(
          'sound',
          _soundEpochs,
          _soundThreshold,
          _soundBatchSize,
          _soundEarlyStop,
          _soundDataAugmentation,
        );
        await LearningService.updateSoundLearning(
          learn: true,
          time: _soundTime,
        );
      }
      if (_tempSelected) {
        await _updateSensorConfig(
          'temp',
          _tempEpochs,
          _tempThreshold,
          _tempBatchSize,
          _tempEarlyStop,
          _tempDataAugmentation,
        );
        await LearningService.updateTempLearning(learn: true, time: _tempTime);
      }
      if (_vibrationSelected) {
        await _updateSensorConfig(
          'vibration',
          _vibrationEpochs,
          _vibrationThreshold,
          _vibrationBatchSize,
          _vibrationEarlyStop,
          _vibrationDataAugmentation,
        );
        await LearningService.updateVibrationLearning(
          learn: true,
          time: _vibrationTime,
        );
      }

      // Update phase name
      if (_phaseNameController.text.isNotEmpty) {
        await LearningService.updatePhaseName(_phaseNameController.text);
      }

      // Pause notifications during learning
      NotificationService.pauseNotifications();

      // Get existing reading count if continuing with same phase
      int startIndex = 0;
      if (_phaseNameController.text == _previousPhaseName) {
        startIndex = await ExternalFirebaseService.getMaxExistingReadingCount(
          soundSelected: _soundSelected,
          tempSelected: _tempSelected,
          vibrationSelected: _vibrationSelected,
        );
        debugPrint('📊 Continuing from reading index: $startIndex');
      }

      final maxTime = _getMaxLearningTime();
      setState(() {
        _isLearning = true;
        _remainingSeconds = maxTime * 60;
        _readingIndex = startIndex;
        _totalReadingsSent = 0;
      });

      // Send first reading immediately
      _sendSensorData();

      // Start timer to send data every 1 second
      _dataSendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_isLearning) {
          _sendSensorData();
        }
      });

      _learningTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_remainingSeconds > 0) {
          setState(() {
            _remainingSeconds--;
          });
        } else {
          _stopLearning();
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error starting learning: $e')));
      }
    }
  }

  Future<void> _sendSensorData() async {
    _readingIndex++;
    try {
      await ExternalFirebaseService.sendSensorReading(
        soundSelected: _soundSelected,
        tempSelected: _tempSelected,
        vibrationSelected: _vibrationSelected,
        readingIndex: _readingIndex,
      );
      setState(() {
        _totalReadingsSent++;
      });
      debugPrint('📤 Sent reading #$_readingIndex to external Firebase');
    } catch (e) {
      debugPrint('❌ Error sending sensor data: $e');
    }
  }

  void _stopLearning({bool cancelled = false}) async {
    _learningTimer?.cancel();
    _dataSendTimer?.cancel();

    try {
      await LearningService.resetLearning(
        soundSelected: _soundSelected,
        tempSelected: _tempSelected,
        vibrationSelected: _vibrationSelected,
      );

      if (cancelled) {
        // User cancelled - resume notifications and close the dialog
        NotificationService.resumeNotifications();
        if (mounted) {
          setState(() {
            _isLearning = false;
          });
          Navigator.of(context).pop();
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Learning cancelled')));
        }
      } else {
        // Learning completed - start upload phase
        if (mounted) {
          _startUploadPhase();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error resetting learning: $e')));
      }
    }
  }

  void _startUploadPhase() {
    final uploadTime = _getMaxUploadTime();
    setState(() {
      _isLearning = false;
      _isUploading = true;
      _remainingSeconds = uploadTime;
    });

    _uploadTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--;
        });
      } else {
        _completeUploadAndRefreshModels();
      }
    });
  }

  Future<void> _completeUploadAndRefreshModels() async {
    _uploadTimer?.cancel();

    setState(() {
      _remainingSeconds = 0;
    });

    // Show updating models message
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              SizedBox(width: 12),
              Text('Updating models from Supabase...'),
            ],
          ),
          duration: Duration(seconds: 3),
        ),
      );
    }

    try {
      // Clear cached models first to ensure fresh download
      final storage = SupabaseStorageService();
      if (_soundSelected) {
        await storage.clearCachedFiles('sound');
      }
      if (_tempSelected) {
        await storage.clearCachedFiles('temp');
      }
      if (_vibrationSelected) {
        await storage.clearCachedFiles('vibration');
      }
      debugPrint('🗑️ Cleared cached models, downloading fresh ones...');

      // Reinitialize all selected sensor services to force refresh models
      final futures = <Future>[];

      if (_soundSelected) {
        final soundService = SoundDetectionService();
        futures.add(soundService.initialize());
      }
      if (_tempSelected) {
        final tempService = TemperatureDetectionService();
        futures.add(tempService.initialize());
      }
      if (_vibrationSelected) {
        final vibrationService = VibrationDetectionService();
        futures.add(vibrationService.initialize());
      }

      await Future.wait(futures);

      // Fetch learning results from Supabase
      await _fetchLearningResults();

      // Resume notifications after learning and upload complete
      NotificationService.resumeNotifications();

      if (mounted) {
        setState(() {
          _isUploading = false;
        });

        // Show results dialog
        if (_learningResults != null) {
          _showLearningResultsDialog();
        } else {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '✅ Learning completed! Models updated successfully.',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      // Resume notifications even on error
      NotificationService.resumeNotifications();

      if (mounted) {
        setState(() {
          _isUploading = false;
        });
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Learning completed. Model refresh error: $e'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  Future<void> _fetchLearningResults() async {
    try {
      final storage = SupabaseStorageService();
      final results = <String, dynamic>{};

      if (_soundSelected) {
        try {
          final params = await storage.downloadJsonParams(
            bucketName: 'sound',
            fileName: 'params.json',
            forceRefresh: true,
          );
          results['sound'] = params;
        } catch (e) {
          debugPrint('Error fetching sound results: $e');
        }
      }

      if (_tempSelected) {
        try {
          final params = await storage.downloadJsonParams(
            bucketName: 'temp',
            fileName: 'params.json',
            forceRefresh: true,
          );
          results['temp'] = params;
        } catch (e) {
          debugPrint('Error fetching temp results: $e');
        }
      }

      if (_vibrationSelected) {
        try {
          final params = await storage.downloadJsonParams(
            bucketName: 'vibration',
            fileName: 'params.json',
            forceRefresh: true,
          );
          results['vibration'] = params;
        } catch (e) {
          debugPrint('Error fetching vibration results: $e');
        }
      }

      if (results.isNotEmpty) {
        setState(() {
          _learningResults = results;
        });
      }
    } catch (e) {
      debugPrint('Error fetching learning results: $e');
    }
  }

  void _showLearningResultsDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            const SizedBox(width: 12),
            const Text('Learning Complete!'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Training Results:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (_learningResults!.containsKey('sound'))
                _buildSensorResult('Sound', _learningResults!['sound']),
              if (_learningResults!.containsKey('temp'))
                _buildSensorResult('Temperature', _learningResults!['temp']),
              if (_learningResults!.containsKey('vibration'))
                _buildSensorResult('Vibration', _learningResults!['vibration']),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close results dialog
              Navigator.of(context).pop(); // Close learning dialog
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Widget _buildSensorResult(String sensorName, Map<String, dynamic> params) {
    final metrics = params['metrics'] as Map<String, dynamic>?;

    if (metrics == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Text('$sensorName: No metrics available'),
      );
    }

    final accuracy = metrics['reconstruction_accuracy'] ?? 0.0;
    final totalSamples = metrics['total_samples'] ?? 0;
    final epochsTrained = metrics['epochs_trained'] ?? 0;

    // Calculate approximate training time based on epochs
    // This is an estimate - you can adjust the formula based on your actual training times
    final estimatedTrainingMinutes = (epochsTrained * 0.8)
        .round(); // Rough estimate

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            sensorName,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
          const SizedBox(height: 8),
          _buildMetricRow('Accuracy', '${accuracy.toStringAsFixed(1)}%'),
          _buildMetricRow('Training Time', '~$estimatedTrainingMinutes min'),
          _buildMetricRow('Total Samples', '$totalSamples'),
        ],
      ),
    );
  }

  Widget _buildMetricRow(String label, String value, {bool small = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: small ? 11 : 13,
              color: Colors.grey[700],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: small ? 11 : 13,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with close button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.model_training,
                        color: Colors.blueAccent,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Learning Mode',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isDarkMode ? Colors.white : Colors.grey[900],
                        ),
                      ),
                    ],
                  ),
                  if (!_isLearning && !_isUploading)
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? const Color(0xFF334155)
                              : Colors.grey[200],
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close,
                          size: 20,
                          color: isDarkMode
                              ? Colors.grey[400]
                              : Colors.grey[600],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),

              if (_isUploading) ...[
                _buildUploadProgress(isDarkMode),
              ] else if (_isLearning) ...[
                _buildLearningProgress(isDarkMode),
              ] else ...[
                // Sensor Selection with expandable options
                Text(
                  'Select Sensors & Configure',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 12),

                // Sound Sensor Card
                _buildSensorConfigCard(
                  'Sound',
                  Icons.volume_up,
                  const Color(0xFF4F46E5),
                  _soundSelected,
                  () => setState(() => _soundSelected = !_soundSelected),
                  _soundTime,
                  (v) => setState(() => _soundTime = v),
                  _soundThreshold,
                  (v) => setState(() => _soundThreshold = v),
                  _soundEpochs,
                  (v) => setState(() => _soundEpochs = v),
                  _soundBatchSize,
                  (v) => setState(() => _soundBatchSize = v),
                  _soundEarlyStop,
                  (v) => setState(() => _soundEarlyStop = v),
                  _soundDataAugmentation,
                  (v) => setState(() => _soundDataAugmentation = v),
                  isDarkMode,
                ),
                const SizedBox(height: 12),

                // Temperature Sensor Card
                _buildSensorConfigCard(
                  'Temperature',
                  Icons.thermostat,
                  Colors.orange,
                  _tempSelected,
                  () => setState(() => _tempSelected = !_tempSelected),
                  _tempTime,
                  (v) => setState(() => _tempTime = v),
                  _tempThreshold,
                  (v) => setState(() => _tempThreshold = v),
                  _tempEpochs,
                  (v) => setState(() => _tempEpochs = v),
                  _tempBatchSize,
                  (v) => setState(() => _tempBatchSize = v),
                  _tempEarlyStop,
                  (v) => setState(() => _tempEarlyStop = v),
                  _tempDataAugmentation,
                  (v) => setState(() => _tempDataAugmentation = v),
                  isDarkMode,
                ),
                const SizedBox(height: 12),

                // Vibration Sensor Card
                _buildSensorConfigCard(
                  'Vibration',
                  Icons.vibration,
                  Colors.purple,
                  _vibrationSelected,
                  () =>
                      setState(() => _vibrationSelected = !_vibrationSelected),
                  _vibrationTime,
                  (v) => setState(() => _vibrationTime = v),
                  _vibrationThreshold,
                  (v) => setState(() => _vibrationThreshold = v),
                  _vibrationEpochs,
                  (v) => setState(() => _vibrationEpochs = v),
                  _vibrationBatchSize,
                  (v) => setState(() => _vibrationBatchSize = v),
                  _vibrationEarlyStop,
                  (v) => setState(() => _vibrationEarlyStop = v),
                  _vibrationDataAugmentation,
                  (v) => setState(() => _vibrationDataAugmentation = v),
                  isDarkMode,
                ),
                const SizedBox(height: 24),

                // Phase Name
                Text(
                  'Phase Name',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _phaseNameController,
                        decoration: InputDecoration(
                          hintText: 'Enter phase name...',
                          filled: true,
                          fillColor: isDarkMode
                              ? const Color(0xFF334155)
                              : Colors.grey[100],
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                        style: TextStyle(
                          color: isDarkMode ? Colors.white : Colors.grey[900],
                        ),
                      ),
                    ),
                    if (_previousPhaseName != null) ...[
                      const SizedBox(width: 8),
                      Tooltip(
                        message: 'Use previous phase: $_previousPhaseName',
                        child: IconButton(
                          onPressed: () {
                            setState(() {
                              _phaseNameController.text = _previousPhaseName!;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Using previous phase "$_previousPhaseName". '
                                  'Data will be added to the existing folder.',
                                ),
                                duration: const Duration(seconds: 3),
                              ),
                            );
                          },
                          icon: Icon(Icons.history, color: Colors.blueAccent),
                          style: IconButton.styleFrom(
                            backgroundColor: isDarkMode
                                ? const Color(0xFF334155)
                                : Colors.grey[100],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (_previousPhaseName != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Previous phase: $_previousPhaseName',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                const SizedBox(height: 24),

                // Start Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _startLearning,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Start Learning',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSensorConfigCard(
    String label,
    IconData icon,
    Color color,
    bool isSelected,
    VoidCallback onToggle,
    int selectedTime,
    Function(int) onTimeChanged,
    int selectedThreshold,
    Function(int) onThresholdChanged,
    int selectedEpochs,
    Function(int) onEpochsChanged,
    int selectedBatchSize,
    Function(int) onBatchSizeChanged,
    bool earlyStop,
    Function(bool) onEarlyStopChanged,
    bool dataAugmentation,
    Function(bool) onDataAugmentationChanged,
    bool isDarkMode,
  ) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF334155) : Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? color : Colors.transparent,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          // Header - clickable to toggle
          GestureDetector(
            onTap: onToggle,
            child: Container(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSelected ? color : Colors.grey[400],
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDarkMode ? Colors.white : Colors.grey[900],
                      ),
                    ),
                  ),
                  Icon(
                    isSelected ? Icons.check_circle : Icons.circle_outlined,
                    color: isSelected ? color : Colors.grey[400],
                    size: 24,
                  ),
                ],
              ),
            ),
          ),

          // Expandable options
          if (isSelected) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Training Time
                  _buildOptionRow(
                    'Training Time',
                    'Duration for data collection',
                    _timeOptions,
                    selectedTime,
                    onTimeChanged,
                    color,
                    isDarkMode,
                    suffix: 'min',
                  ),
                  const SizedBox(height: 12),

                  // Threshold
                  _buildOptionRow(
                    'Threshold',
                    'Higher = fewer false alarms, may miss anomalies',
                    _thresholdOptions,
                    selectedThreshold,
                    onThresholdChanged,
                    color,
                    isDarkMode,
                    suffix: '%',
                  ),
                  const SizedBox(height: 12),

                  // Epochs
                  _buildOptionRow(
                    'Epochs',
                    'More epochs = better accuracy, longer training',
                    _epochsOptions,
                    selectedEpochs,
                    onEpochsChanged,
                    color,
                    isDarkMode,
                  ),
                  const SizedBox(height: 12),

                  // Batch Size
                  _buildOptionRow(
                    'Batch Size',
                    'Smaller = more precise updates, larger = faster training',
                    _batchSizeOptions,
                    selectedBatchSize,
                    onBatchSizeChanged,
                    color,
                    isDarkMode,
                  ),
                  const SizedBox(height: 12),

                  // Early Stopping Checkbox
                  _buildCheckboxOption(
                    'Use Early Stopping',
                    'Stop training when validation loss stops improving',
                    earlyStop,
                    onEarlyStopChanged,
                    color,
                    isDarkMode,
                  ),
                  const SizedBox(height: 8),

                  // Data Augmentation Checkbox
                  _buildCheckboxOption(
                    'Use Data Augmentation',
                    'Add noise to training data for better generalization',
                    dataAugmentation,
                    onDataAugmentationChanged,
                    color,
                    isDarkMode,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCheckboxOption(
    String title,
    String description,
    bool value,
    Function(bool) onChanged,
    Color color,
    bool isDarkMode,
  ) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: value ? color : Colors.grey[400]!,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Checkbox(
              value: value,
              onChanged: (v) => onChanged(v ?? false),
              activeColor: color,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDarkMode ? Colors.grey[500] : Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionRow(
    String title,
    String description,
    List<int> options,
    int selectedValue,
    Function(int) onChanged,
    Color color,
    bool isDarkMode, {
    String suffix = '',
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          description,
          style: TextStyle(
            fontSize: 11,
            color: isDarkMode ? Colors.grey[500] : Colors.grey[500],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: options.map((value) {
            final isSelected = selectedValue == value;
            return GestureDetector(
              onTap: () => onChanged(value),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color
                      : (isDarkMode ? const Color(0xFF1E293B) : Colors.white),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? color : Colors.grey[400]!,
                    width: 1,
                  ),
                ),
                child: Text(
                  '$value$suffix',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? Colors.white
                        : (isDarkMode ? Colors.grey[300] : Colors.grey[700]),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildLearningProgress(bool isDarkMode) {
    // Calculate progress for the learning phase
    final totalSeconds = _getMaxLearningTime() * 60;
    final progress = totalSeconds > 0
        ? 1 - (_remainingSeconds / totalSeconds)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Timer Display with learning icon
        Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF334155) : Colors.grey[100],
            shape: BoxShape.circle,
          ),
          child: Column(
            children: [
              Icon(Icons.model_training, size: 40, color: Colors.blueAccent),
              const SizedBox(height: 8),
              Text(
                _formatTime(_remainingSeconds),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueAccent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Learning status text
        Text(
          'Learning in progress...',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.blueAccent,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Collecting sensor data for model training',
          style: TextStyle(
            fontSize: 14,
            color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),

        // Progress indicator
        LinearProgressIndicator(
          value: progress,
          backgroundColor: isDarkMode ? Colors.grey[700] : Colors.grey[300],
          valueColor: AlwaysStoppedAnimation<Color>(Colors.blueAccent),
        ),
        const SizedBox(height: 12),

        // Readings sent counter
        Text(
          'Readings sent: $_totalReadingsSent',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 12),

        // Active sensors chips
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            if (_soundSelected)
              Chip(
                label: const Text('Sound'),
                backgroundColor: const Color(0xFF4F46E5),
                labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            if (_tempSelected)
              Chip(
                label: const Text('Temp'),
                backgroundColor: Colors.orange,
                labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            if (_vibrationSelected)
              Chip(
                label: const Text('Vibration'),
                backgroundColor: Colors.purple,
                labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
              ),
          ],
        ),
        const SizedBox(height: 16),

        Text(
          'Do not close the app during learning',
          style: TextStyle(
            fontSize: 12,
            color: isDarkMode ? Colors.grey[500] : Colors.grey[500],
            fontStyle: FontStyle.italic,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),

        // Cancel Button
        TextButton(
          onPressed: () => _stopLearning(cancelled: true),
          child: const Text(
            'Cancel Learning',
            style: TextStyle(color: Colors.red),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadProgress(bool isDarkMode) {
    final totalUploadTime = _getMaxUploadTime();
    final progress = totalUploadTime > 0
        ? 1 - (_remainingSeconds / totalUploadTime)
        : 0.0;

    return Column(
      children: [
        // Timer Display with upload icon
        Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF334155) : Colors.grey[100],
            shape: BoxShape.circle,
          ),
          child: Column(
            children: [
              Icon(Icons.cloud_upload, size: 40, color: Colors.orange),
              const SizedBox(height: 8),
              Text(
                _formatTime(_remainingSeconds),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Upload status text
        Text(
          'Uploading the model...',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.orange,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Please wait while the model is being processed',
          style: TextStyle(
            fontSize: 14,
            color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),

        // Progress indicator
        LinearProgressIndicator(
          value: progress,
          backgroundColor: isDarkMode ? Colors.grey[700] : Colors.grey[300],
          valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
        ),
        const SizedBox(height: 12),

        // Status chips with epochs info
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (_soundSelected)
              Chip(
                label: Text('Sound (${_soundEpochs} epochs)'),
                backgroundColor: const Color(0xFF4F46E5),
                labelStyle: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            if (_tempSelected)
              Chip(
                label: Text('Temp (${_tempEpochs} epochs)'),
                backgroundColor: Colors.orange,
                labelStyle: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            if (_vibrationSelected)
              Chip(
                label: Text('Vibration (${_vibrationEpochs} epochs)'),
                backgroundColor: Colors.purple,
                labelStyle: const TextStyle(color: Colors.white, fontSize: 11),
              ),
          ],
        ),
        const SizedBox(height: 16),

        Text(
          'Models will be updated automatically after upload',
          style: TextStyle(
            fontSize: 12,
            color: isDarkMode ? Colors.grey[500] : Colors.grey[500],
            fontStyle: FontStyle.italic,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
