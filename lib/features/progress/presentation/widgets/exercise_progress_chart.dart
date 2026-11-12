import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_notifier.dart';
import '../../domain/models/exercise_progress_data.dart';

/// Pure layout calculator shared between the painter, X-axis label row, and
/// touch hit-testing so point positions and tooltips stay pixel-aligned.
@immutable
class _ChartGeometry {
  const _ChartGeometry({
    required this.width,
    required this.height,
    required this.sessionCount,
    required this.minY,
    required this.maxY,
  });

  static const double leftAxisWidth = 42.0;
  static const double rightPadding = 12.0;
  static const double topPadding = 16.0;
  static const double bottomPadding = 12.0;
  static const double dotEdgeInset = 14.0;

  final double width;
  final double height;
  final int sessionCount;
  final double minY;
  final double maxY;

  double get plotLeft => leftAxisWidth;
  double get plotRight => math.max(plotLeft + 1, width - rightPadding);
  double get plotTop => topPadding;
  double get plotBottom => math.max(plotTop + 1, height - bottomPadding);
  double get plotHeight => plotBottom - plotTop;

  double xForSession(int index) {
    final innerLeft = plotLeft + dotEdgeInset;
    final innerRight = math.max(innerLeft, plotRight - dotEdgeInset);
    if (sessionCount <= 1) {
      return (innerLeft + innerRight) / 2.0;
    }
    final t = index / (sessionCount - 1);
    return innerLeft + (innerRight - innerLeft) * t;
  }

  double yForWeight(double weightKg) {
    final range = math.max(1e-6, maxY - minY);
    final normalized = ((weightKg - minY) / range).clamp(0.0, 1.0);
    return plotBottom - (normalized * plotHeight);
  }
}

@immutable
class _YAxisBounds {
  const _YAxisBounds({
    required this.minY,
    required this.maxY,
    required this.ticks,
  });

  final double minY;
  final double maxY;
  final List<double> ticks;
}

/// Interactive set-by-set progression line chart supporting missing sets without
/// fake zero points, horizontal grid lines, chronological dates, and tooltips.
class ExerciseProgressChart extends StatefulWidget {
  const ExerciseProgressChart({
    super.key,
    required this.data,
    this.height = 196.0,
  });

  final ExerciseProgressData data;
  final double height;

  /// Returns an accessible, restrained color per set number (1-indexed),
  /// respecting Black & White grayscale mode automatically.
  static Color colorForSet(int setNumber) {
    if (ThemeNotifier.instance.isBlackAndWhite) {
      const bwPalette = [
        Color(0xFFFAFAFA),
        Color(0xFFB3B3B3),
        Color(0xFF808080),
        Color(0xFF525252),
      ];
      return bwPalette[(setNumber - 1) % bwPalette.length];
    }

    const palette = [
      Color(0xFF1D63EB), // Royal Blue (Set 1)
      Color(0xFF0D9488), // Muted Teal (Set 2)
      Color(0xFFD97706), // Restrained Amber (Set 3)
      Color(0xFF7C3AED), // Muted Violet (Set 4)
      Color(0xFFE11D48), // Rose Accent (Set 5)
    ];
    return palette[(setNumber - 1) % palette.length];
  }

  @override
  State<ExerciseProgressChart> createState() => _ExerciseProgressChartState();
}

class _ExerciseProgressChartState extends State<ExerciseProgressChart> {
  SetProgressPoint? _selectedPoint;

  @override
  void didUpdateWidget(ExerciseProgressChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _selectedPoint = null;
    }
  }

  _YAxisBounds _computeYBounds() {
    final weights = <double>[];
    for (final s in widget.data.series) {
      for (final point in s.pointsBySession) {
        if (point != null) {
          weights.add(point.weightKg);
        }
      }
    }

    if (weights.isEmpty) {
      return const _YAxisBounds(minY: 0, maxY: 10, ticks: [0, 5, 10]);
    }

    final rawMin = weights.reduce(math.min);
    final rawMax = weights.reduce(math.max);

    double minY;
    double maxY;
    if ((rawMax - rawMin).abs() < 0.001) {
      if (rawMax <= 0) {
        return const _YAxisBounds(minY: 0, maxY: 10, ticks: [0, 5, 10]);
      }
      final pad = math.max(2.5, (rawMax * 0.15).ceilToDouble());
      minY = math.max(0.0, rawMin - pad);
      maxY = rawMax + pad;
    } else {
      final span = rawMax - rawMin;
      final pad = math.max(1.0, span * 0.18);
      minY = math.max(0.0, rawMin - pad);
      maxY = rawMax + pad;
    }

    // Round outer bounds neatly so tick labels stay readable
    final span = maxY - minY;
    final stepBase = span <= 12 ? 2.5 : (span <= 30 ? 5.0 : 10.0);
    minY = math.max(0.0, (minY / stepBase).floor() * stepBase);
    maxY = (maxY / stepBase).ceil() * stepBase;
    if (maxY <= minY) {
      maxY = minY + stepBase * 2;
    }

    final ticks = <double>[
      minY,
      minY + (maxY - minY) / 3.0,
      minY + ((maxY - minY) * 2.0) / 3.0,
      maxY,
    ];

    return _YAxisBounds(minY: minY, maxY: maxY, ticks: ticks);
  }

  void _selectNearestPoint(
    Offset localPosition,
    _ChartGeometry geometry,
  ) {
    SetProgressPoint? closest;
    double closestDist = double.infinity;

    // 1. Prefer exact proximity within comfortable touch radius (48px)
    for (final s in widget.data.series) {
      for (final point in s.pointsBySession) {
        if (point == null) continue;
        final dx = geometry.xForSession(point.sessionIndex) - localPosition.dx;
        final dy = geometry.yForWeight(point.weightKg) - localPosition.dy;
        final dist = math.sqrt((dx * dx) + (dy * dy));
        if (dist < closestDist) {
          closestDist = dist;
          closest = point;
        }
      }
    }

    if (closest != null) {
      setState(() {
        _selectedPoint = closest;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bounds = _computeYBounds();
    final isBw = ThemeNotifier.instance.isBlackAndWhite;
    final chartSurfaceColor = AppColors.surfaceElevated;
    final tooltipBg = isBw ? const Color(0xFF262626) : const Color(0xFF0F172A);
    const tooltipTextColor = Color(0xFFF8FAFC);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Set Legend Row
        if (widget.data.series.isNotEmpty) ...[
          Wrap(
            spacing: AppTokens.spaceMd,
            runSpacing: AppTokens.spaceXs,
            children: [
              for (final s in widget.data.series)
                if (s.hasAnyPoint)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: ExerciseProgressChart.colorForSet(s.setNumber),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        s.label,
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
        ],

        // Interactive Chart Plot Surface + Tooltip Overlay
        Container(
          padding: const EdgeInsets.only(top: AppTokens.spaceXs, bottom: 6),
          decoration: BoxDecoration(
            color: chartSurfaceColor,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final chartWidth = constraints.maxWidth;
              final geometry = _ChartGeometry(
                width: chartWidth,
                height: widget.height,
                sessionCount: widget.data.sessions.length,
                minY: bounds.minY,
                maxY: bounds.maxY,
              );

              final selected = _selectedPoint;
              const tooltipMaxWidth = 148.0;
              double tooltipLeft = 0.0;
              double tooltipTop = 4.0;

              if (selected != null) {
                final px = geometry.xForSession(selected.sessionIndex);
                final py = geometry.yForWeight(selected.weightKg);
                tooltipLeft = (px - (tooltipMaxWidth / 2.0)).clamp(
                  geometry.plotLeft,
                  math.max(
                    geometry.plotLeft,
                    chartWidth - tooltipMaxWidth - 8.0,
                  ),
                );
                tooltipTop = py > 86.0 ? math.max(4.0, py - 74.0) : py + 12.0;
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: widget.height,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        GestureDetector(
                          key: const ValueKey('exercise_progress_chart_canvas'),
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (details) => _selectNearestPoint(
                            details.localPosition,
                            geometry,
                          ),
                          onLongPressStart: (details) => _selectNearestPoint(
                            details.localPosition,
                            geometry,
                          ),
                          onHorizontalDragUpdate: (details) =>
                              _selectNearestPoint(
                            details.localPosition,
                            geometry,
                          ),
                          child: CustomPaint(
                            size: Size(chartWidth, widget.height),
                            painter: _ExerciseProgressPainter(
                              series: widget.data.series,
                              geometry: geometry,
                              ticks: bounds.ticks,
                              selectedPoint: selected,
                              gridColor: AppColors.border,
                              axisTextColor: AppColors.textMuted,
                              surfaceDotStrokeColor: chartSurfaceColor,
                            ),
                          ),
                        ),
                        if (selected != null)
                          Positioned(
                            left: tooltipLeft,
                            top: tooltipTop,
                            child: IgnorePointer(
                              child: Container(
                                constraints: const BoxConstraints(
                                  maxWidth: tooltipMaxWidth,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: tooltipBg,
                                  borderRadius: BorderRadius.circular(
                                    AppTokens.radiusSm,
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.14),
                                  ),
                                  boxShadow: AppTokens.subtleShadow,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      selected.shortDateLabel,
                                      style: AppTypography.labelSmall.copyWith(
                                        color: tooltipTextColor.withValues(
                                          alpha: 0.72,
                                        ),
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: ExerciseProgressChart
                                                .colorForSet(
                                              selected.setNumber,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          'Set ${selected.setNumber}',
                                          style:
                                              AppTypography.labelSmall.copyWith(
                                            color: tooltipTextColor,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      selected.formattedPerformance,
                                      style: AppTypography.labelSmall.copyWith(
                                        color: tooltipTextColor,
                                        fontWeight: FontWeight.w600,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Synchronized Chronological X-Axis Date Labels
                  _XAxisDateLabelsRow(
                    sessions: widget.data.sessions,
                    geometry: geometry,
                    selectedSessionIndex: selected?.sessionIndex,
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Text(
          selectedHintText(_selectedPoint),
          style: AppTypography.bodySmall.copyWith(
            fontSize: 11.5,
            color: AppColors.textMuted,
          ),
          textAlign: TextAlign.right,
        ),
      ],
    );
  }

  String selectedHintText(SetProgressPoint? selected) {
    if (selected != null) {
      return '${selected.shortDateLabel} · Set ${selected.setNumber}: ${selected.formattedPerformance}';
    }
    return 'Tap any dot to inspect set weight and reps';
  }
}

class _XAxisDateLabelsRow extends StatelessWidget {
  const _XAxisDateLabelsRow({
    required this.sessions,
    required this.geometry,
    this.selectedSessionIndex,
  });

  final List<ExerciseSessionSnapshot> sessions;
  final _ChartGeometry geometry;
  final int? selectedSessionIndex;

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 22,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < sessions.length; i++)
            _buildLabel(i, sessions[i]),
        ],
      ),
    );
  }

  Widget _buildLabel(int index, ExerciseSessionSnapshot session) {
    final centerX = geometry.xForSession(index);
    const labelBoxWidth = 54.0;
    final left = (centerX - (labelBoxWidth / 2.0))
        .clamp(
          geometry.plotLeft - 6.0,
          math.max(
            geometry.plotLeft - 6.0,
            geometry.width - labelBoxWidth - 4.0,
          ),
        )
        .toDouble();
    final isSelected = selectedSessionIndex == index;

    return Positioned(
      left: left,
      top: 2,
      width: labelBoxWidth,
      child: Text(
        session.shortDateLabel,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.labelSmall.copyWith(
          fontSize: 10.5,
          color: isSelected ? AppColors.primary : AppColors.textMuted,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}

class _ExerciseProgressPainter extends CustomPainter {
  const _ExerciseProgressPainter({
    required this.series,
    required this.geometry,
    required this.ticks,
    required this.selectedPoint,
    required this.gridColor,
    required this.axisTextColor,
    required this.surfaceDotStrokeColor,
  });

  final List<SetProgressSeries> series;
  final _ChartGeometry geometry;
  final List<double> ticks;
  final SetProgressPoint? selectedPoint;
  final Color gridColor;
  final Color axisTextColor;
  final Color surfaceDotStrokeColor;

  String _formatTick(double value) {
    if ((value - value.roundToDouble()).abs() < 0.05) {
      return value.round().toString();
    }
    return value.toStringAsFixed(1);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.7)
      ..strokeWidth = 1.0;

    // 1. Horizontal Grid Lines & Y-Axis Labels
    for (final tick in ticks) {
      final y = geometry.yForWeight(tick);
      canvas.drawLine(
        Offset(geometry.plotLeft, y),
        Offset(geometry.plotRight, y),
        gridPaint,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: _formatTick(tick),
          style: TextStyle(
            fontSize: 10.0,
            fontWeight: FontWeight.w500,
            color: axisTextColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: geometry.plotLeft - 6);

      tp.paint(
        canvas,
        Offset(
          geometry.plotLeft - tp.width - 6,
          y - (tp.height / 2.0),
        ),
      );
    }

    // Y-axis unit tag ('kg') cleanly above top label
    final unitTp = TextPainter(
      text: TextSpan(
        text: 'kg',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          color: axisTextColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    unitTp.paint(
      canvas,
      Offset(
        math.max(4.0, geometry.plotLeft - unitTp.width - 6),
        2.0,
      ),
    );

    // 2. Vertical subtle session guide behind selected column
    if (selectedPoint != null) {
      final highlightX = geometry.xForSession(selectedPoint!.sessionIndex);
      final guidePaint = Paint()
        ..color = axisTextColor.withValues(alpha: 0.25)
        ..strokeWidth = 1.0;
      canvas.drawLine(
        Offset(highlightX, geometry.plotTop),
        Offset(highlightX, geometry.plotBottom),
        guidePaint,
      );
    }

    // 3. Draw Set-by-Set Lines and Points (skipping missing null sets cleanly)
    for (final setSeries in series) {
      final color = ExerciseProgressChart.colorForSet(setSeries.setNumber);
      final linePaint = Paint()
        ..color = color
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final dashedPaint = Paint()
        ..color = color.withValues(alpha: 0.4)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      SetProgressPoint? prevPoint;
      for (final point in setSeries.pointsBySession) {
        if (point == null) continue;
        if (prevPoint != null) {
          final p0 = Offset(
            geometry.xForSession(prevPoint.sessionIndex),
            geometry.yForWeight(prevPoint.weightKg),
          );
          final p1 = Offset(
            geometry.xForSession(point.sessionIndex),
            geometry.yForWeight(point.weightKg),
          );
          final isAdjacent = point.sessionIndex == prevPoint.sessionIndex + 1;
          if (isAdjacent) {
            final midX = (p0.dx + p1.dx) / 2.0;
            final path = Path()
              ..moveTo(p0.dx, p0.dy)
              ..cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
            canvas.drawPath(path, linePaint);
          } else {
            _drawDashedBridge(canvas, p0, p1, dashedPaint);
          }
        }
        prevPoint = point;
      }

      // Draw circular markers for every present recorded set point
      for (final point in setSeries.pointsBySession) {
        if (point == null) continue;
        final center = Offset(
          geometry.xForSession(point.sessionIndex),
          geometry.yForWeight(point.weightKg),
        );
        final isSelected = selectedPoint == point;

        if (isSelected) {
          canvas.drawCircle(
            center,
            8.0,
            Paint()..color = color.withValues(alpha: 0.22),
          );
        }

        canvas.drawCircle(
          center,
          isSelected ? 5.2 : 4.0,
          Paint()..color = color,
        );
        canvas.drawCircle(
          center,
          isSelected ? 2.0 : 1.5,
          Paint()..color = surfaceDotStrokeColor,
        );
      }
    }
  }

  void _drawDashedBridge(Canvas canvas, Offset p0, Offset p1, Paint paint) {
    final totalDist = (p1 - p0).distance;
    if (totalDist <= 1) return;
    const dashLen = 4.0;
    const gapLen = 4.0;
    final dir = (p1 - p0) / totalDist;
    var dist = 0.0;
    while (dist < totalDist) {
      final next = math.min(totalDist, dist + dashLen);
      canvas.drawLine(p0 + dir * dist, p0 + dir * next, paint);
      dist += dashLen + gapLen;
    }
  }

  @override
  bool shouldRepaint(covariant _ExerciseProgressPainter oldDelegate) {
    return oldDelegate.series != series ||
        oldDelegate.selectedPoint != selectedPoint ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.axisTextColor != axisTextColor;
  }
}
