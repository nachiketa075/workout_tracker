import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/muscle_region.dart';

/// A numbered label pinned to a muscle region on the diagram.
@immutable
class MuscleMapMarker {
  const MuscleMapMarker({required this.number, required this.region});

  final int number;
  final MuscleRegion region;
}

/// Original front and back muscle diagrams with highlighting.
///
/// [primary] regions are filled with the accent colour, [secondary] regions
/// with a lighter tint, and everything else stays neutral. Optional
/// [markers] place numbered labels that a legend can refer to.
class MuscleMap extends StatelessWidget {
  const MuscleMap({
    super.key,
    this.primary = const {},
    this.secondary = const {},
    this.markers = const [],
    this.semanticLabel,
    this.maxWidth = 420,
  });

  final Set<MuscleRegion> primary;
  final Set<MuscleRegion> secondary;
  final List<MuscleMapMarker> markers;
  final String? semanticLabel;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final fontFamily = DefaultTextStyle.of(context).style.fontFamily;
    final markerViews = _assignMarkerViews(markers);
    return Semantics(
      label: semanticLabel ?? 'Front and back muscle diagram',
      image: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = math.min(constraints.maxWidth, maxWidth);
          const gap = AppTokens.spaceMd;
          final figureWidth = (width - gap) / 2;
          final figureHeight =
              figureWidth * _BodyGeometry.height / _BodyGeometry.width;
          return Center(
            child: SizedBox(
              width: width,
              child: Row(
                children: [
                  for (final view in BodyView.values) ...[
                    if (view != BodyView.values.first)
                      const SizedBox(width: gap),
                    SizedBox(
                      width: figureWidth,
                      child: Column(
                        children: [
                          CustomPaint(
                            size: Size(figureWidth, figureHeight),
                            painter: _MuscleMapPainter(
                              view: view,
                              primary: primary,
                              secondary: secondary,
                              markers: [
                                for (var i = 0; i < markers.length; i++)
                                  if (markerViews[i] == view) markers[i],
                              ],
                              colors: _MapColors.current(),
                              fontFamily: fontFamily,
                            ),
                          ),
                          const SizedBox(height: AppTokens.spaceXs),
                          Text(
                            view == BodyView.front ? 'FRONT' : 'BACK',
                            style: AppTypography.sectionLabel,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static bool _isDrawnOn(BodyView view, MuscleRegion region) =>
      _BodyGeometry.shapesFor(view).any((s) => s.region == region);

  /// Picks the view each marker is drawn on. Regions visible on both sides
  /// go to the view holding most of the other labelled muscles, so a group's
  /// labels stay together (e.g. all back muscles on the back view).
  static List<BodyView?> _assignMarkerViews(List<MuscleMapMarker> markers) {
    var frontOnly = 0, backOnly = 0;
    for (final m in markers) {
      final front = _isDrawnOn(BodyView.front, m.region);
      final back = _isDrawnOn(BodyView.back, m.region);
      if (front && !back) frontOnly++;
      if (back && !front) backOnly++;
    }
    final dominant = backOnly > frontOnly ? BodyView.back : BodyView.front;
    final other = dominant == BodyView.front ? BodyView.back : BodyView.front;
    return [
      for (final m in markers)
        _isDrawnOn(dominant, m.region)
            ? dominant
            : (_isDrawnOn(other, m.region) ? other : null),
    ];
  }

  /// Every region drawn on at least one view.
  static Set<MuscleRegion> get drawnRegions => {
        for (final view in BodyView.values)
          for (final shape in _BodyGeometry.shapesFor(view))
            if (shape.region != null) shape.region!,
      };
}

@immutable
class _MapColors {
  const _MapColors({
    required this.body,
    required this.muscle,
    required this.seam,
    required this.primary,
    required this.secondary,
    required this.markerFill,
    required this.markerText,
  });

  factory _MapColors.current() {
    final muscle = Color.lerp(AppColors.surfaceHighlight, AppColors.textMuted, 0.28)!;
    return _MapColors(
      body: AppColors.surfaceHighlight,
      muscle: muscle,
      seam: AppColors.surface,
      primary: AppColors.primary,
      secondary: Color.lerp(muscle, AppColors.primary, 0.42)!,
      markerFill: AppColors.textPrimary,
      markerText: AppColors.surface,
    );
  }

  final Color body;
  final Color muscle;
  final Color seam;
  final Color primary;
  final Color secondary;
  final Color markerFill;
  final Color markerText;

  @override
  bool operator ==(Object other) =>
      other is _MapColors &&
      body == other.body &&
      muscle == other.muscle &&
      seam == other.seam &&
      primary == other.primary &&
      secondary == other.secondary &&
      markerFill == other.markerFill &&
      markerText == other.markerText;

  @override
  int get hashCode => Object.hash(
      body, muscle, seam, primary, secondary, markerFill, markerText);
}

class _MuscleMapPainter extends CustomPainter {
  _MuscleMapPainter({
    required this.view,
    required this.primary,
    required this.secondary,
    required this.markers,
    required this.colors,
    this.fontFamily,
  });

  final BodyView view;
  final Set<MuscleRegion> primary;
  final Set<MuscleRegion> secondary;
  final List<MuscleMapMarker> markers;
  final _MapColors colors;
  final String? fontFamily;

  Color _fillFor(MuscleRegion? region) {
    if (region != null && primary.contains(region)) return colors.primary;
    if (region != null && secondary.contains(region)) return colors.secondary;
    return colors.muscle;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _BodyGeometry.width;
    final shapes = _BodyGeometry.shapesFor(view);

    canvas.save();
    canvas.scale(scale);

    // Body silhouette.
    final bodyPaint = Paint()..color = colors.body;
    canvas.drawOval(_BodyGeometry.head, bodyPaint);
    _drawMirrored(canvas, (c) {
      for (final outline in _BodyGeometry.silhouette) {
        c.drawPath(_smoothPath(outline), bodyPaint);
      }
    });

    // Muscles, with thin seams between them.
    final seamPaint = Paint()
      ..color = colors.seam
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeJoin = StrokeJoin.round;
    _drawMirrored(canvas, (c) {
      for (final shape in shapes) {
        final path = _smoothPath(shape.points);
        c.drawPath(path, Paint()..color = _fillFor(shape.region));
        c.drawPath(path, seamPaint);
      }
    });
    canvas.restore();

    // Numbered markers, drawn at screen scale so they stay readable. A
    // marker that would overlap an earlier one moves to the same muscle on
    // the other side of the body.
    const minGap = _markerRadius * 2 + 2;
    final placed = <Offset>[];
    double clearance(Offset p) => placed.isEmpty
        ? double.infinity
        : placed.map((q) => (q - p).distance).reduce(math.min);
    for (final marker in markers) {
      final shape = shapes.firstWhere((s) => s.region == marker.region);
      final c = _centroid(shape.points);
      final near = c * scale;
      final mirrored = Offset((_BodyGeometry.width - c.dx) * scale, c.dy * scale);
      final Offset anchor;
      if (clearance(near) >= minGap) {
        anchor = near;
      } else if (clearance(mirrored) >= minGap) {
        anchor = mirrored;
      } else {
        anchor = clearance(near) >= clearance(mirrored) ? near : mirrored;
      }
      placed.add(anchor);
      _drawMarker(canvas, anchor, marker.number);
    }
  }

  static const double _markerRadius = 8.5;

  void _drawMirrored(Canvas canvas, void Function(Canvas) draw) {
    draw(canvas);
    canvas.save();
    canvas.translate(_BodyGeometry.width, 0);
    canvas.scale(-1, 1);
    draw(canvas);
    canvas.restore();
  }

  void _drawMarker(Canvas canvas, Offset center, int number) {
    const radius = _markerRadius;
    canvas.drawCircle(center, radius + 1.2, Paint()..color = colors.seam);
    canvas.drawCircle(center, radius, Paint()..color = colors.markerFill);
    final text = TextPainter(
      text: TextSpan(
        text: '$number',
        style: TextStyle(
          fontFamily: fontFamily,
          color: colors.markerText,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(
      canvas,
      center - Offset(text.width / 2, text.height / 2),
    );
  }

  static Offset _centroid(List<Offset> points) {
    var x = 0.0, y = 0.0;
    for (final p in points) {
      x += p.dx;
      y += p.dy;
    }
    return Offset(x / points.length, y / points.length);
  }

  /// Closed Catmull-Rom spline through [points], for organic outlines.
  static Path _smoothPath(List<Offset> points) {
    final n = points.length;
    final path = Path()..moveTo(points[0].dx, points[0].dy);
    for (var i = 0; i < n; i++) {
      final p0 = points[(i - 1 + n) % n];
      final p1 = points[i];
      final p2 = points[(i + 1) % n];
      final p3 = points[(i + 2) % n];
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_MuscleMapPainter old) =>
      old.view != view ||
      !setEquals(old.primary, primary) ||
      !setEquals(old.secondary, secondary) ||
      !listEquals(old.markers.map((m) => (m.number, m.region)).toList(),
          markers.map((m) => (m.number, m.region)).toList()) ||
      old.colors != colors ||
      old.fontFamily != fontFamily;
}

@immutable
class _Shape {
  const _Shape(this.region, this.points);

  /// Null for purely visual detail (e.g. shin) that is never highlighted.
  final MuscleRegion? region;
  final List<Offset> points;
}

/// Hand-authored body geometry on a 200 × 460 canvas. Only the viewer's left
/// half (x ≤ 100) is defined; the painter mirrors it for the right half.
abstract final class _BodyGeometry {
  static const double width = 200;
  static const double height = 460;

  static const Rect head = Rect.fromLTWH(83, 6, 34, 46);

  static const List<List<Offset>> silhouette = [
    // Neck + torso (left half; the mirrored half overlaps on the centre line).
    [
      Offset(100, 44), Offset(89, 46), Offset(87, 64), Offset(70, 74),
      Offset(54, 80), Offset(48, 92), Offset(51, 112), Offset(57, 132),
      Offset(61, 158), Offset(64, 186), Offset(63, 208), Offset(59, 230),
      Offset(60, 250), Offset(100, 256),
    ],
    // Arm and hand.
    [
      Offset(56, 79), Offset(44, 83), Offset(37, 95), Offset(34, 112),
      Offset(31, 136), Offset(27, 160), Offset(24, 183), Offset(19, 210),
      Offset(15, 238), Offset(12, 260), Offset(8, 274), Offset(8, 292),
      Offset(14, 301), Offset(21, 297), Offset(23, 283), Offset(26, 265),
      Offset(31, 240), Offset(37, 212), Offset(42, 188), Offset(46, 164),
      Offset(49, 141), Offset(52, 120), Offset(53, 100),
    ],
    // Leg and foot.
    [
      Offset(60, 228), Offset(57, 252), Offset(56, 278), Offset(57, 302),
      Offset(60, 322), Offset(62, 338), Offset(61, 352), Offset(62, 372),
      Offset(65, 396), Offset(68, 420), Offset(69, 436), Offset(64, 448),
      Offset(68, 456), Offset(88, 456), Offset(91, 446), Offset(89, 434),
      Offset(91, 418), Offset(94, 394), Offset(96, 370), Offset(95, 350),
      Offset(94, 336), Offset(96, 314), Offset(98, 290), Offset(99.5, 262),
      Offset(100, 248),
    ],
  ];

  static List<_Shape> shapesFor(BodyView view) =>
      view == BodyView.front ? front : back;

  // ---------------------------------------------------------------------------
  // FRONT VIEW
  // ---------------------------------------------------------------------------
  static const List<_Shape> front = [
    // Neck (sternocleidomastoid) — detail only.
    _Shape(null, [
      Offset(90, 48), Offset(94, 50), Offset(98, 70), Offset(94, 72),
      Offset(89, 62),
    ]),
    _Shape(MuscleRegion.upperTrapezius, [
      Offset(88, 58), Offset(90, 68), Offset(78, 75), Offset(60, 81),
      Offset(70, 73), Offset(82, 64),
    ]),
    _Shape(MuscleRegion.upperChest, [
      Offset(99, 78), Offset(99, 96), Offset(86, 98), Offset(70, 103),
      Offset(64, 96), Offset(67, 85), Offset(82, 79),
    ]),
    _Shape(MuscleRegion.midChest, [
      Offset(99, 97), Offset(99, 118), Offset(86, 122), Offset(72, 120),
      Offset(62, 112), Offset(66, 106), Offset(72, 103), Offset(86, 99),
    ]),
    _Shape(MuscleRegion.lowerChest, [
      Offset(99, 119), Offset(99, 133), Offset(88, 139), Offset(75, 137),
      Offset(64, 127), Offset(61, 115), Offset(72, 121), Offset(86, 123),
    ]),
    _Shape(MuscleRegion.anteriorDeltoid, [
      Offset(60, 81), Offset(66, 86), Offset(65, 98), Offset(60, 111),
      Offset(53, 121), Offset(49, 109), Offset(49, 95), Offset(53, 86),
    ]),
    _Shape(MuscleRegion.lateralDeltoid, [
      Offset(52, 85), Offset(48, 95), Offset(48, 109), Offset(52, 121),
      Offset(45, 124), Offset(38, 113), Offset(37, 99), Offset(43, 88),
    ]),
    _Shape(MuscleRegion.serratusAnterior, [
      Offset(61, 128), Offset(70, 139), Offset(68, 153), Offset(64, 160),
      Offset(60, 146),
    ]),
    _Shape(MuscleRegion.obliques, [
      Offset(64, 160), Offset(72, 156), Offset(80, 162), Offset(81, 192),
      Offset(79, 222), Offset(68, 226), Offset(64, 204), Offset(63, 180),
    ]),
    _Shape(MuscleRegion.rectusAbdominis, [
      Offset(99, 141), Offset(99, 238), Offset(91, 238), Offset(85, 214),
      Offset(83, 188), Offset(83, 160), Offset(87, 145),
    ]),
    _Shape(MuscleRegion.biceps, [
      Offset(50, 121), Offset(48, 140), Offset(44, 162), Offset(40, 179),
      Offset(34, 177), Offset(35, 156), Offset(39, 134), Offset(44, 123),
    ]),
    _Shape(MuscleRegion.brachialis, [
      Offset(33, 152), Offset(36, 160), Offset(35, 178), Offset(29, 183),
      Offset(29, 168),
    ]),
    _Shape(MuscleRegion.brachioradialis, [
      Offset(29, 184), Offset(37, 186), Offset(33, 207), Offset(25, 226),
      Offset(21, 208),
    ]),
    _Shape(MuscleRegion.forearmFlexors, [
      Offset(39, 186), Offset(44, 190), Offset(38, 216), Offset(30, 252),
      Offset(24, 256), Offset(27, 228), Offset(34, 206),
    ]),
    _Shape(MuscleRegion.tensorFasciaeLatae, [
      Offset(61, 230), Offset(69, 233), Offset(69, 250), Offset(64, 268),
      Offset(58, 258), Offset(58, 242),
    ]),
    _Shape(MuscleRegion.hipFlexors, [
      Offset(72, 234), Offset(85, 241), Offset(89, 254), Offset(82, 262),
      Offset(72, 252),
    ]),
    _Shape(MuscleRegion.vastusLateralis, [
      Offset(60, 258), Offset(69, 254), Offset(73, 282), Offset(75, 312),
      Offset(71, 330), Offset(63, 322), Offset(58, 300), Offset(57, 278),
    ]),
    _Shape(MuscleRegion.rectusFemoris, [
      Offset(75, 257), Offset(83, 260), Offset(87, 284), Offset(85, 310),
      Offset(80, 326), Offset(75, 312), Offset(73, 284),
    ]),
    _Shape(MuscleRegion.adductors, [
      Offset(88, 252), Offset(99.5, 256), Offset(98.5, 278), Offset(95, 298),
      Offset(89, 290), Offset(87, 268),
    ]),
    _Shape(MuscleRegion.vastusMedialis, [
      Offset(89, 292), Offset(95, 302), Offset(95, 320), Offset(89, 334),
      Offset(81, 330), Offset(86, 312),
    ]),
    // Knee cap — detail only.
    _Shape(null, [
      Offset(74, 332), Offset(86, 334), Offset(85, 346), Offset(76, 346),
    ]),
    _Shape(MuscleRegion.gastrocnemius, [
      Offset(90, 350), Offset(95, 362), Offset(94, 385), Offset(90, 396),
      Offset(87, 374),
    ]),
    // Shin (tibialis anterior) — detail only.
    _Shape(null, [
      Offset(70, 350), Offset(80, 350), Offset(79, 380), Offset(76, 418),
      Offset(71, 414), Offset(70, 384),
    ]),
    _Shape(MuscleRegion.soleus, [
      Offset(63, 356), Offset(68, 350), Offset(69, 384), Offset(69, 412),
      Offset(66, 404), Offset(63, 380),
    ]),
  ];

  // ---------------------------------------------------------------------------
  // BACK VIEW
  // ---------------------------------------------------------------------------
  static const List<_Shape> back = [
    _Shape(MuscleRegion.upperTrapezius, [
      Offset(89, 50), Offset(99, 54), Offset(99, 90), Offset(86, 86),
      Offset(70, 81), Offset(58, 81), Offset(74, 72), Offset(87, 62),
    ]),
    _Shape(MuscleRegion.levatorScapulae, [
      Offset(85, 50), Offset(89, 52), Offset(86, 66), Offset(80, 74),
      Offset(78, 68),
    ]),
    _Shape(MuscleRegion.middleTrapezius, [
      Offset(99, 90), Offset(99, 104), Offset(90, 100), Offset(78, 96),
      Offset(66, 90), Offset(70, 83), Offset(86, 87),
    ]),
    _Shape(MuscleRegion.lowerTrapezius, [
      Offset(99, 126), Offset(99, 168), Offset(94, 152), Offset(89, 132),
      Offset(92, 124),
    ]),
    _Shape(MuscleRegion.rhomboids, [
      Offset(98, 104), Offset(98, 126), Offset(90, 124), Offset(84, 108),
      Offset(88, 101),
    ]),
    _Shape(MuscleRegion.supraspinatus, [
      Offset(63, 89), Offset(74, 89), Offset(84, 95), Offset(83, 101),
      Offset(66, 99),
    ]),
    _Shape(MuscleRegion.infraspinatus, [
      Offset(66, 100), Offset(82, 102), Offset(84, 108), Offset(82, 120),
      Offset(72, 124), Offset(64, 112),
    ]),
    _Shape(MuscleRegion.teresMajor, [
      Offset(63, 116), Offset(72, 125), Offset(69, 134), Offset(61, 129),
    ]),
    _Shape(MuscleRegion.posteriorDeltoid, [
      Offset(58, 82), Offset(65, 90), Offset(63, 104), Offset(56, 117),
      Offset(51, 123), Offset(48, 108), Offset(49, 94), Offset(52, 86),
    ]),
    _Shape(MuscleRegion.lateralDeltoid, [
      Offset(52, 85), Offset(48, 95), Offset(47, 109), Offset(50, 123),
      Offset(44, 125), Offset(38, 113), Offset(37, 99), Offset(43, 88),
    ]),
    _Shape(MuscleRegion.latissimusDorsi, [
      Offset(62, 130), Offset(72, 134), Offset(86, 150), Offset(94, 170),
      Offset(98, 192), Offset(98, 206), Offset(86, 212), Offset(73, 206),
      Offset(66, 186), Offset(62, 160), Offset(58, 142),
    ]),
    _Shape(MuscleRegion.erectorSpinae, [
      Offset(98.5, 160), Offset(98.5, 238), Offset(90, 238), Offset(87, 212),
      Offset(88, 182), Offset(92, 166),
    ]),
    _Shape(MuscleRegion.tricepsLateralHead, [
      Offset(38, 108), Offset(44, 120), Offset(42, 148), Offset(37, 166),
      Offset(32, 150), Offset(33, 124),
    ]),
    _Shape(MuscleRegion.tricepsLongHead, [
      Offset(51, 125), Offset(48, 146), Offset(45, 166), Offset(40, 168),
      Offset(43, 146), Offset(46, 127),
    ]),
    _Shape(MuscleRegion.tricepsMedialHead, [
      Offset(38, 168), Offset(45, 168), Offset(43, 182), Offset(33, 183),
      Offset(33, 174),
    ]),
    _Shape(MuscleRegion.anconeus, [
      Offset(31, 185), Offset(41, 186), Offset(37, 199), Offset(30, 196),
    ]),
    _Shape(MuscleRegion.forearmExtensors, [
      Offset(28, 189), Offset(42, 190), Offset(37, 214), Offset(29, 252),
      Offset(23, 255), Offset(23, 226),
    ]),
    _Shape(MuscleRegion.gluteusMedius, [
      Offset(61, 222), Offset(82, 215), Offset(92, 225), Offset(79, 236),
      Offset(64, 244), Offset(59, 234),
    ]),
    _Shape(MuscleRegion.gluteusMaximus, [
      Offset(99, 228), Offset(99, 266), Offset(87, 277), Offset(71, 275),
      Offset(60, 262), Offset(62, 245), Offset(79, 237), Offset(92, 226),
    ]),
    _Shape(MuscleRegion.bicepsFemoris, [
      Offset(61, 278), Offset(78, 281), Offset(80, 305), Offset(78, 330),
      Offset(70, 334), Offset(63, 312), Offset(58, 292),
    ]),
    _Shape(MuscleRegion.semitendinosus, [
      Offset(80, 281), Offset(94, 279), Offset(95, 304), Offset(90, 330),
      Offset(82, 334), Offset(80, 306),
    ]),
    _Shape(MuscleRegion.adductors, [
      Offset(95, 268), Offset(99.5, 268), Offset(98, 292), Offset(95.5, 300),
      Offset(94, 280),
    ]),
    _Shape(MuscleRegion.gastrocnemius, [
      Offset(64, 342), Offset(78, 344), Offset(79, 370), Offset(73, 394),
      Offset(66, 384), Offset(62, 360),
    ]),
    _Shape(MuscleRegion.gastrocnemius, [
      Offset(80, 344), Offset(94, 342), Offset(96, 362), Offset(92, 394),
      Offset(84, 398), Offset(80, 372),
    ]),
    _Shape(MuscleRegion.soleus, [
      Offset(65, 388), Offset(73, 398), Offset(76, 424), Offset(70, 424),
      Offset(66, 406),
    ]),
    _Shape(MuscleRegion.soleus, [
      Offset(84, 402), Offset(92, 398), Offset(91, 424), Offset(85, 426),
    ]),
  ];
}
