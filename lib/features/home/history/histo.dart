import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:predective_maintenance_graduation_app/features/home/history/widgets/HistoryWidget.dart';
import 'package:predective_maintenance_graduation_app/features/home/realtime/data/DataManager.dart';

class HistoricalScreen extends StatefulWidget {
  const HistoricalScreen({super.key});

  @override
  State<HistoricalScreen> createState() => _HistoricalScreenState();
}

class _HistoricalScreenState extends State<HistoricalScreen> {
  late final DataManager dataManager;
  List<Map<String, dynamic>> historicalData = [];
  bool isLoading = false;
  bool hasMoreData = true;
  int currentLimit = 5;
  int dataStep = 5; // عدد البيانات التي نضيفها في كل مرة
  int maxLimit = 50; // أقصى حد للبيانات

  @override
  void initState() {
    super.initState();
    dataManager = DataManager();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      isLoading = true;
    });

    try {
      // جلب بيانات أكثر قليلاً للتأكد من وجود بيانات كافية
      final initialData = await dataManager.getInitialData(historyCount: 20);

      setState(() {
        historicalData = [_createDataMap(initialData)];
        isLoading = false;
      });
    } catch (e) {
      print('Error loading initial data: $e');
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
      'timestampHistory': firebaseData['timestampHistory'] ?? [], // أضف هذا
    };
  }

  Future<void> _loadMoreData() async {
    if (isLoading || !hasMoreData) return;

    setState(() {
      isLoading = true;
    });

    try {
      // زيادة الحد
      currentLimit += dataStep;

      // إذا وصلنا للحد الأقصى
      if (currentLimit >= maxLimit) {
        setState(() {
          hasMoreData = false;
        });
      }

      // جلب بيانات جديدة بالحد الجديد
      final newData = await dataManager.getInitialData(
        historyCount: currentLimit,
      );

      setState(() {
        historicalData = [_createDataMap(newData)];
        isLoading = false;
      });
    } catch (e) {
      print('Error loading more data: $e');
      setState(() {
        isLoading = false;
      });
    }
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
    final timestampHistory = List<String>.from(
      data['timestampHistory'] ?? [],
    ); // جلب الـ timestamps

    // التأكد من أن لدينا بيانات كافية
    final availableData = tempHistory.length;
    final displayCount = currentLimit > availableData
        ? availableData
        : currentLimit;

    // نأخذ آخر `displayCount` قراءات (الأحدث أولاً)
    final recentTemp = tempHistory.sublist(availableData - displayCount);
    final recentSound = soundHistory.sublist(availableData - displayCount);
    final recentVibration = vibrationHistory.sublist(
      availableData - displayCount,
    );
    final recentTimestamps = timestampHistory.sublist(
      availableData - displayCount,
    );

    // نعكس الترتيب لنظهر الأحدث أولاً
    final reversedTemp = List<double>.from(recentTemp.reversed);
    final reversedSound = List<double>.from(recentSound.reversed);
    final reversedVibration = List<double>.from(recentVibration.reversed);
    final reversedTimestamps = List<String>.from(recentTimestamps.reversed);

    // إنشاء الwidgets مع timestamps حقيقية
    List<Widget> widgets = [];

    for (int i = 0; i < reversedTemp.length; i++) {
      // تحويل الـ timestamp من String إلى DateTime
      DateTime timestamp;
      try {
        final parts = reversedTimestamps[i].split(' ');
        final dateParts = parts[0].split('-');
        final timeParts = parts[1].split(':');

        timestamp = DateTime(
          int.parse(dateParts[0]), // year
          int.parse(dateParts[1]), // month
          int.parse(dateParts[2]), // day
          int.parse(timeParts[0]), // hour
          int.parse(timeParts[1]), // minute
          int.parse(timeParts[2]), // second
        );
      } catch (e) {
        print('Error parsing timestamp: ${reversedTimestamps[i]}');
        // إذا فشل التحويل، نستخدم timestamp افتراضي
        timestamp = DateTime.now().subtract(Duration(minutes: i * 10));
      }

      widgets.add(
        Column(
          children: [
            SizedBox(height: 10.h),
            HistoryWidget(
              temperature: reversedTemp[i],
              sound: reversedSound[i],
              vibration: reversedVibration[i],
              timestamp: timestamp,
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

    return "Showing $displayCount of $availableData readings";
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // Main Content
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            child: Column(
              children: [
                // Data Count Info
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.h),
                  child: Text(
                    _getDataCountText(),
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                Expanded(
                  child: isLoading && historicalData.isEmpty
                      ? Center(child: CircularProgressIndicator())
                      : ListView(
                          children: [
                            ..._buildHistoryWidgets(),
                            if (isLoading && historicalData.isNotEmpty)
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: 20.h),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                            SizedBox(height: 80.h),
                          ],
                        ),
                ),
              ],
            ),
          ),

          // Floating Buttons
          Positioned(
            bottom: 20.h,
            right: 16.w,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Load More Data Button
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
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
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
