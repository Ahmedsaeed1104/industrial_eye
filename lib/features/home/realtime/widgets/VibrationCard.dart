// SensorCard.dart (Updated)
// Modern Gauge + Line Chart + Value Indicator

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:syncfusion_flutter_gauges/gauges.dart';

class Vibrationcard extends StatelessWidget {
  final String title;
  final double value;
  final String unit;
  final List<double> history;
  final String level;

  const Vibrationcard({
    super.key,
    required this.title,
    required this.value,
    required this.unit,
    required this.history,
    required this.level,
  });

  Color getColor() {
    switch (level) {
      case 'LOW':
        return Colors.green;
      case 'MID':
        return Colors.yellow.shade700;
      case 'HIGH':
        return Colors.orange;
      case 'CRITICAL':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 500.w,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        // color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(width: 3, color: Color.fromARGB(255, 45, 188, 240)),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 30.sp, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 10.h),

          // GAUGE -------------------------------------------------
          SizedBox(
            height: 150.h,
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
                      color: Colors.green,
                      startWidth: 20,
                      endWidth: 20,
                    ),
                    GaugeRange(
                      startValue: 1.020,
                      endValue: 1.060,
                      color: Colors.yellow.shade700,
                      startWidth: 20,
                      endWidth: 20,
                    ),
                    GaugeRange(
                      startValue: 1.060,
                      endValue: 1.150,
                      color: Colors.orange,
                      startWidth: 20,
                      endWidth: 20,
                    ),
                    GaugeRange(
                      startValue: 1.150,
                      endValue: 1.250,
                      color: Colors.red,
                      startWidth: 20,
                      endWidth: 20,
                    ),
                  ],

                  pointers: [
                    NeedlePointer(
                      value: value,
                      needleColor: const Color.fromARGB(255, 45, 188, 240),
                      needleLength: 1,
                      needleStartWidth: 0.5,
                      needleEndWidth: 3,
                      knobStyle: KnobStyle(
                        color: const Color.fromARGB(255, 255, 255, 255),
                        sizeUnit: GaugeSizeUnit.logicalPixel,
                        knobRadius: 6,
                      ),
                    ),
                  ],

                  annotations: [
                    GaugeAnnotation(
                      widget: Column(
                        children: [
                          Text(
                            value.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 20),
                          Text(unit, style: TextStyle(fontSize: 14)),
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

          // LEVEL INDICATOR --------------------------------------
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: getColor().withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              level,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: getColor(),
              ),
            ),
          ),

          SizedBox(height: 20.h),

          // LINE GRAPH -------------------------------------------
          SizedBox(
            height: 60,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (history.length - 1).toDouble(),
                minY: history.reduce((a, b) => a < b ? a : b) - 1,
                maxY: history.reduce((a, b) => a > b ? a : b) + 1,
                gridData: FlGridData(show: false),
                titlesData: FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (int i = 0; i < history.length; i++)
                        FlSpot(i.toDouble(), history[i]),
                    ],
                    isCurved: true,
                    barWidth: 3,
                    dotData: FlDotData(show: false),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
