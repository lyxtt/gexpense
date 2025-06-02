import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class BarChartWidget extends StatelessWidget {
  final Map<String, double> data; // key: tên (ví dụ thành viên), value: số tiền

  const BarChartWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final colors = [
      Colors.orangeAccent,
      Colors.blueAccent,
      Colors.greenAccent,
      Colors.purpleAccent,
      Colors.redAccent,
      Colors.yellowAccent,
      Colors.tealAccent,
    ];

    final maxY = (data.values.isEmpty) ? 0 : data.values.reduce((a, b) => a > b ? a : b) * 1.2;

    return SizedBox(
      height: 250,
      child: BarChart(
        BarChartData(
          maxY: maxY as double,
          barGroups: _buildBarGroups(colors),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: _bottomTitleWidgets,
                reservedSize: 42,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: maxY / 5,
                reservedSize: 50,
                getTitlesWidget: (value, meta) {
                  return Transform.rotate(
                    angle: -90 * 3.1415927 / 180, // xoay -45 độ (radian)
                    child: Text(
                      '\$${value.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.left,
                    ),
                  );
                },
              ),
            ),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(show: true),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              tooltipBgColor: Colors.grey.shade700,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final name = data.keys.elementAt(group.x.toInt());
                return BarTooltipItem(
                  '$name\n\$${rod.toY.toStringAsFixed(2)}',
                  const TextStyle(color: Colors.white),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<BarChartGroupData> _buildBarGroups(List<Color> colors) {
    final List<BarChartGroupData> groups = [];
    int i = 0;
    data.forEach((key, value) {
      final color = colors[i % colors.length];
      groups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: value,
              color: color,
              width: 20,
              borderRadius: BorderRadius.circular(6),
            )
          ],
          showingTooltipIndicators: [0],
        ),
      );
      i++;
    });
    return groups;
  }

  Widget _bottomTitleWidgets(double value, TitleMeta meta) {
    final style = const TextStyle(
      color: Colors.black87,
      fontWeight: FontWeight.bold,
      fontSize: 12,
    );
    String text = '';
    if (value.toInt() >= 0 && value.toInt() < data.length) {
      text = data.keys.elementAt(value.toInt());
    }
    return SideTitleWidget(
      axisSide: meta.axisSide,
      space: 6,
      child: Text(text, style: style, textAlign: TextAlign.center),
    );
  }
}
