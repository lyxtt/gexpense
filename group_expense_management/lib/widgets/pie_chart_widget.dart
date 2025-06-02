import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class PieChartWidget extends StatelessWidget {
  final Map<String, double> data; // key: category name, value: amount

  const PieChartWidget({super.key, required this.data});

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

    // Tính tổng giá trị để tính % từng phần
    final total = data.values.fold(0.0, (a, b) => a + b);

    // Tạo danh sách PieChartSectionData cho fl_chart
    final sections = <PieChartSectionData>[];
    int colorIndex = 0;

    data.forEach((category, amount) {
      final percent = total == 0 ? 0 : (amount / total) * 100;
      final color = colors[colorIndex % colors.length];
      colorIndex++;

      sections.add(
        PieChartSectionData(
          color: color,
          value: amount,
          title: '${percent.toStringAsFixed(1)}%',
          radius: 50,
          titleStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );
    });

    return Column(
      children: [
        SizedBox(
          height: 150,
          child: PieChart(
            PieChartData(
              sections: sections,
              centerSpaceRadius: 40,
              sectionsSpace: 2,
              borderData: FlBorderData(show: false),
              // can add touch data here if want
            ),
          ),
        ),
        const SizedBox(height: 30),
        // Legend
        Wrap(
          spacing: 10,
          runSpacing: 6,
          children: data.keys.map((category) {
            final index = data.keys.toList().indexOf(category);
            final color = colors[index % colors.length];
            return LegendItem(color: color, text: category);
          }).toList(),
        )
      ],
    );
  }
}

class LegendItem extends StatelessWidget {
  final Color color;
  final String text;

  const LegendItem({super.key, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 16, height: 16, color: color),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 14)),
      ],
    );
  }
}
