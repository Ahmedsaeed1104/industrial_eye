import 'dart:async';

import 'package:flutter/material.dart';
import 'package:industrial_eye/features/home/detections/data/services/external_firebase_service.dart';
import 'package:industrial_eye/features/home/detections/data/services/learning_service.dart';

class LoggingDialog extends StatefulWidget {
  const LoggingDialog({super.key});

  @override
  State<LoggingDialog> createState() => _LoggingDialogState();
}

class _LoggingDialogState extends State<LoggingDialog> {
  bool _soundSelected = false;
  bool _tempSelected = false;
  bool _vibrationSelected = false;

  int _soundTime = 30;
  int _tempTime = 30;
  int _vibrationTime = 30;

  final TextEditingController _phaseNameController = TextEditingController();
  bool _isLogging = false;
  int _remainingSeconds = 0;
  Timer? _loggingTimer;
  Timer? _dataSendTimer;
  int _readingIndex = 0;
  int _totalReadingsSent = 0;
  String? _previousLogPhaseName;

  final List<int> _timeOptions = [5, 15, 30, 60, 120];

  @override
  void initState() {
    super.initState();
    _loadPreviousLogPhaseName();
  }

  @override
  void dispose() {
    _phaseNameController.dispose();
    _loggingTimer?.cancel();
    _dataSendTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadPreviousLogPhaseName() async {
    try {
      final phaseNames = await ExternalFirebaseService.getPhaseNames();
      setState(() {
        _previousLogPhaseName = phaseNames['logphase_name'];
      });
    } catch (e) {
      debugPrint('Error loading previous log phase name: $e');
    }
  }

  int _getMaxLoggingTime() {
    int maxTime = 0;
    if (_soundSelected && _soundTime > maxTime) maxTime = _soundTime;
    if (_tempSelected && _tempTime > maxTime) maxTime = _tempTime;
    if (_vibrationSelected && _vibrationTime > maxTime)
      maxTime = _vibrationTime;
    return maxTime;
  }

  void _startLogging() async {
    if (!_soundSelected && !_tempSelected && !_vibrationSelected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one sensor')),
      );
      return;
    }

    if (_phaseNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a phase name')),
      );
      return;
    }

    try {
      // Update log phase name
      await LearningService.updateLogPhaseName(_phaseNameController.text);

      // Update time for each selected sensor
      if (_soundSelected) {
        await LearningService.updateSoundTime(_soundTime);
      }
      if (_tempSelected) {
        await LearningService.updateTempTime(_tempTime);
      }
      if (_vibrationSelected) {
        await LearningService.updateVibrationTime(_vibrationTime);
      }

      // Get existing reading count if continuing with same phase
      int startIndex = 0;
      if (_phaseNameController.text == _previousLogPhaseName) {
        startIndex =
            await ExternalFirebaseService.getMaxExistingLogReadingCount(
              soundSelected: _soundSelected,
              tempSelected: _tempSelected,
              vibrationSelected: _vibrationSelected,
            );
        debugPrint('📊 Continuing logging from reading index: $startIndex');
      }

      final maxTime = _getMaxLoggingTime();
      setState(() {
        _isLogging = true;
        _remainingSeconds = maxTime * 60;
        _readingIndex = startIndex;
        _totalReadingsSent = 0;
      });

      // Send first reading immediately
      _sendSensorData();

      // Start timer to send data every 1 second
      _dataSendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_isLogging) {
          _sendSensorData();
        }
      });

      _loggingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_remainingSeconds > 0) {
          setState(() {
            _remainingSeconds--;
          });
        } else {
          _stopLogging();
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error starting logging: $e')));
      }
    }
  }

  Future<void> _sendSensorData() async {
    _readingIndex++;
    try {
      await ExternalFirebaseService.sendLogSensorReading(
        soundSelected: _soundSelected,
        tempSelected: _tempSelected,
        vibrationSelected: _vibrationSelected,
        readingIndex: _readingIndex,
      );
      setState(() {
        _totalReadingsSent++;
      });
      debugPrint('📤 Sent log reading #$_readingIndex to external Firebase');
    } catch (e) {
      debugPrint('❌ Error sending sensor data: $e');
    }
  }

  void _stopLogging({bool cancelled = false}) {
    _loggingTimer?.cancel();
    _dataSendTimer?.cancel();

    if (mounted) {
      setState(() {
        _isLogging = false;
      });

      Navigator.of(context).pop();

      if (cancelled) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Logging cancelled')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Text('Logging completed! $_totalReadingsSent readings saved.'),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  String _formatTimeOption(int minutes) {
    if (minutes < 60) {
      return '$minutes min';
    } else {
      return '${minutes ~/ 60} hr';
    }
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
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.save_alt, color: Colors.teal, size: 28),
                      const SizedBox(width: 12),
                      Text(
                        'Logging Mode',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isDarkMode ? Colors.white : Colors.grey[900],
                        ),
                      ),
                    ],
                  ),
                  if (!_isLogging)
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

              if (_isLogging) ...[
                _buildLoggingProgress(isDarkMode),
              ] else ...[
                // Phase Name
                Text(
                  'Log Phase Name',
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
                          hintText: 'Enter log phase name...',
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
                    if (_previousLogPhaseName != null) ...[
                      const SizedBox(width: 8),
                      Tooltip(
                        message: 'Use previous: $_previousLogPhaseName',
                        child: IconButton(
                          onPressed: () {
                            setState(() {
                              _phaseNameController.text =
                                  _previousLogPhaseName!;
                            });
                          },
                          icon: Icon(Icons.history, color: Colors.teal),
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
                if (_previousLogPhaseName != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Previous log phase: $_previousLogPhaseName',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                const SizedBox(height: 24),

                // Sensor Selection
                Text(
                  'Select Sensors',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 12),

                // Sound Sensor
                _buildSensorCard(
                  'Sound',
                  Icons.volume_up,
                  const Color(0xFF4F46E5),
                  _soundSelected,
                  () => setState(() => _soundSelected = !_soundSelected),
                  _soundTime,
                  (v) => setState(() => _soundTime = v),
                  isDarkMode,
                ),
                const SizedBox(height: 12),

                // Temperature Sensor
                _buildSensorCard(
                  'Temperature',
                  Icons.thermostat,
                  Colors.orange,
                  _tempSelected,
                  () => setState(() => _tempSelected = !_tempSelected),
                  _tempTime,
                  (v) => setState(() => _tempTime = v),
                  isDarkMode,
                ),
                const SizedBox(height: 12),

                // Vibration Sensor
                _buildSensorCard(
                  'Vibration',
                  Icons.vibration,
                  Colors.purple,
                  _vibrationSelected,
                  () =>
                      setState(() => _vibrationSelected = !_vibrationSelected),
                  _vibrationTime,
                  (v) => setState(() => _vibrationTime = v),
                  isDarkMode,
                ),
                const SizedBox(height: 24),

                // Start Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _startLogging,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Start Log',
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

  Widget _buildSensorCard(
    String label,
    IconData icon,
    Color color,
    bool isSelected,
    VoidCallback onToggle,
    int selectedTime,
    Function(int) onTimeChanged,
    bool isDarkMode,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF334155) : Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? color : Colors.transparent,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          ListTile(
            onTap: onToggle,
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            title: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isDarkMode ? Colors.white : Colors.grey[900],
              ),
            ),
            trailing: Checkbox(
              value: isSelected,
              onChanged: (_) => onToggle(),
              activeColor: color,
            ),
          ),
          if (isSelected)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    'Logging Time',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _timeOptions.map((time) {
                      final isTimeSelected = selectedTime == time;
                      return GestureDetector(
                        onTap: () => onTimeChanged(time),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isTimeSelected
                                ? color
                                : isDarkMode
                                ? const Color(0xFF1E293B)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isTimeSelected ? color : Colors.grey[400]!,
                            ),
                          ),
                          child: Text(
                            _formatTimeOption(time),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: isTimeSelected
                                  ? Colors.white
                                  : isDarkMode
                                  ? Colors.grey[300]
                                  : Colors.grey[700],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLoggingProgress(bool isDarkMode) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF334155) : Colors.grey[50],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: CircularProgressIndicator(
                      value: _remainingSeconds / (_getMaxLoggingTime() * 60),
                      strokeWidth: 8,
                      backgroundColor: Colors.grey[300],
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.teal,
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        _formatTime(_remainingSeconds),
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: isDarkMode ? Colors.white : Colors.grey[900],
                        ),
                      ),
                      Text(
                        'remaining',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDarkMode
                              ? Colors.grey[400]
                              : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Logging sensor data...',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDarkMode ? Colors.white : Colors.grey[900],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$_totalReadingsSent readings sent',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.teal,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_soundSelected)
                    _buildActiveSensorChip('Sound', const Color(0xFF4F46E5)),
                  if (_tempSelected)
                    _buildActiveSensorChip('Temp', Colors.orange),
                  if (_vibrationSelected)
                    _buildActiveSensorChip('Vibration', Colors.purple),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => _stopLogging(cancelled: true),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Cancel Logging',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveSensorChip(String label, Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
