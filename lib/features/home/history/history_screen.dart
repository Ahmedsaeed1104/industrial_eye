import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:industrial_eye/features/home/detections/data/services/detection_result_service.dart';
import 'package:industrial_eye/features/home/history/widgets/history_widget.dart';
import 'package:industrial_eye/features/home/realtime/data/data_manager.dart';

class HistoricalScreen extends StatefulWidget {
  const HistoricalScreen({super.key});

  @override
  State<HistoricalScreen> createState() => _HistoricalScreenState();
}

class _HistoricalScreenState extends State<HistoricalScreen> {
  late final DataManager dataManager;
  final DetectionResultService _detectionService = DetectionResultService();
  List<Map<String, dynamic>> historicalData = [];
  bool isLoading = false;
  bool hasMoreData = true;
  int currentLimit = 5;
  int dataStep = 5;
  int maxLimit = 50;

  @override
  void initState() {
    super.initState();
    dataManager = DataManager();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final initialData = await dataManager.getInitialData(historyCount: 20);

      if (!mounted) return;

      setState(() {
        historicalData = [_createDataMap(initialData)];
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading initial data: $e');
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  Map<String, dynamic> _createDataMap(Map<String, dynamic> firebaseData) {
    return {
      'temperature': firebaseData['temp'] ?? 33.0,
      'sound': firebaseData['sound'] ?? 500.0,
      'vibration': firebaseData['vibration'] ?? 1.2,
      'tempHistory': firebaseData['tempHistory'] ?? [],
      'soundHistory': firebaseData['soundHistory'] ?? [],
      'vibrationHistory': firebaseData['vibrationHistory'] ?? [],
      'timestampHistory': firebaseData['timestampHistory'] ?? [],
    };
  }

  Future<void> _loadMoreData() async {
    if (isLoading || !hasMoreData || !mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      currentLimit += dataStep;

      if (currentLimit >= maxLimit) {
        if (!mounted) return;
        setState(() {
          hasMoreData = false;
        });
      }

      final newData = await dataManager.getInitialData(
        historyCount: currentLimit,
      );

      if (!mounted) return;

      setState(() {
        historicalData = [_createDataMap(newData)];
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading more data: $e');
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }

  Map<String, dynamic>? _getDetectionResultsForTimestamp(DateTime timestamp) {
    final allResults = _detectionService.getAllResults();
    Map<String, dynamic>? detectionResults;

    for (final result in allResults) {
      final resultTime = result['timestamp'] as DateTime;
      final timeDiff = resultTime.difference(timestamp).abs();

      if (timeDiff <= const Duration(minutes: 10)) {
        final sensorType = result['sensorType'];
        if (sensorType != null) {
          detectionResults ??= {};
          detectionResults[sensorType] = {
            'isAnomaly': result['isAnomaly'],
            'confidence': result['confidence'],
            'mse': result['mse'],
            'timestamp': result['timestamp'],
          };
        }
      }
    }

    return detectionResults;
  }

  List<Widget> _buildHistoryWidgets() {
    if (historicalData.isEmpty) {
      return [
        Center(
          child: Text(
            'No historical data available',
            style: TextStyle(fontSize: 16.sp, color: Colors.grey),
          ),
        ),
      ];
    }

    final data = historicalData.first;
    final tempHistory = List<double>.from(data['tempHistory'] ?? []);
    final soundHistory = List<double>.from(data['soundHistory'] ?? []);
    final vibrationHistory = List<double>.from(data['vibrationHistory'] ?? []);
    final timestampHistory = List<String>.from(data['timestampHistory'] ?? []);

    final availableData = tempHistory.length;
    final displayCount = currentLimit > availableData
        ? availableData
        : currentLimit;

    final recentTemp = tempHistory.sublist(availableData - displayCount);
    final recentSound = soundHistory.sublist(availableData - displayCount);
    final recentVibration = vibrationHistory.sublist(
      availableData - displayCount,
    );
    final recentTimestamps = timestampHistory.sublist(
      availableData - displayCount,
    );

    final reversedTemp = List<double>.from(recentTemp.reversed);
    final reversedSound = List<double>.from(recentSound.reversed);
    final reversedVibration = List<double>.from(recentVibration.reversed);
    final reversedTimestamps = List<String>.from(recentTimestamps.reversed);

    List<Widget> widgets = [];

    for (int i = 0; i < reversedTemp.length; i++) {
      DateTime timestamp;
      try {
        final parts = reversedTimestamps[i].split(' ');
        final dateParts = parts[0].split('-');
        final timeParts = parts[1].split(':');

        timestamp = DateTime(
          int.parse(dateParts[0]),
          int.parse(dateParts[1]),
          int.parse(dateParts[2]),
          int.parse(timeParts[0]),
          int.parse(timeParts[1]),
          int.parse(timeParts[2]),
        );
      } catch (e) {
        debugPrint('Error parsing timestamp: ${reversedTimestamps[i]}');
        timestamp = DateTime.now().subtract(Duration(minutes: i * 10));
      }

      final detectionResults = _getDetectionResultsForTimestamp(timestamp);

      widgets.add(
        Column(
          children: [
            SizedBox(height: 10.h),
            HistoryWidget(
              temperature: reversedTemp[i],
              sound: reversedSound[i],
              vibration: reversedVibration[i],
              timestamp: timestamp,
              detectionResults: detectionResults,
            ),
          ],
        ),
      );
    }

    return widgets;
  }

  String _getDataCountText() {
    if (historicalData.isEmpty) return "No Data";

    final data = historicalData.first;
    final tempHistory = List<double>.from(data['tempHistory'] ?? []);
    final availableData = tempHistory.length;
    final displayCount = currentLimit > availableData
        ? availableData
        : currentLimit;

    return "Showing $displayCount readings";
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _getDataCountText(),
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      StreamBuilder<List<Map<String, dynamic>>>(
                        stream: _detectionService.resultsStream,
                        builder: (context, snapshot) {
                          final detectionCount = snapshot.data?.length ?? 0;
                          if (detectionCount > 0) {
                            return Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 4.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12.r),
                                border: Border.all(
                                  color: Colors.blue.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.auto_awesome,
                                    size: 12.r,
                                    color: Colors.blue,
                                  ),
                                  SizedBox(width: 4.w),
                                  Text(
                                    '$detectionCount ML',
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: Colors.blue,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          return SizedBox();
                        },
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: isLoading && historicalData.isEmpty
                      ? Center(
                          child: CircularProgressIndicator(
                            color: Colors.blueAccent,
                          ),
                        )
                      : ListView(
                          children: [
                            ..._buildHistoryWidgets(),
                            if (isLoading && historicalData.isNotEmpty)
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: 20.h),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.blueAccent,
                                  ),
                                ),
                              ),
                            SizedBox(height: 80.h),
                          ],
                        ),
                ),
              ],
            ),
          ),

          Positioned(
            bottom: 20.h,
            right: 16.w,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (hasMoreData)
                  _buildFloatingButton(
                    context,
                    icon: Icons.history,
                    label: "Load More Data",
                    backgroundColor: isDark
                        ? Colors.blue.shade700
                        : Colors.blue.shade500,
                    onPressed: _loadMoreData,
                  ),
                if (!hasMoreData)
                  _buildFloatingButton(
                    context,
                    icon: Icons.check_circle,
                    label: "Maximum Reached",
                    backgroundColor: Colors.grey,
                    onPressed: () {},
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color backgroundColor,
    required VoidCallback onPressed,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(30.r),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(30.r),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 20.r),
                SizedBox(width: 8.w),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    dataManager.dispose();
    super.dispose();
  }
}
