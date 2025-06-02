import 'package:flutter/material.dart';

class DashedLine extends StatelessWidget {
  final double height;
  final Color color;
  final double dashWidth;
  final double dashSpace;
  final double? indent;
  final double? endIndent;

  const DashedLine({
    this.height = 1,
    this.color = Colors.grey,
    this.dashWidth = 5,
    this.dashSpace = 3,
    this.indent,
    this.endIndent,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth - (indent ?? 0) - (endIndent ?? 0);
      final dashCount = (width / (dashWidth + dashSpace)).floor();

      return Padding(
        padding: EdgeInsets.only(left: indent ?? 0, right: endIndent ?? 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(dashCount, (_) {
            return Container(
              width: dashWidth,
              height: height,
              color: color,
            );
          }),
        ),
      );
    });
  }
}
