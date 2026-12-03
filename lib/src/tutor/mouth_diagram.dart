import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'pronunciation_data.dart';

/// A side view of the head cut down the middle, facing left, showing where a
/// sound is made: the tongue, lips, jaw and soft palate move into place, a
/// ring marks the spot, and a moving line traces the air.
class MouthDiagram extends StatefulWidget {
  const MouthDiagram({super.key, required this.sound, this.playing = false});

  final Articulation sound;

  /// While the sample plays the vocal folds hum (when voiced) and the air
  /// moves faster.
  final bool playing;

  @override
  State<MouthDiagram> createState() => _MouthDiagramState();
}

class _MouthDiagramState extends State<MouthDiagram>
    with TickerProviderStateMixin {
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  late final AnimationController _flow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );
  late MouthPose _from = MouthPose.of(widget.sound);
  late MouthPose _to = _from;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The air keeps moving unless the system asks for less motion.
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _flow.stop();
      _flow.value = 0.3;
    } else if (!_flow.isAnimating) {
      _flow.repeat();
    }
  }

  @override
  void didUpdateWidget(MouthDiagram old) {
    super.didUpdateWidget(old);
    if (old.sound != widget.sound) {
      _from = MouthPose.lerp(
        _from,
        _to,
        Curves.easeInOut.transform(_move.value),
      );
      _to = MouthPose.of(widget.sound);
      _move.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _move.dispose();
    _flow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      image: true,
      label:
          'Diagram of the mouth: ${widget.sound.summary}, made with '
          '${widget.sound.place.parts}.',
      child: AspectRatio(
        aspectRatio: MouthPainter.size.width / MouthPainter.size.height,
        child: AnimatedBuilder(
          animation: Listenable.merge([_move, _flow]),
          builder: (context, _) => CustomPaint(
            painter: MouthPainter(
              pose: MouthPose.lerp(
                _from,
                _to,
                Curves.easeInOut.transform(_move.value),
              ),
              sound: widget.sound,
              settled: _move.value >= 1 || !_move.isAnimating,
              phase: _flow.value,
              playing: widget.playing,
              colors: MouthColors.of(theme),
              labelStyle: theme.textTheme.labelSmall!,
            ),
          ),
        ),
      ),
    );
  }
}

/// The moving parts, in the painter's 280 × 260 drawing space.
@immutable
class MouthPose {
  /// The tongue's upper surface from tip to root: six points.
  final List<Offset> tongue;

  /// How far the jaw is dropped, 0 (nearly closed) to 1 (wide open).
  final double jaw;

  /// 1 when the lips are pressed together.
  final double lipsClosed;

  /// 1 when the lower lip is tucked up under the upper teeth.
  final double lipToTeeth;

  /// 1 when the lips are pushed out and rounded.
  final double rounded;

  /// 1 when the soft palate hangs down and opens the way to the nose.
  final double velumDown;

  const MouthPose({
    required this.tongue,
    this.jaw = 0.1,
    this.lipsClosed = 0,
    this.lipToTeeth = 0,
    this.rounded = 0,
    this.velumDown = 0,
  });

  static const _rest = [
    Offset(70, 128),
    Offset(82, 117),
    Offset(102, 109),
    Offset(125, 107),
    Offset(148, 115),
    Offset(160, 144),
  ];

  factory MouthPose.of(Articulation a) {
    final gap = switch (a.manner) {
      Manner.fricative => 3.0,
      Manner.approximant => 7.0,
      _ => 0.0,
    };
    var tongue = List.of(_rest);
    var jaw = 0.1, lipsClosed = 0.0, lipToTeeth = 0.0;
    void set(int i, double x, double y) => tongue[i] = Offset(x, y);
    switch (a.place) {
      case Place.bilabial:
        lipsClosed = gap == 0 ? 1 : 0.8;
      case Place.labiodental:
        lipToTeeth = 1;
      case Place.dental:
        set(0, 66, 121 + gap * .3);
        set(1, 76, 113 + gap);
      case Place.alveolar:
        set(0, 75, 103 + gap);
        set(1, 85, 106 + gap);
        set(2, 102, 110);
      case Place.postalveolar:
        set(0, 77, 110);
        set(1, 87, 99 + gap);
        set(2, 103, 103);
      case Place.palatal:
        set(0, 72, 126);
        set(1, 83, 113);
        set(2, 102, 92 + gap);
        set(3, 124, 95);
        set(4, 146, 112);
      case Place.velar:
        set(1, 84, 118);
        set(2, 104, 109);
        set(3, 124, 100);
        set(4, 140, 94 + gap);
        set(5, 158, 140);
      case Place.uvular:
        set(3, 128, 104);
        set(4, 156, 103 + gap);
        set(5, 166, 140);
      case Place.pharyngeal:
        set(3, 126, 110);
        set(4, 152, 122);
        set(5, 179 - gap, 148);
      case Place.glottal:
        break;
      case Place.vowel:
        jaw = 0.05 + (1 - a.high) * 0.95;
        final cx = 150 - a.front * 50;
        final top = lerpDouble(122, 96, a.high)!;
        tongue = [
          for (final (i, p) in _rest.indexed)
            if (i == 5)
              Offset(158 + (1 - a.front) * 8, p.dy)
            else
              Offset(
                p.dx,
                p.dy +
                    (top - 107) *
                        math.exp(-math.pow((p.dx - cx) / 26, 2).toDouble()),
              ),
        ];
        // The jaw carries the front of the tongue down with it.
        tongue = [
          for (final p in tongue)
            p.translate(0, jaw * 10 * (1 - ((p.dx - 70) / 110).clamp(0, 1))),
        ];
    }
    if (a.emphatic) {
      set(5, 171, 150);
      set(4, 150, 121);
    }
    return MouthPose(
      tongue: tongue,
      jaw: jaw,
      lipsClosed: lipsClosed,
      lipToTeeth: lipToTeeth,
      rounded: a.rounded ? 1 : 0,
      velumDown: a.manner == Manner.nasal ? 1 : 0,
    );
  }

  static MouthPose lerp(MouthPose a, MouthPose b, double t) => MouthPose(
    tongue: [
      for (var i = 0; i < a.tongue.length; i++)
        Offset.lerp(a.tongue[i], b.tongue[i], t)!,
    ],
    jaw: lerpDouble(a.jaw, b.jaw, t)!,
    lipsClosed: lerpDouble(a.lipsClosed, b.lipsClosed, t)!,
    lipToTeeth: lerpDouble(a.lipToTeeth, b.lipToTeeth, t)!,
    rounded: lerpDouble(a.rounded, b.rounded, t)!,
    velumDown: lerpDouble(a.velumDown, b.velumDown, t)!,
  );
}

/// The diagram's palette, from the app theme so it reads in light and dark.
class MouthColors {
  final Color skin, skinEdge, air, tongue, lip, teeth, marker, flow, text;
  final Color muted;

  const MouthColors({
    required this.skin,
    required this.skinEdge,
    required this.air,
    required this.tongue,
    required this.lip,
    required this.teeth,
    required this.marker,
    required this.flow,
    required this.text,
    required this.muted,
  });

  factory MouthColors.of(ThemeData theme) {
    final dark = theme.brightness == Brightness.dark;
    final cs = theme.colorScheme;
    return MouthColors(
      skin: dark ? const Color(0xFF5A4640) : const Color(0xFFF3D9C9),
      skinEdge: dark ? const Color(0xFFB59487) : const Color(0xFF9C6B57),
      air: cs.surface,
      tongue: dark ? const Color(0xFFB45A64) : const Color(0xFFE48A93),
      lip: dark ? const Color(0xFF9A4F55) : const Color(0xFFD9727C),
      teeth: dark ? const Color(0xFFE8E4DA) : Colors.white,
      marker: cs.primary,
      flow: dark ? const Color(0xFF7FC4F0) : const Color(0xFF1F78B4),
      text: cs.onSurface,
      muted: cs.onSurfaceVariant,
    );
  }
}

class MouthPainter extends CustomPainter {
  MouthPainter({
    required this.pose,
    required this.sound,
    required this.settled,
    required this.phase,
    required this.playing,
    required this.colors,
    required this.labelStyle,
  });

  static const size = Size(280, 260);

  final MouthPose pose;
  final Articulation sound;
  final bool settled;
  final double phase;
  final bool playing;
  final MouthColors colors;
  final TextStyle labelStyle;

  /// Where each place's ring is drawn.
  static const placePoint = {
    Place.bilabial: Offset(46, 119),
    Place.labiodental: Offset(60, 120),
    Place.dental: Offset(64, 116),
    Place.alveolar: Offset(76, 100),
    Place.postalveolar: Offset(88, 96),
    Place.palatal: Offset(104, 89),
    Place.velar: Offset(141, 92),
    Place.uvular: Offset(158, 101),
    Place.pharyngeal: Offset(178, 148),
    Place.glottal: Offset(172, 222),
  };

  // The back wall of the throat.
  static const _wall = 183.0;

  double get _jawDrop => pose.jaw * 16;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final scale = math.min(
      canvasSize.width / size.width,
      canvasSize.height / size.height,
    );
    canvas.save();
    canvas.translate(
      (canvasSize.width - size.width * scale) / 2,
      (canvasSize.height - size.height * scale) / 2,
    );
    canvas.scale(scale);
    canvas.clipRect(Offset.zero & size);

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round
      ..color = colors.skinEdge;
    final skin = Paint()..color = colors.skin;

    _head(canvas, skin, edge);
    _cavities(canvas, edge);
    _velum(canvas, skin, edge);
    _tongue(canvas, edge);
    _teeth(canvas, edge);
    _lips(canvas, edge);
    _larynx(canvas, edge);
    _airflow(canvas);
    _labels(canvas);
    _marker(canvas);
    canvas.restore();
  }

  Offset _jawed(Offset p) => p.translate(0, _jawDrop);

  void _head(Canvas canvas, Paint skin, Paint edge) {
    final d = _jawDrop;
    final head = Path()
      ..moveTo(92, 0)
      ..cubicTo(78, 18, 70, 34, 72, 50) // forehead to brow
      ..cubicTo(64, 62, 46, 80, 36, 92) // nose ridge
      ..cubicTo(32, 97, 38, 101, 50, 100) // nose tip to base
      ..lineTo(52, 104)
      ..lineTo(52, 132 + d)
      ..cubicTo(54, 152 + d, 52, 168 + d, 62, 176 + d) // chin
      ..cubicTo(80, 186 + d * .6, 110, 186, 132, 192) // under the jaw
      ..cubicTo(140, 200, 142, 230, 140, 260) // front of the neck
      ..lineTo(280, 260)
      ..lineTo(280, 0)
      ..close();
    canvas.drawPath(head, skin);
    canvas.drawPath(
      Path()
        ..moveTo(92, 0)
        ..cubicTo(78, 18, 70, 34, 72, 50)
        ..cubicTo(64, 62, 46, 80, 36, 92)
        ..cubicTo(32, 97, 38, 101, 50, 100)
        ..moveTo(52, 150 + d)
        ..cubicTo(54, 160 + d, 54, 170 + d, 62, 176 + d)
        ..cubicTo(80, 186 + d * .6, 110, 186, 132, 192)
        ..cubicTo(140, 200, 142, 230, 140, 260),
      edge,
    );
    // The spine behind the throat, so the cut reads as a section.
    final spine = Paint()..color = colors.skinEdge.withValues(alpha: 0.18);
    for (var y = 64.0; y < 260; y += 30) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(_wall + 14, y, 30, 24),
          const Radius.circular(5),
        ),
        spine,
      );
    }
  }

  /// The air spaces: nose, mouth, throat and windpipe.
  void _cavities(Canvas canvas, Paint edge) {
    final air = Paint()..color = colors.air;
    final d = _jawDrop;
    final nose = Path()
      ..moveTo(44, 96)
      ..cubicTo(52, 80, 62, 62, 84, 56)
      ..cubicTo(110, 50, 150, 56, _wall, 66)
      ..lineTo(_wall, 84)
      ..lineTo(134, 82)
      ..cubicTo(110, 80, 90, 84, 72, 90)
      ..cubicTo(62, 93, 54, 97, 50, 100)
      ..close();
    canvas.drawPath(nose, air);
    canvas.drawPath(nose, edge);

    // The roof of the mouth: behind the teeth, the ridge, the hard palate.
    final mouth = Path()
      ..moveTo(52, 118)
      ..lineTo(66, 110)
      ..cubicTo(68, 104, 70, 100, 76, 98)
      ..cubicTo(84, 94, 96, 89, 112, 88)
      ..cubicTo(124, 88, 132, 89, 136, 90)
      ..lineTo(_wall, 84)
      ..lineTo(_wall, 228)
      ..cubicTo(_wall - 2, 240, _wall - 3, 250, _wall - 3, 260)
      ..lineTo(158, 260)
      ..cubicTo(158, 248, 160, 236, 158, 222)
      ..cubicTo(156, 208, 160, 196, 162, 188) // epiglottis
      ..cubicTo(150, 178, 120, 166, 96, 160 + d * .5)
      ..cubicTo(80, 155 + d, 70, 146 + d, 66, 136 + d)
      ..lineTo(52, 132 + d)
      ..close();
    canvas.drawPath(mouth, air);
    canvas.drawPath(
      Path()
        ..moveTo(66, 110)
        ..cubicTo(68, 104, 70, 100, 76, 98)
        ..cubicTo(84, 94, 96, 89, 112, 88)
        ..cubicTo(124, 88, 132, 89, 136, 90)
        ..moveTo(_wall, 66)
        ..lineTo(_wall, 228)
        ..cubicTo(_wall - 2, 240, _wall - 3, 250, _wall - 3, 260)
        ..moveTo(158, 260)
        ..cubicTo(158, 248, 160, 236, 158, 222),
      edge,
    );
  }

  /// The soft palate and uvula: raised against the throat, or lowered to
  /// open the nose.
  void _velum(Canvas canvas, Paint skin, Paint edge) {
    final t = pose.velumDown;
    final tip = Offset.lerp(
      const Offset(_wall - 1, 90),
      const Offset(158, 122),
      t,
    )!;
    final top = Offset.lerp(const Offset(160, 80), const Offset(152, 92), t)!;
    final under = Offset.lerp(
      const Offset(160, 96),
      const Offset(144, 108),
      t,
    )!;
    final velum = Path()
      ..moveTo(134, 82)
      ..quadraticBezierTo(top.dx, top.dy, tip.dx, tip.dy)
      ..quadraticBezierTo(under.dx, under.dy, 136, 90)
      ..close();
    canvas.drawPath(velum, skin);
    canvas.drawPath(velum, edge);
  }

  void _tongue(Canvas canvas, Paint edge) {
    final d = _jawDrop;
    final p = pose.tongue;
    final path = Path()..moveTo(p[0].dx, p[0].dy);
    // A smooth curve through the six points of the upper surface.
    for (var i = 0; i < p.length - 1; i++) {
      final p0 = i == 0 ? p[0] : p[i - 1];
      final p1 = p[i], p2 = p[i + 1];
      final p3 = i + 2 < p.length ? p[i + 2] : p[i + 1];
      path.cubicTo(
        p1.dx + (p2.dx - p0.dx) / 6,
        p1.dy + (p2.dy - p0.dy) / 6,
        p2.dx - (p3.dx - p1.dx) / 6,
        p2.dy - (p3.dy - p1.dy) / 6,
        p2.dx,
        p2.dy,
      );
    }
    final root = p.last;
    path
      ..cubicTo(root.dx + 2, root.dy + 16, 164, 176, 162, 188)
      ..cubicTo(150, 178, 120, 166, 96, 160 + d * .5)
      ..cubicTo(80, 155 + d, 70, 146 + d, 66, 136 + d)
      ..quadraticBezierTo(p[0].dx - 4, p[0].dy + 4, p[0].dx, p[0].dy)
      ..close();
    canvas.drawPath(path, Paint()..color = colors.tongue);
    canvas.drawPath(path, edge);
  }

  void _teeth(Canvas canvas, Paint edge) {
    final white = Paint()..color = colors.teeth;
    final upper = Path()
      ..moveTo(58, 100)
      ..lineTo(66, 104)
      ..lineTo(66, 110)
      ..lineTo(62, 121)
      ..lineTo(58, 120)
      ..close();
    final lower = Path()
      ..addPolygon([
        _jawed(const Offset(60, 136)),
        _jawed(const Offset(66, 136)),
        _jawed(const Offset(66, 128)),
        _jawed(const Offset(63, 121)),
        _jawed(const Offset(60, 122)),
      ], true);
    for (final t in [upper, lower]) {
      canvas.drawPath(t, white);
      canvas.drawPath(t, edge);
    }
  }

  void _lips(Canvas canvas, Paint edge) {
    final fill = Paint()..color = colors.lip;
    final skin = Paint()..color = colors.skin;
    // Rounded lips push forward.
    final r = pose.rounded * 8;
    // The upper lip drops a little to meet a closing lower lip.
    final meet = 119.0 + _jawDrop * 0.2;
    final upperBottom = lerpDouble(116, meet, pose.lipsClosed)! + r * .2;
    final upper = Path()
      ..moveTo(50, 100)
      ..cubicTo(47 - r * .5, 104, 41 - r, 106, 40 - r, 111)
      ..cubicTo(39 - r, 114, 41 - r, upperBottom, 45 - r, upperBottom)
      ..lineTo(58, upperBottom)
      ..lineTo(58, 102)
      ..close();
    // The lower lip: dropped with the jaw, closed onto the upper lip, or
    // tucked up and back under the upper teeth.
    final open = 122 + _jawDrop;
    var top = lerpDouble(open, meet, pose.lipsClosed)! - r * .2;
    top = lerpDouble(top, 121, pose.lipToTeeth)!;
    final back = pose.lipToTeeth * 9;
    final front = 42 - r + back;
    final chin = 140 + _jawDrop;
    final lower = Path()
      ..moveTo(front + 3, top)
      ..lineTo(59 + back * .3, top)
      ..lineTo(58, top + 12)
      ..lineTo(53, chin)
      ..cubicTo(48, chin - 2, front - 2, top + 12, front - 1, top + 5)
      ..quadraticBezierTo(front - 1, top, front + 3, top)
      ..close();
    // Skin joining the lower lip to the chin, which drops with the jaw.
    canvas.drawPath(
      Path()
        ..moveTo(53, chin - 4)
        ..lineTo(66, chin - 4)
        ..lineTo(66, 152 + _jawDrop)
        ..lineTo(52, 152 + _jawDrop)
        ..close(),
      skin,
    );
    for (final l in [upper, lower]) {
      canvas.drawPath(l, fill);
      canvas.drawPath(l, edge);
    }
    canvas.drawPath(
      Path()
        ..moveTo(53, chin)
        ..cubicTo(51, chin + 4, 50, 148 + _jawDrop, 52, 152 + _jawDrop),
      edge,
    );
  }

  /// The vocal folds: drawn apart when voiceless, together and humming when
  /// voiced.
  void _larynx(Canvas canvas, Paint edge) {
    const y = 222.0;
    final folds = Paint()..color = colors.skinEdge;
    final closed = sound.voiced || sound.place == Place.glottal;
    final reach = closed ? 11.5 : 7.0;
    canvas.drawPath(
      Path()
        ..moveTo(158, y - 4)
        ..lineTo(158 + reach, y)
        ..lineTo(158, y + 4)
        ..close(),
      folds,
    );
    canvas.drawPath(
      Path()
        ..moveTo(_wall, y - 4)
        ..lineTo(_wall - reach, y)
        ..lineTo(_wall, y + 4)
        ..close(),
      folds,
    );
    if (sound.voiced && settled) {
      // Little sound waves beside the humming folds.
      final wave = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = colors.marker.withValues(alpha: playing ? 0.9 : 0.5);
      final pulse = (phase * (playing ? 8 : 3)) % 1;
      for (var i = 0; i < 2; i++) {
        final rr = 6.0 + (pulse + i * .5) % 1 * 10;
        canvas.drawArc(
          Rect.fromCircle(center: const Offset(_wall + 2, y), radius: rr),
          -0.7,
          1.4,
          false,
          wave..color = wave.color.withValues(alpha: (1 - rr / 16) * .9),
        );
      }
    }
  }

  /// The path the air takes, and where it is stopped.
  List<Offset> _airPath() {
    final nasal = sound.manner == Manner.nasal;
    final mouthOut = [
      const Offset(162, 150),
      const Offset(160, 125),
      Offset(140, _tongueTopAt(140) - 5),
      Offset(112, _tongueTopAt(112) - 6),
      Offset(86, _tongueTopAt(86) - 5),
      Offset(68, _tongueTopAt(68) - 4),
      Offset(48, 120 + _jawDrop * .5),
      Offset(20, 120 + _jawDrop * .5),
    ];
    final throat = [const Offset(170, 260), const Offset(170, 200)];
    if (nasal) {
      return [
        ...throat,
        const Offset(170, 150),
        const Offset(166, 110),
        const Offset(160, 76),
        const Offset(120, 68),
        const Offset(80, 74),
        const Offset(52, 92),
        const Offset(28, 104),
      ];
    }
    return [...throat, ...mouthOut];
  }

  double _tongueTopAt(double x) {
    final p = pose.tongue;
    for (var i = 0; i < p.length - 1; i++) {
      final a = p[i], b = p[i + 1];
      if ((x >= a.dx && x <= b.dx) || (x <= a.dx && x >= b.dx)) {
        final t = b.dx == a.dx ? 0.0 : (x - a.dx) / (b.dx - a.dx);
        return lerpDouble(a.dy, b.dy, t)!;
      }
    }
    return x < p.first.dx ? p.first.dy : p.last.dy;
  }

  void _airflow(Canvas canvas) {
    if (!settled) return;
    var pts = _airPath();
    final stop =
        sound.manner == Manner.stop || sound.manner == Manner.affricate;
    // A stop shuts the air off: the line ends at the closure.
    if (stop && sound.place != Place.vowel) {
      final at = placePoint[sound.place]!;
      var best = 0;
      for (var i = 0; i < pts.length; i++) {
        if ((pts[i] - at).distance < (pts[best] - at).distance) best = i;
      }
      pts = [
        ...pts.take(best),
        at.translate(sound.place == Place.glottal ? 0 : 4, 2),
      ];
    }
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length - 1; i++) {
      final mid = Offset.lerp(pts[i], pts[i + 1], 0.5)!;
      path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(pts.last.dx, pts.last.dy);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = colors.flow.withValues(alpha: 0.85);
    // Dashes that run along the path.
    const dash = 5.0, space = 5.0;
    for (final metric in path.computeMetrics()) {
      var d = -(phase * (playing ? 4 : 1) % 1) * (dash + space) * 4;
      while (d < metric.length) {
        final s = d.clamp(0.0, metric.length),
            e = (d + dash).clamp(0.0, metric.length);
        if (e > s) canvas.drawPath(metric.extractPath(s, e), paint);
        d += dash + space;
      }
      if (!stop) {
        final end = metric.getTangentForOffset(metric.length)!;
        _arrowHead(canvas, end.position, end.vector, paint);
      }
    }
  }

  void _arrowHead(Canvas canvas, Offset at, Offset dir, Paint paint) {
    final a = math.atan2(dir.dy, dir.dx);
    Offset arm(double turn) =>
        at - Offset(math.cos(a + turn), math.sin(a + turn)) * 6;
    canvas.drawPath(
      Path()
        ..moveTo(arm(0.5).dx, arm(0.5).dy)
        ..lineTo(at.dx, at.dy)
        ..lineTo(arm(-0.5).dx, arm(-0.5).dy),
      paint,
    );
  }

  void _marker(Canvas canvas) {
    if (sound.place == Place.vowel) return;
    final at = placePoint[sound.place]!;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = colors.marker;
    canvas.drawCircle(at, 7, ring);
    if (settled) {
      final pulse = phase * 2 % 1;
      canvas.drawCircle(
        at,
        7 + pulse * 8,
        ring
          ..strokeWidth = 1.5
          ..color = colors.marker.withValues(alpha: (1 - pulse) * .6),
      );
    }
    if (sound.emphatic) {
      // The second, throat constriction of an emphatic.
      canvas.drawCircle(
        placePoint[Place.pharyngeal]!,
        6,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = colors.marker.withValues(alpha: .7),
      );
    }
  }

  void _labels(Canvas canvas) {
    final active = sound.place;
    void label(String text, Offset at, Offset to, {bool on = false}) {
      final style = labelStyle.copyWith(
        color: on ? colors.marker : colors.muted,
        fontWeight: on ? FontWeight.w700 : FontWeight.w400,
        fontSize: 9,
      );
      final tp = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      final rightSide = at.dx > to.dx;
      final box = Offset(
        rightSide ? at.dx : at.dx - tp.width,
        at.dy - tp.height / 2,
      );
      canvas.drawLine(
        Offset(rightSide ? at.dx - 2 : at.dx + 2, at.dy),
        to,
        Paint()
          ..strokeWidth = on ? 1 : .6
          ..color = (on ? colors.marker : colors.muted).withValues(alpha: .6),
      );
      tp.paint(canvas, box);
    }

    final ridge = {Place.alveolar, Place.postalveolar}.contains(active);
    label(
      'Nasal cavity',
      const Offset(128, 22),
      const Offset(122, 62),
      on: sound.manner == Manner.nasal,
    );
    label(
      'Lips',
      const Offset(30, 162),
      Offset(44, 130 + _jawDrop),
      on: active == Place.bilabial || active == Place.labiodental,
    );
    label(
      'Teeth',
      const Offset(30, 178),
      Offset(62, 128 + _jawDrop),
      on: active == Place.dental || active == Place.labiodental,
    );
    label('Ridge', const Offset(44, 52), const Offset(72, 99), on: ridge);
    label(
      'Hard palate',
      const Offset(84, 22),
      const Offset(104, 88),
      on: active == Place.palatal,
    );
    label(
      'Soft palate',
      const Offset(222, 52),
      const Offset(150, 86),
      on: active == Place.velar || sound.manner == Manner.nasal,
    );
    label(
      'Uvula',
      const Offset(222, 104),
      Offset.lerp(
        const Offset(_wall - 4, 92),
        const Offset(158, 120),
        pose.velumDown,
      )!,
      on: active == Place.uvular,
    );
    label('Tongue', const Offset(70, 206), const Offset(110, 140));
    label(
      'Throat',
      const Offset(222, 150),
      const Offset(_wall, 150),
      on: active == Place.pharyngeal || sound.emphatic,
    );
    label(
      'Vocal folds',
      const Offset(222, 222),
      const Offset(_wall, 222),
      on: active == Place.glottal,
    );
  }

  @override
  bool shouldRepaint(MouthPainter old) =>
      old.pose != pose ||
      old.sound != sound ||
      old.phase != phase ||
      old.settled != settled ||
      old.playing != playing;
}
