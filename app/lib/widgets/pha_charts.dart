import 'package:flutter/material.dart';
import '../models/pha_models.dart';
import '../theme/pha_theme.dart';

class SleepStackedBarChart extends StatelessWidget {
  const SleepStackedBarChart({super.key, required this.data});

  final List<SleepDayData> data;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 170,
      child: CustomPaint(
        painter: _SleepBarPainter(data),
        child: Container(),
      ),
    );
  }
}

class _SleepBarPainter extends CustomPainter {
  _SleepBarPainter(this.data);

  final List<SleepDayData> data;

  @override
  void paint(Canvas canvas, Size size) {
    const double bottomLabelHeight = 24;
    final chartHeight = size.height - bottomLabelHeight;
    const double maxHours = 9.0;
    final count = data.length;
    final slotWidth = size.width / count;
    final barWidth = (slotWidth * 0.46).clamp(14.0, 26.0);

    final gridPaint = Paint()
      ..color = PhaColors.border
      ..strokeWidth = 1;

    for (int i = 1; i <= 3; i++) {
      final y = chartHeight - (chartHeight * (i * 3.0 / maxHours));
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    for (int i = 0; i < count; i++) {
      final d = data[i];
      final x = slotWidth * i + (slotWidth - barWidth) / 2;

      final deepH = (d.deepHours / maxHours) * chartHeight;
      final remH = (d.remHours / maxHours) * chartHeight;
      final lightH = (d.lightHours / maxHours) * chartHeight;

      double currentBottom = chartHeight;

      // Deep (bottom)
      final deepRect = Rect.fromLTWH(x, currentBottom - deepH, barWidth, deepH);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          deepRect,
          bottomLeft: const Radius.circular(6),
          bottomRight: const Radius.circular(6),
        ),
        Paint()..color = PhaColors.sleepDeep,
      );
      currentBottom -= deepH;

      // REM (middle)
      final remRect = Rect.fromLTWH(x, currentBottom - remH, barWidth, remH);
      canvas.drawRect(remRect, Paint()..color = PhaColors.sleepRem);
      currentBottom -= remH;

      // Light (top)
      final lightRect =
          Rect.fromLTWH(x, currentBottom - lightH, barWidth, lightH);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          lightRect,
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        ),
        Paint()..color = PhaColors.sleepLight,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: d.day,
          style: const TextStyle(
            color: PhaColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(slotWidth * i + (slotWidth - tp.width) / 2, chartHeight + 6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SleepBarPainter oldDelegate) =>
      oldDelegate.data != data;
}

class TelemetryAreaChart extends StatelessWidget {
  const TelemetryAreaChart({
    super.key,
    required this.values,
    required this.lineColor,
  });

  final List<double> values;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: CustomPaint(
        painter: _TelemetryAreaPainter(values, lineColor),
        child: Container(),
      ),
    );
  }
}

class _TelemetryAreaPainter extends CustomPainter {
  _TelemetryAreaPainter(this.values, this.lineColor);

  final List<double> values;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    const double bottomHeight = 22;
    final chartH = size.height - bottomHeight;

    final minVal = values.reduce((a, b) => a < b ? a : b) - 4;
    final maxVal = values.reduce((a, b) => a > b ? a : b) + 4;
    final span = (maxVal - minVal).abs() < 1 ? 1.0 : (maxVal - minVal);

    final gridPaint = Paint()
      ..color = PhaColors.border
      ..strokeWidth = 1;
    for (int i = 0; i <= 2; i++) {
      final y = (chartH / 2) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final points = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x = (size.width / (values.length - 1)) * i;
      final norm = (values[i] - minVal) / span;
      final y = chartH - (norm * (chartH - 12)) - 6;
      points.add(Offset(x, y));
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    final areaPath = Path.from(path)
      ..lineTo(points.last.dx, chartH)
      ..lineTo(points.first.dx, chartH)
      ..close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.28),
          lineColor.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, chartH));
    canvas.drawPath(areaPath, areaPaint);

    final strokePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, strokePaint);

    // Highlight latest point
    canvas.drawCircle(points.last, 5, Paint()..color = lineColor);
    canvas.drawCircle(
      points.last,
      2.5,
      Paint()..color = Colors.white,
    );

    const labels = ['00:00', '06:00', '12:00', 'Now'];
    for (int i = 0; i < labels.length; i++) {
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(color: PhaColors.textMuted, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = i == 0
          ? 0.0
          : i == labels.length - 1
              ? size.width - tp.width
              : (size.width / (labels.length - 1)) * i - tp.width / 2;
      tp.paint(canvas, Offset(dx, chartH + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _TelemetryAreaPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.lineColor != lineColor;
}
