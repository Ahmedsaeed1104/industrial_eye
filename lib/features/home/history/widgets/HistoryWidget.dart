import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class HistoryWidget extends StatelessWidget {
  final double temperature;
  final double sound;
  final double vibration;
  final DateTime? timestamp;

  HistoryWidget({
    super.key,
    required this.temperature,
    required this.sound,
    required this.vibration,
    this.timestamp, // Add this parameter
  });

  // Level detection methods
  String getLeveltemp(double v) {
    if (v < 45) return "LOW";
    if (v < 70) return "MID";
    if (v < 85) return "HIGH";
    return "CRITICAL";
  }

  String getLevelsound(double v) {
    if (v < 90) return "LOW";
    if (v < 350) return "MID";
    if (v < 900) return "HIGH";
    return "CRITICAL";
  }

  String getLevelvibration(double v) {
    if (v < 1.020) return "LOW";
    if (v < 1.060) return "MID";
    if (v < 1.150) return "HIGH";
    return "CRITICAL";
  }

  // Get color based on level and theme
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
        return isDark ? Colors.red.shade400 : Colors.red.shade600;
      default:
        return Theme.of(context).colorScheme.onSurface;
    }
  }

  // Determine final status
  String getFinalStatus() {
    final tempLevel = getLeveltemp(temperature);
    final soundLevel = getLevelsound(sound);
    final vibrationLevel = getLevelvibration(vibration);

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
    if (status == "NORMAL") {
      return isDark ? Colors.green.shade400 : Colors.green.shade600;
    } else {
      return isDark ? Colors.red.shade400 : Colors.red.shade600;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tempLevel = getLeveltemp(temperature);
    final soundLevel = getLevelsound(sound);
    final vibrationLevel = getLevelvibration(vibration);
    final finalStatus = getFinalStatus();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: 140.h),
      margin: EdgeInsets.symmetric(vertical: 8.h, horizontal: 4.w),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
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
            // Header with timestamp
            if (timestamp != null) ...[
              Text(
                _formatTimestamp(timestamp!),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.6),
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 8.h),
            ],

            // Readings Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildSensorColumn(
                  context,
                  "Temperature",
                  "${temperature.toStringAsFixed(1)}°C",
                  tempLevel,
                ),
                _buildVerticalDivider(context),
                _buildSensorColumn(
                  context,
                  "Sound",
                  "${sound.toStringAsFixed(1)} dB",
                  soundLevel,
                ),
                _buildVerticalDivider(context),
                _buildSensorColumn(
                  context,
                  "Vibration",
                  "${vibration.toStringAsFixed(3)} g",
                  vibrationLevel,
                ),
              ],
            ),

            SizedBox(height: 16.h),

            // Status Row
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
                      ).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: getStatusColor(
                          finalStatus,
                          context,
                        ).withOpacity(0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          finalStatus == "NORMAL"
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
      color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
    );
  }

  Widget _buildSensorColumn(
    BuildContext context,
    String title,
    String value,
    String level,
  ) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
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
              color: getLevelColor(level, context).withOpacity(0.15),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Text(
              level,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: getLevelColor(level, context),
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    return '${timestamp.day}/${timestamp.month}/${timestamp.year} ${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
  }
}
