import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class HistoryWidget extends StatelessWidget {
  final double temperature;
  final double sound;
  final double vibration;
  final DateTime? timestamp;
  final Map<String, dynamic>? detectionResults;

  const HistoryWidget({
    super.key,
    required this.temperature,
    required this.sound,
    required this.vibration,
    this.timestamp,
    this.detectionResults,
  });

  String getLeveltemp(double v) {
    if (v < 45) return "LOW";
    if (v < 70) return "MID";
    if (v < 85) return "HIGH";
    return "CRITICAL";
  }

  String getLevelsound(double v) {
    if (detectionResults != null && detectionResults!.containsKey('SOUND')) {
      final soundResult = detectionResults!['SOUND'];
      if (soundResult['isAnomaly'] == true) {
        return "CRITICAL (ML)";
      }
    }

    if (v < 90) return "LOW";
    if (v < 350) return "MID";
    if (v < 900) return "HIGH";
    return "CRITICAL";
  }

  String getLevelvibration(double v) {
    if (detectionResults != null &&
        detectionResults!.containsKey('VIBRATION')) {
      final vibrationResult = detectionResults!['VIBRATION'];
      if (vibrationResult['isAnomaly'] == true) {
        return "CRITICAL (ML)";
      }
    }

    if (v < 1.020) return "LOW";
    if (v < 1.060) return "MID";
    if (v < 1.150) return "HIGH";
    return "CRITICAL";
  }

  Color getLevelColor(String level, BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    switch (level) {
      case "LOW":
        return isDark ? Colors.green.shade400 : Colors.green.shade600;
      case "MID":
        return isDark ? Colors.blue.shade400 : Colors.blue.shade600;
      case "HIGH":
        return isDark ? Colors.orange.shade400 : Colors.orange.shade600;
      case "CRITICAL":
      case "CRITICAL (ML)":
        return isDark ? Colors.red.shade400 : Colors.red.shade600;
      default:
        return Theme.of(context).colorScheme.onSurface;
    }
  }

  String getSoundLevelText(double v) {
    final level = getLevelsound(v);
    if (detectionResults != null && detectionResults!.containsKey('SOUND')) {
      final soundResult = detectionResults!['SOUND'];
      if (soundResult['isAnomaly'] == true) {
        return "CRITICAL (ML)";
      } else {
        return "$level (ML)";
      }
    }
    return level;
  }

  String getVibrationLevelText(double v) {
    final level = getLevelvibration(v);
    if (detectionResults != null &&
        detectionResults!.containsKey('VIBRATION')) {
      final vibrationResult = detectionResults!['VIBRATION'];
      if (vibrationResult['isAnomaly'] == true) {
        return "CRITICAL (ML)";
      } else {
        return "$level (ML)";
      }
    }
    return level;
  }

  String getFinalStatus() {
    final tempLevel = getLeveltemp(temperature);
    final soundLevel = getLevelsound(sound);
    final vibrationLevel = getLevelvibration(vibration);

    bool mlAnomaly = false;
    if (detectionResults != null) {
      detectionResults!.forEach((sensor, result) {
        if (result['isAnomaly'] == true) {
          mlAnomaly = true;
        }
      });
    }

    if (mlAnomaly) {
      return "ABNORMAL (ML)";
    }

    if (tempLevel == "CRITICAL" ||
        soundLevel == "CRITICAL" ||
        vibrationLevel == "CRITICAL") {
      return "ABNORMAL";
    } else if (tempLevel == "HIGH" ||
        soundLevel == "HIGH" ||
        vibrationLevel == "HIGH") {
      return "ABNORMAL";
    }
    return "NORMAL";
  }

  Color getStatusColor(String status, BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    if (status.contains("ABNORMAL")) {
      return isDark ? Colors.red.shade400 : Colors.red.shade600;
    } else if (status.contains("NORMAL")) {
      return isDark ? Colors.green.shade400 : Colors.green.shade600;
    }
    return Theme.of(context).colorScheme.onSurface;
  }

  int getMLDetectionCount() {
    if (detectionResults == null) return 0;

    int count = 0;
    if (detectionResults!.containsKey('SOUND')) count++;
    if (detectionResults!.containsKey('TEMPERATURE')) count++;
    if (detectionResults!.containsKey('VIBRATION')) count++;

    return count;
  }

  @override
  Widget build(BuildContext context) {
    final tempLevel = getLeveltemp(temperature);
    final soundLevelText = getSoundLevelText(sound);
    final vibrationLevelText = getVibrationLevelText(vibration);
    final finalStatus = getFinalStatus();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final mlDetectionCount = getMLDetectionCount();

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: 140.h),
      margin: EdgeInsets.symmetric(vertical: 8.h, horizontal: 4.w),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black54 : Colors.grey.shade300,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(16.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (timestamp != null) ...[
                  Expanded(
                    child: Text(
                      _formatTimestamp(timestamp!),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.6),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],

                if (mlDetectionCount > 0)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(
                        color: Colors.blue.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          size: 12.r,
                          color: Colors.blue,
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          'ML x$mlDetectionCount',
                          style: TextStyle(
                            fontSize: 10.sp,
                            color: Colors.blue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),

            if (timestamp != null) SizedBox(height: 8.h),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildSensorColumn(
                  context,
                  "Temperature",
                  "${temperature.toStringAsFixed(1)}°C",
                  tempLevel,
                  detectionResults?.containsKey('TEMPERATURE') ?? false,
                  detectionResults?['TEMPERATURE']?['isAnomaly'] == true,
                ),
                _buildVerticalDivider(context),
                _buildSensorColumn(
                  context,
                  "Sound",
                  "${sound.toStringAsFixed(1)} dB",
                  soundLevelText,
                  detectionResults?.containsKey('SOUND') ?? false,
                  detectionResults?['SOUND']?['isAnomaly'] == true,
                ),
                _buildVerticalDivider(context),
                _buildSensorColumn(
                  context,
                  "Vibration",
                  "${vibration.toStringAsFixed(3)} g",
                  vibrationLevelText,
                  detectionResults?.containsKey('VIBRATION') ?? false,
                  detectionResults?['VIBRATION']?['isAnomaly'] == true,
                ),
              ],
            ),

            SizedBox(height: 16.h),

            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: getStatusColor(
                        finalStatus,
                        context,
                      ).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: getStatusColor(
                          finalStatus,
                          context,
                        ).withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          finalStatus.contains("NORMAL")
                              ? Icons.check_circle
                              : Icons.warning,
                          color: getStatusColor(finalStatus, context),
                          size: 18.r,
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          "Status: $finalStatus",
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: getStatusColor(finalStatus, context),
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerticalDivider(BuildContext context) {
    return Container(
      width: 1,
      height: 40.h,
      color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
    );
  }

  Widget _buildSensorColumn(
    BuildContext context,
    String title,
    String value,
    String level,
    bool hasMLDetection,
    bool isMLAnomaly,
  ) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.7),
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              if (hasMLDetection) SizedBox(width: 4.w),
              if (hasMLDetection)
                Icon(
                  Icons.auto_awesome,
                  size: 10.r,
                  color: isMLAnomaly ? Colors.red : Colors.green,
                ),
            ],
          ),
          SizedBox(height: 4.h),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 6.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: getLevelColor(
                level.replaceAll(" (ML)", ""),
                context,
              ).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Text(
              level,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: getLevelColor(level.replaceAll(" (ML)", ""), context),
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final timestampDate = DateTime(
      timestamp.year,
      timestamp.month,
      timestamp.day,
    );

    String datePart;
    if (timestampDate == today) {
      datePart = 'Today';
    } else {
      datePart = '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }

    final timePart =
        '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';

    return '$datePart $timePart';
  }
}
