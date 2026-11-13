import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../today/domain/models/bodyweight_entry.dart';

/// Line chart of bodyweight over time. The line draws itself in from left to
/// right whenever the plotted entries change.
class BodyweightChart extends StatelessWidget {
  const BodyweightChart({super.key, required this.entries, this.height = 190});

  /// Entries to plot, oldest first.
  final List<BodyweightEntry> entries;
  final double height;

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _date(DateTime d) => '${_months[d.month - 1]} ${d.day}';

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return SizedBox(height: height);

    final weights = entries.map((e) => e.weightKg);
    final minW = weights.reduce((a, b) => a < b ? a : b);
    final maxW = weights.reduce((a, b) => a > b ? a : b);
    // Pad the axis so a flat line sits mid-chart and points never clip.
    final pad = ((maxW - minW) * 0.2).clamp(0.3, 5.0);
    final lo = minW - pad;
    final hi = maxW + pad;
    final labelStyle = AppTypography.labelSmall.copyWith(
      color: AppColors.textMuted,
      fontSize: 10,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 36,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(hi.toStringAsFixed(1), style: labelStyle),
                    Text(((hi + lo) / 2).toStringAsFixed(1), style: labelStyle),
                    Text(lo.toStringAsFixed(1), style: labelStyle),
                  ],
                ),
              ),
              Expanded(
                child: TweenAnimationBuilder<double>(
                  // Keyed on the data so a new range redraws the line.
                  key: ValueKey(
                    '${entries.length}-${entries.first.date}-${entries.last.date}',
                  ),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeInOutCubic,
                  builder: (context, t, _) => CustomPaint(
                    painter: _BodyweightPainter(
                      entries: entries,
                      lo: lo,
                      hi: hi,
                      progress: t,
                      line: AppColors.primary,
                      grid: AppColors.borderSubtle,
                      dotFill: AppColors.surface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 36),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_date(entries.first.date), style: labelStyle),
              if (entries.length > 1)
                Text(_date(entries.last.date), style: labelStyle),
            ],
          ),
        ),
      ],
    );
  }
}

class _BodyweightPainter extends CustomPainter {
  _BodyweightPainter({
    required this.entries,
    required this.lo,
    required this.hi,
    required this.progress,
    required this.line,
    required this.grid,
    required this.dotFill,
  });

  final List<BodyweightEntry> entries;
  final double lo;
  final double hi;
  final double progress;
  final Color line;
  final Color grid;
  final Color dotFill;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 6.0;
    final w = size.width - inset * 2;
    final h = size.height - inset * 2;

    // Horizontal grid lines at top, middle, bottom (match the axis labels).
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final f in [0.0, 0.5, 1.0]) {
      final y = inset + h * f;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final firstDay = entries.first.date;
    final spanDays = entries.last.date.difference(firstDay).inHours / 24;
    Offset point(BodyweightEntry e) {
      final x = spanDays == 0
          ? w / 2
          : w * (e.date.difference(firstDay).inHours / 24) / spanDays;
      final y = h * (1 - (e.weightKg - lo) / (hi - lo));
      return Offset(inset + x, inset + y);
    }

    final points = entries.map(point).toList();

    if (points.length > 1) {
      // Smooth path through the points.
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        final p0 = points[i - 1];
        final p1 = points[i];
        final midX = (p0.dx + p1.dx) / 2;
        path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }

      // Only the first `progress` of the line is drawn.
      final metric = path.computeMetrics().first;
      final visible = metric.extractPath(0, metric.length * progress);
      final end =
          metric.getTangentForOffset(metric.length * progress)?.position ??
          points.last;

      final fill = Path.from(visible)
        ..lineTo(end.dx, inset + h)
        ..lineTo(points.first.dx, inset + h)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, inset),
            Offset(0, inset + h),
            [line.withAlpha(70), line.withAlpha(0)],
          ),
      );
      canvas.drawPath(
        visible,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    }

    // Dots appear as the line reaches them; the latest is emphasized.
    final reached = points.isEmpty ? 0 : points.last.dx - points.first.dx;
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final along = reached == 0 ? 1.0 : (p.dx - points.first.dx) / reached;
      if (points.length > 1 && along > progress + 0.001) continue;
      final isLast = i == points.length - 1;
      final r = isLast ? 5.0 : 2.8;
      canvas.drawCircle(p, r, Paint()..color = dotFill);
      canvas.drawCircle(
        p,
        r,
        Paint()
          ..color = line
          ..style = isLast ? PaintingStyle.fill : PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }
  }

  @override
  bool shouldRepaint(_BodyweightPainter old) =>
      old.progress != progress ||
      old.entries != entries ||
      old.lo != lo ||
      old.hi != hi ||
      old.line != line;
}
