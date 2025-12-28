import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:syncfusion_flutter_gauges/gauges.dart';

class VibrationCard extends StatelessWidget {
  final String title;
  final double value;
  final String unit;
  final List<double> history;
  final String level;

  const VibrationCard({
    super.key,
    required this.title,
    required this.value,
    required this.unit,
    required this.history,
    required this.level,
  });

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

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final levelColor = getLevelColor(level, context);

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: 320.h),
      margin: EdgeInsets.symmetric(vertical: 8.h, horizontal: 4.w),
      padding: EdgeInsets.all(20.r),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black54 : Colors.grey.shade300,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with title
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      "Live Monitoring",
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
              // Level Indicator
              Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: levelColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: levelColor.withOpacity(0.3),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  level,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: levelColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 24.h),

          // Gauge Section
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Gauge
              Expanded(
                child: Container(
                  height: 180.h,
                  padding: EdgeInsets.all(8.r),
                  child: SfRadialGauge(
                    axes: [
                      RadialAxis(
                        minimum: 0.995,
                        maximum: 1.250,
                        startAngle: 180,
                        endAngle: 0,
                        showTicks: false,
                        showLabels: false,
                        radiusFactor: 0.9,
                        // Color Ranges
                        ranges: [
                          GaugeRange(
                            startValue: 0.995,
                            endValue: 1.020,
                            color: getLevelColor("LOW", context),
                            startWidth: 16,
                            endWidth: 16,
                          ),
                          GaugeRange(
                            startValue: 1.020,
                            endValue: 1.060,
                            color: getLevelColor("MID", context),
                            startWidth: 16,
                            endWidth: 16,
                          ),
                          GaugeRange(
                            startValue: 1.060,
                            endValue: 1.150,
                            color: getLevelColor("HIGH", context),
                            startWidth: 16,
                            endWidth: 16,
                          ),
                          GaugeRange(
                            startValue: 1.150,
                            endValue: 1.250,
                            color: getLevelColor("CRITICAL", context),
                            startWidth: 16,
                            endWidth: 16,
                          ),
                        ],
                        pointers: [
                          NeedlePointer(
                            value: value,
                            needleColor: Theme.of(context).colorScheme.primary,
                            needleLength: 1,
                            needleStartWidth: 0.5,
                            needleEndWidth: 3,
                            knobStyle: KnobStyle(
                              color: Theme.of(context).colorScheme.surface,
                              sizeUnit: GaugeSizeUnit.logicalPixel,
                              knobRadius: 8,
                              borderWidth: 2,
                              borderColor: Theme.of(
                                context,
                              ).colorScheme.primary,
                            ),
                          ),
                        ],
                        annotations: [
                          GaugeAnnotation(
                            widget: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  value.toStringAsFixed(3),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineLarge
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface,
                                      ),
                                ),
                                SizedBox(height: 4.h),
                                Text(
                                  unit,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withOpacity(0.7),
                                        fontWeight: FontWeight.w500,
                                      ),
                                ),
                              ],
                            ),
                            angle: 90,
                            positionFactor: 0.5,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 24.h),

          // History Graph
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Recent History",
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      "Last ${history.length} readings",
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Container(
                  height: 80.h,
                  child: LineChart(
                    LineChartData(
                      minX: 0,
                      maxX: (history.length - 1).toDouble(),
                      minY: history.reduce((a, b) => a < b ? a : b) - 0.02,
                      maxY: history.reduce((a, b) => a > b ? a : b) + 0.02,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 0.02,
                        getDrawingHorizontalLine: (value) {
                          return FlLine(
                            color: Theme.of(
                              context,
                            ).colorScheme.outline.withOpacity(0.1),
                            strokeWidth: 1,
                          );
                        },
                      ),
                      titlesData: FlTitlesData(show: false),
                      borderData: FlBorderData(
                        show: true,
                        border: Border.all(
                          color: Theme.of(
                            context,
                          ).colorScheme.outline.withOpacity(0.1),
                          width: 1,
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: [
                            for (int i = 0; i < history.length; i++)
                              FlSpot(i.toDouble(), history[i]),
                          ],
                          isCurved: true,
                          barWidth: 2.5,
                          color: Theme.of(context).colorScheme.primary,
                          belowBarData: BarAreaData(
                            show: true,
                            color: Theme.of(
                              context,
                            ).colorScheme.primary.withOpacity(0.1),
                          ),
                          dotData: FlDotData(
                            show: true,
                            getDotPainter: (spot, percent, barData, index) {
                              return FlDotCirclePainter(
                                radius: index == history.length - 1 ? 3 : 0,
                                color: Theme.of(context).colorScheme.primary,
                                strokeWidth: 2,
                                strokeColor: Theme.of(
                                  context,
                                ).colorScheme.surface,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
