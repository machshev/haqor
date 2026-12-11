// The temples' cells of the texture atlas: stone and paving, the
// carved gold of Solomon's house, its windows, bronze doors, and the marble,
// gold plates, golden vine, curtain, coffered roofs and warning inscription
// of Herod's. Painted once, with the rest, by textures.dart.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'scene.dart';

ui.Paint _fill(ui.Color c) => ui.Paint()..color = c;
ui.Paint _line(ui.Color c, double w) => ui.Paint()
  ..color = c
  ..strokeWidth = w
  ..style = ui.PaintingStyle.stroke;

const _full = ui.Rect.fromLTWH(0, 0, 256, 256);

const _goldHi = ui.Color(0xFFF8E2A0);
const _goldMid = ui.Color(0xFFD9AA45);
const _goldLo = ui.Color(0xFF8A5E1C);

void _speckle(ui.Canvas c, int seed, ui.Color color, int n, double size) {
  final rnd = math.Random(seed);
  final p = _fill(color);
  for (var i = 0; i < n; i++) {
    c.drawCircle(
      ui.Offset(rnd.nextDouble() * 256, rnd.nextDouble() * 256),
      rnd.nextDouble() * size,
      p,
    );
  }
}

/// Paints [tex], one of the temples' cells.
void paintTempleCell(ui.Canvas c, Tex tex) {
  switch (tex) {
    case Tex.ashlar:
      _ashlar(c);
    case Tex.herodian:
      _herodian(c);
    case Tex.paving:
      _paving(c);
    case Tex.goldCarved:
      _goldCarved(c);
    case Tex.goldPlanks:
      c.drawRect(_full, _fill(_goldMid));
      for (var x = 0.0; x < 256; x += 32) {
        c.drawRect(
          ui.Rect.fromLTWH(x + 2, 0, 28, 256),
          _fill(const ui.Color(0x22FFF4C8)),
        );
        c.drawLine(
          ui.Offset(x, 0),
          ui.Offset(x, 256),
          _line(const ui.Color(0x66704A14), 2.5),
        );
      }
      _speckle(c, 61, const ui.Color(0x14FFFFFF), 120, 2);
    case Tex.lattice:
      // Windows of fixed lattices (1 Kings 6:4): dark, with bars.
      c.drawRect(_full, _fill(const ui.Color(0xFF15110D)));
      final bar = _line(const ui.Color(0xFF8E7A5E), 14);
      for (var x = 32.0; x < 256; x += 64) {
        c.drawLine(ui.Offset(x, 0), ui.Offset(x, 256), bar);
      }
      for (var y = 32.0; y < 256; y += 64) {
        c.drawLine(ui.Offset(0, y), ui.Offset(256, y), bar);
      }
    case Tex.bronzeDoor:
      // Doors overlaid with bronze (2 Chronicles 4:9): panels and studs.
      c.drawRect(_full, _fill(const ui.Color(0xFFFFFFFF)));
      final edge = _line(const ui.Color(0x66402410), 6);
      c.drawRect(const ui.Rect.fromLTWH(14, 14, 228, 104), edge);
      c.drawRect(const ui.Rect.fromLTWH(14, 138, 228, 104), edge);
      final stud = _fill(const ui.Color(0x55FFF2D0));
      for (var x = 30.0; x < 240; x += 32) {
        for (final y in [6.0, 128.0, 250.0]) {
          c.drawCircle(ui.Offset(x, y), 4, stud);
        }
      }
    case Tex.marble:
      c.drawRect(_full, _fill(const ui.Color(0xFFF8F5EE)));
      final rnd = math.Random(71);
      final vein = _line(const ui.Color(0x229A9488), 1.6);
      for (var i = 0; i < 9; i++) {
        var x = rnd.nextDouble() * 256;
        final path = ui.Path()..moveTo(x, 0);
        for (var y = 0.0; y <= 256; y += 32) {
          x += rnd.nextDouble() * 30 - 15;
          path.lineTo(x, y);
        }
        c.drawPath(path, vein);
      }
    case Tex.goldPlates:
      // Plates of gold over the front (War 5.5.4, 6).
      c.drawRect(_full, _fill(_goldMid));
      for (var y = 0.0; y < 256; y += 64) {
        for (var x = 0.0; x < 256; x += 64) {
          final r = ui.Rect.fromLTWH(x + 3, y + 3, 58, 58);
          c.drawRect(r, _fill(const ui.Color(0x26FFF4C8)));
          c.drawRect(r, _line(const ui.Color(0x55704A14), 2.5));
          c.drawCircle(r.center, 5, _fill(const ui.Color(0x44FFF8E0)));
        }
      }
    case Tex.vine:
      _vine(c);
    case Tex.heavens:
      _heavens(c);
    case Tex.coffer:
      // A ceiling of cedar in deep coffers (Antiquities 15.11.5).
      c.drawRect(_full, _fill(const ui.Color(0xFF7A4E2A)));
      for (var y = 0.0; y < 256; y += 128) {
        for (var x = 0.0; x < 256; x += 128) {
          c.drawRect(
            ui.Rect.fromLTWH(x + 14, y + 14, 100, 100),
            _fill(const ui.Color(0xFF4E2F17)),
          );
          c.drawRect(
            ui.Rect.fromLTWH(x + 30, y + 30, 68, 68),
            _fill(const ui.Color(0xFF603A1D)),
          );
          c.drawCircle(
            ui.Offset(x + 64, y + 64),
            14,
            _fill(const ui.Color(0xFFB08A4A)),
          );
        }
      }
    case Tex.inscription:
      _inscription(c);
    case Tex.houseStone:
      _houseStone(c);
    case Tex.plaster:
      _plaster(c);
    case Tex.houseWall:
      _houseWall(c);
    case Tex.lamplight:
      _lamplight(c);
    case Tex.carpet:
      _carpet(c);
    case Tex.carvedWood:
      _carvedWood(c);
    case Tex.palmStone:
      _palmStone(c);
    default:
      throw ArgumentError('$tex is not a temple cell');
  }
}

/// Hewn stone in courses, the joints broken (1 Kings 6:7, 36). The vertex
/// colour gives the stone its hue.
void _ashlar(ui.Canvas c) {
  c.drawRect(_full, _fill(const ui.Color(0xFFF2EEE6)));
  final joint = _line(const ui.Color(0x55786A58), 3);
  final rnd = math.Random(81);
  for (var row = 0; row < 4; row++) {
    final y = row * 64.0;
    c.drawLine(ui.Offset(0, y), ui.Offset(256, y), joint);
    final offset = row.isEven ? 0.0 : 64.0;
    for (var x = offset; x < 256; x += 128) {
      c.drawLine(ui.Offset(x, y), ui.Offset(x, y + 64), joint);
    }
    for (var k = 0; k < 2; k++) {
      c.drawRect(
        ui.Rect.fromLTWH(rnd.nextDouble() * 200, y + 6, 50, 52),
        _fill(const ui.Color(0x0C5A4A38)),
      );
    }
  }
  _speckle(c, 82, const ui.Color(0x1A5A4A38), 260, 1.8);
}

/// Herod's stones, with the drafted margin round a flat boss still seen in
/// the walls of the platform: two courses of two blocks.
void _herodian(ui.Canvas c) {
  c.drawRect(_full, _fill(const ui.Color(0xFFE9E1D2)));
  for (var row = 0; row < 2; row++) {
    final y = row * 128.0;
    final offset = row.isEven ? 0.0 : -96.0;
    for (var x = offset; x < 256; x += 192) {
      final block = ui.Rect.fromLTWH(x, y, 192, 128);
      c.drawRect(block.deflate(2), _fill(const ui.Color(0xFFDDD3C1)));
      // The boss stands out within the margin.
      final boss = block.deflate(16);
      c.drawRect(boss, _fill(const ui.Color(0xFFF1EADD)));
      c.drawRect(boss, _line(const ui.Color(0x33806A4A), 2));
      c.drawRect(block, _line(const ui.Color(0x66705C40), 3));
    }
  }
  _speckle(c, 91, const ui.Color(0x16604A30), 300, 2);
}

/// Squared paving stones.
void _paving(ui.Canvas c) {
  c.drawRect(_full, _fill(const ui.Color(0xFFEDE6D8)));
  final rnd = math.Random(101);
  for (var y = 0.0; y < 256; y += 64) {
    for (var x = 0.0; x < 256; x += 64) {
      final shade = 0x10 + rnd.nextInt(0x14);
      c.drawRect(
        ui.Rect.fromLTWH(x + 2, y + 2, 60, 60),
        _fill(ui.Color((shade << 24) | 0x6A5A44)),
      );
    }
  }
  final joint = _line(const ui.Color(0x55807058), 2.5);
  for (var v = 0.0; v <= 256; v += 64) {
    c.drawLine(ui.Offset(v, 0), ui.Offset(v, 256), joint);
    c.drawLine(ui.Offset(0, v), ui.Offset(256, v), joint);
  }
}

/// An open flower (פְּטוּרֵי צִצִּים) in relief at [o].
void _flower(ui.Canvas c, ui.Offset o, double r) {
  final petal = _fill(_goldHi);
  for (var i = 0; i < 6; i++) {
    final a = i / 6 * math.pi * 2;
    c.drawCircle(
      o + ui.Offset(math.cos(a), math.sin(a)) * (r * .55),
      r * .42,
      petal,
    );
  }
  c.drawCircle(o, r * .35, _fill(_goldLo));
}

/// A palm tree (תִּמֹרָה) in relief, its foot at [foot].
void _palm(
  ui.Canvas c,
  ui.Offset foot,
  double h, {
  ui.Color dark = _goldLo,
  ui.Color light = _goldHi,
}) {
  final trunk = ui.Path()
    ..moveTo(foot.dx - 7, foot.dy)
    ..lineTo(foot.dx - 4, foot.dy - h * .7)
    ..lineTo(foot.dx + 4, foot.dy - h * .7)
    ..lineTo(foot.dx + 7, foot.dy)
    ..close();
  c.drawPath(trunk, _fill(dark));
  for (var y = foot.dy - 8; y > foot.dy - h * .7; y -= 9) {
    c.drawLine(
      ui.Offset(foot.dx - 6, y),
      ui.Offset(foot.dx + 6, y - 3),
      _line(light, 2),
    );
  }
  final crown = ui.Offset(foot.dx, foot.dy - h * .72);
  final frond = _line(light, 6)..strokeCap = ui.StrokeCap.round;
  for (var i = 0; i < 7; i++) {
    final a = math.pi * (1.05 + i / 6 * .9);
    final tip = crown + ui.Offset(math.cos(a), math.sin(a)) * (h * .3);
    final path = ui.Path()
      ..moveTo(crown.dx, crown.dy)
      ..quadraticBezierTo(
        (crown.dx + tip.dx) / 2,
        math.min(crown.dy, tip.dy) - 10,
        tip.dx,
        tip.dy + 6,
      );
    c.drawPath(path, frond);
  }
}

/// A cherub in relief, facing right, or [left], toward the palm, in the
/// form Ezekiel saw the cherubim (Kings gives none): a wing raised far and
/// a wing raised near, a wing covering the body (Ezekiel 1:11), straight
/// legs with calves' soles (1:7), a hand under the wing (1:8), and four
/// faces (1:10). Seen from the side, the man's face is before, the eagle's
/// behind, and on the side toward the wall's face the lion's (facing
/// right, its right side) or the ox's (facing left, its left).
void _reliefCherub(ui.Canvas c, ui.Offset at, double s, {bool left = false}) {
  c.save();
  c.translate(at.dx, at.dy);
  if (left) c.scale(-1, 1);
  c.scale(s / 100);
  final edge = _line(_goldLo, 1.8)
    ..strokeJoin = ui.StrokeJoin.round
    ..strokeCap = ui.StrokeCap.round;
  const near = ui.Color(0xFFEFCB6A), far = ui.Color(0xFFC8973A);
  void shape(ui.Path p, ui.Color fill) => c
    ..drawPath(p, _fill(fill))
    ..drawPath(p, edge);

  // The far wing, raised toward the palm.
  shape(
    ui.Path()
      ..moveTo(2, -14)
      ..quadraticBezierTo(18, -60, 44, -88)
      ..quadraticBezierTo(30, -52, 14, -22)
      ..close(),
    far,
  );
  // Straight legs, the soles like a calf's foot.
  for (final x in [-6.0, 4.0]) {
    shape(
      ui.Path()..addRect(ui.Rect.fromLTRB(x, 22, x + 6, 48)),
      x < 0 ? far : near,
    );
    for (final h in [0.0, 3.2]) {
      shape(
        ui.Path()..addRRect(
          ui.RRect.fromRectAndRadius(
            ui.Rect.fromLTWH(x + h - .4, 47, 3.2, 5),
            const ui.Radius.circular(1.4),
          ),
        ),
        _goldLo,
      );
    }
  }
  // The body.
  shape(
    ui.Path()
      ..moveTo(-10, -14)
      ..quadraticBezierTo(2, -18, 11, -12)
      ..lineTo(12, 24)
      ..lineTo(-9, 24)
      ..close(),
    near,
  );
  // The near wing, raised.
  final raised = ui.Path()
    ..moveTo(-4, -16)
    ..quadraticBezierTo(4, -66, 30, -96)
    ..quadraticBezierTo(18, -60, 4, -34)
    ..quadraticBezierTo(-6, -26, -4, -16)
    ..close();
  shape(raised, _goldHi);
  for (var i = 1; i <= 4; i++) {
    final t = i / 5;
    c.drawLine(
      ui.Offset(-2 + 30 * t * t, -18 - 76 * t),
      ui.Offset(2 + 16 * t, -30 - 32 * t),
      _line(_goldLo, 1),
    );
  }
  // The wing covering the body, and the hand under it.
  shape(
    ui.Path()
      ..moveTo(-8, -12)
      ..quadraticBezierTo(-14, 10, -10, 34)
      ..lineTo(8, 26)
      ..quadraticBezierTo(6, 4, 2, -12)
      ..close(),
    _goldHi,
  );
  for (var i = 1; i <= 3; i++) {
    c.drawLine(
      ui.Offset(-9, -6 + i * 9),
      ui.Offset(5, -4 + i * 9.5),
      _line(_goldLo, 1),
    );
  }
  shape(
    ui.Path()..addOval(
      ui.Rect.fromCenter(center: const ui.Offset(13, 4), width: 6, height: 4),
    ),
    near,
  );
  // The neck and head.
  shape(ui.Path()..addRect(const ui.Rect.fromLTRB(-2, -21, 5, -13)), near);
  // The eagle behind: its hooked beak, its eye.
  shape(
    ui.Path()
      ..moveTo(-6, -32)
      ..lineTo(-17, -28)
      ..quadraticBezierTo(-18, -24, -15, -22)
      ..lineTo(-14, -25)
      ..lineTo(-6, -24)
      ..close(),
    _goldHi,
  );
  shape(
    ui.Path()..addOval(
      ui.Rect.fromCircle(center: const ui.Offset(2, -28), radius: 10),
    ),
    near,
  );
  c.drawCircle(const ui.Offset(-5, -30), 1.2, _fill(_goldLo));
  // The man before, in profile: brow, nose, lips, chin.
  shape(
    ui.Path()
      ..moveTo(9, -37)
      ..quadraticBezierTo(14, -35, 13, -31)
      ..lineTo(16.5, -26.5)
      ..lineTo(13, -25.5)
      ..lineTo(14.2, -23)
      ..lineTo(12.6, -22)
      ..quadraticBezierTo(13.4, -18.5, 9, -18)
      ..lineTo(8, -28)
      ..close(),
    near,
  );
  c.drawCircle(const ui.Offset(10.5, -29.5), 1.2, _fill(_goldLo));
  // The side face toward the wall's face, seen from before.
  if (!left) {
    // The lion: mane, muzzle, nose, eyes.
    final mane = ui.Path();
    for (var i = 0; i <= 16; i++) {
      final a = i / 16 * math.pi * 2;
      final r = i.isEven ? 7.6 : 5.6;
      final p = ui.Offset(1 + math.cos(a) * r, -28 + math.sin(a) * r);
      i == 0 ? mane.moveTo(p.dx, p.dy) : mane.lineTo(p.dx, p.dy);
    }
    shape(mane..close(), far);
    shape(
      ui.Path()..addOval(
        ui.Rect.fromCircle(center: const ui.Offset(1, -28), radius: 4.6),
      ),
      _goldHi,
    );
    c
      ..drawCircle(const ui.Offset(1, -26), 1.1, _fill(_goldLo))
      ..drawCircle(const ui.Offset(-.8, -29.4), .8, _fill(_goldLo))
      ..drawCircle(const ui.Offset(2.8, -29.4), .8, _fill(_goldLo));
  } else {
    // The ox: horns, broad muzzle, nostrils, eyes.
    for (final k in [-1.0, 1.0]) {
      shape(
        ui.Path()
          ..moveTo(1 + k * 3, -32)
          ..quadraticBezierTo(1 + k * 9, -34, 1 + k * 9, -40)
          ..quadraticBezierTo(1 + k * 6, -34, 1 + k * 1.5, -31)
          ..close(),
        _goldHi,
      );
    }
    shape(
      ui.Path()..addRRect(
        ui.RRect.fromRectAndRadius(
          const ui.Rect.fromLTRB(-4, -32, 6, -21),
          const ui.Radius.circular(3.4),
        ),
      ),
      _goldHi,
    );
    c
      ..drawCircle(const ui.Offset(-1, -23.5), .9, _fill(_goldLo))
      ..drawCircle(const ui.Offset(3, -23.5), .9, _fill(_goldLo))
      ..drawCircle(const ui.Offset(-1.6, -29), .8, _fill(_goldLo))
      ..drawCircle(const ui.Offset(3.6, -29), .8, _fill(_goldLo));
  }
  c.restore();
}

/// Carved cherubim, palm trees and open flowers, overlaid with gold (1
/// Kings 6:29, 32, 35): a cherub on each side of a palm (as Ezekiel 41:18
/// sets them), a row of flowers above and below.
void _goldCarved(ui.Canvas c) {
  c.drawRect(_full, _fill(_goldMid));
  _speckle(c, 111, const ui.Color(0x12FFFFFF), 120, 2);
  for (var x = 16.0; x < 256; x += 32) {
    _flower(c, ui.Offset(x, 16), 11);
    _flower(c, ui.Offset(x, 240), 11);
  }
  final band = _line(_goldLo, 3);
  c.drawLine(const ui.Offset(0, 32), const ui.Offset(256, 32), band);
  c.drawLine(const ui.Offset(0, 224), const ui.Offset(256, 224), band);
  _palm(c, const ui.Offset(128, 214), 170);
  _reliefCherub(c, const ui.Offset(58, 160), 96);
  _reliefCherub(c, const ui.Offset(198, 160), 96, left: true);
}

/// A golden vine with clusters "as tall as a man" (War 5.5.4): stems,
/// leaves and grapes on the dark of the opening above the doors.
void _vine(ui.Canvas c) {
  c.drawRect(_full, _fill(const ui.Color(0xFF3A2C18)));
  final stem = _line(_goldLo, 7)..strokeCap = ui.StrokeCap.round;
  final path = ui.Path()
    ..moveTo(0, 140)
    ..cubicTo(64, 80, 128, 200, 256, 120);
  c.drawPath(path, stem);
  final leaf = _fill(_goldMid);
  for (final (x, y) in [(40.0, 96.0), (120.0, 150.0), (196.0, 110.0)]) {
    final l = ui.Path()
      ..moveTo(x, y)
      ..quadraticBezierTo(x + 26, y - 30, x + 50, y - 6)
      ..quadraticBezierTo(x + 26, y + 6, x, y)
      ..close();
    c.drawPath(l, leaf);
  }
  final grape = _fill(_goldHi);
  final shade = _line(_goldLo, 1.5);
  for (final (cx, cy) in [(84.0, 130.0), (170.0, 160.0), (236.0, 140.0)]) {
    for (var row = 0; row < 6; row++) {
      final n = 6 - row;
      for (var k = 0; k < n; k++) {
        final o = ui.Offset(cx + (k - (n - 1) / 2) * 11, cy + row * 10);
        c.drawCircle(o, 5.5, grape);
        c.drawCircle(o, 5.5, shade);
      }
    }
  }
}

/// The Babylonian curtain: blue, fine linen, scarlet and purple, with the
/// heavens worked on it (War 5.5.4).
void _heavens(ui.Canvas c) {
  c.drawRect(_full, _fill(const ui.Color(0xFF203A86)));
  final thread = _line(const ui.Color(0x22000000), 2);
  for (var x = 0.0; x < 256; x += 5) {
    c.drawLine(ui.Offset(x, 0), ui.Offset(x, 256), thread);
  }
  c.drawRect(
    const ui.Rect.fromLTWH(0, 0, 256, 20),
    _fill(const ui.Color(0xFF6B2D7B)),
  );
  c.drawRect(
    const ui.Rect.fromLTWH(0, 20, 256, 6),
    _fill(const ui.Color(0xFFF4EFE2)),
  );
  c.drawRect(
    const ui.Rect.fromLTWH(0, 236, 256, 20),
    _fill(const ui.Color(0xFFB3202A)),
  );
  final rnd = math.Random(121);
  for (var i = 0; i < 70; i++) {
    final o = ui.Offset(rnd.nextDouble() * 256, 30 + rnd.nextDouble() * 200);
    c.drawCircle(
      o,
      .8 + rnd.nextDouble() * 2.4,
      _fill(const ui.Color(0xFFF4EFE2)),
    );
  }
  // A crescent and a sun.
  c.drawCircle(const ui.Offset(70, 90), 16, _fill(const ui.Color(0xFFE9C46A)));
  c.drawCircle(
    const ui.Offset(190, 150),
    13,
    _fill(const ui.Color(0xFFF4EFE2)),
  );
  c.drawCircle(
    const ui.Offset(196, 146),
    11,
    _fill(const ui.Color(0xFF203A86)),
  );
}

/// The warning on the partition (War 5.5.2; Antiquities 15.11.5), in the
/// words of the Greek stone found in 1871.
void _inscription(ui.Canvas c) {
  c.drawRect(_full, _fill(const ui.Color(0xFFEDE5D3)));
  c.drawRect(_full.deflate(6), _line(const ui.Color(0x66806A4A), 3));
  const lines = [
    'ΜΗΘΕΝΑ ΑΛΛΟΓΕΝΗ ΕΙΣΠΟ',
    'ΡΕΥΕΣΘΑΙ ΕΝΤΟΣ ΤΟΥ ΠΕ',
    'ΡΙ ΤΟ ΙΕΡΟΝ ΤΡΥΦΑΚΤΟΥ',
    'ΚΑΙ ΠΕΡΙΒΟΛΟΥ ΟΣ Δ ΑΝ',
    'ΛΗΦΘΗ ΕΑΥΤΩΙ ΑΙΤΙΟΣ',
    'ΕΣΤΑΙ ΔΙΑ ΤΟ ΕΞΑΚΟΛΟΥ',
    'ΘΕΙΝ ΘΑΝΑΤΟΝ',
  ];
  final builder =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            textAlign: ui.TextAlign.center,
            fontSize: 19,
            height: 1.45,
          ),
        )
        ..pushStyle(
          ui.TextStyle(
            color: const ui.Color(0xFF8A2A1E),
            fontWeight: ui.FontWeight.w700,
            letterSpacing: .6,
          ),
        )
        ..addText(lines.join('\n'));
  final paragraph = builder.build()
    ..layout(const ui.ParagraphConstraints(width: 244));
  c.drawParagraph(paragraph, ui.Offset(6, (256 - paragraph.height) / 2));
  paragraph.dispose();
}

const _woodHi = ui.Color(0xFFE2BC8A);
const _woodMid = ui.Color(0xFFB98B58);
const _woodLo = ui.Color(0xFF6E4A28);

/// A cherub with two faces (Ezekiel 41:18–19): a man's toward the palm on
/// one side and a young lion's toward the palm on the other, carved in
/// wood.
void _twoFacedCherub(ui.Canvas c, ui.Offset at, double s) {
  c.save();
  c.translate(at.dx, at.dy);
  c.scale(s / 100);
  final edge = _line(_woodLo, 2.5);
  // Wings spread out and up behind, one to each side.
  for (final side in [-1.0, 1.0]) {
    final wing = ui.Path()
      ..moveTo(side * 8, -6)
      ..quadraticBezierTo(side * 30, -20, side * 58, -66)
      ..quadraticBezierTo(side * 50, -40, side * 46, -30)
      ..quadraticBezierTo(side * 30, -10, side * 14, 18)
      ..close();
    c.drawPath(wing, _fill(_woodHi));
    c.drawPath(wing, edge);
    for (var k = 1; k < 4; k++) {
      c.drawLine(
        ui.Offset(side * (12 + k * 6), -2 - k * 4),
        ui.Offset(side * (20 + k * 9), -24 - k * 9),
        _line(_woodLo, 1.5),
      );
    }
  }
  final body = ui.Path()
    ..moveTo(-12, -8)
    ..lineTo(12, -8)
    ..lineTo(15, 56)
    ..lineTo(-15, 56)
    ..close();
  c.drawPath(body, _fill(const ui.Color(0xFFCFA06B)));
  c.drawPath(body, edge);
  // Two faces on one neck: the young lion's looking left, maned; the
  // man's looking right, bearded.
  const lion = ui.Offset(-13, -22), man = ui.Offset(13, -22);
  final mane = ui.Path();
  for (var k = 0; k < 12; k++) {
    final a = math.pi * 2 * k / 12;
    final r = k.isEven ? 19.0 : 14.0;
    final p = lion + ui.Offset(math.cos(a), math.sin(a)) * r;
    k == 0 ? mane.moveTo(p.dx, p.dy) : mane.lineTo(p.dx, p.dy);
  }
  mane.close();
  c.drawPath(mane, _fill(const ui.Color(0xFF9A6A36)));
  c.drawPath(mane, edge);
  c.drawCircle(lion, 11, _fill(const ui.Color(0xFFDDB27C)));
  // The muzzle to the left.
  c.drawOval(
    ui.Rect.fromCenter(
      center: lion + const ui.Offset(-8, 4),
      width: 10,
      height: 8,
    ),
    _fill(const ui.Color(0xFFE8C595)),
  );
  c.drawCircle(lion + const ui.Offset(-4, -3), 1.8, _fill(_woodLo));
  c.drawCircle(lion + const ui.Offset(-12, 3), 1.6, _fill(_woodLo));
  // The man's head, its face to the right.
  final head = ui.Path()
    ..moveTo(man.dx - 8, man.dy - 10)
    ..quadraticBezierTo(man.dx + 4, man.dy - 16, man.dx + 9, man.dy - 6)
    ..lineTo(man.dx + 12, man.dy + 1)
    ..lineTo(man.dx + 9, man.dy + 4)
    ..quadraticBezierTo(man.dx + 8, man.dy + 16, man.dx, man.dy + 14)
    ..lineTo(man.dx - 8, man.dy + 6)
    ..close();
  c.drawPath(head, _fill(const ui.Color(0xFFE2B886)));
  c.drawPath(head, edge);
  final beard = ui.Path()
    ..moveTo(man.dx - 4, man.dy + 6)
    ..quadraticBezierTo(man.dx + 6, man.dy + 22, man.dx + 9, man.dy + 4)
    ..lineTo(man.dx + 2, man.dy + 9)
    ..close();
  c.drawPath(beard, _fill(_woodLo));
  final hair = ui.Path()
    ..moveTo(man.dx - 8, man.dy - 10)
    ..quadraticBezierTo(man.dx + 2, man.dy - 17, man.dx + 8, man.dy - 8)
    ..lineTo(man.dx - 9, man.dy + 4)
    ..close();
  c.drawPath(hair, _fill(_woodLo));
  c.drawCircle(man + const ui.Offset(5, -3), 1.6, _fill(_woodLo));
  c.restore();
}

/// The temple's walls and doors: "a palm tree was between a cherub and a
/// cherub" (Ezekiel 41:18). Half a palm at each edge, so cells side by
/// side make whole palms between the cherubim.
void _carvedWood(ui.Canvas c) {
  c.drawRect(_full, _fill(_woodMid));
  final grain = _line(const ui.Color(0x22331A08), 2);
  for (var x = 5.0; x < 256; x += 12) {
    c.drawLine(ui.Offset(x, 0), ui.Offset(x + 4, 256), grain);
  }
  final band = _line(_woodLo, 3);
  c.drawLine(const ui.Offset(0, 14), const ui.Offset(256, 14), band);
  c.drawLine(const ui.Offset(0, 242), const ui.Offset(256, 242), band);
  for (final x in [0.0, 256.0]) {
    _palm(c, ui.Offset(x, 232), 190, dark: _woodLo, light: _woodHi);
  }
  _twoFacedCherub(c, const ui.Offset(128, 150), 150);
}

/// A gate's post of hewn stone with a palm tree cut on it (Ezekiel 40:16).
void _palmStone(ui.Canvas c) {
  _ashlar(c);
  const shade = ui.Color(0xFF6E5A3A), light = ui.Color(0xFFFFFAEE);
  c.drawRect(
    const ui.Rect.fromLTWH(52, 8, 152, 240),
    _fill(const ui.Color(0x55F4ECDC)),
  );
  _palm(c, const ui.Offset(128, 244), 230, dark: shade, light: light);
}

/// A house's wall of the city's limestone, a cell six cubits square: eight
/// courses of roughly squared stones of uneven length, each its own shade
/// of cream, pink or grey, set in thick pale mortar, the faces pocked and
/// their edges weathered dark.
void _houseStone(ui.Canvas c) => _coursed(c, 8, 131);

/// A house's upper wall, a cell twelve cubits square: the same stone in
/// sixteen courses under a thin wash of lime, and in its middle one small
/// window high in the wall, as the houses of the upper city had them, with
/// a lintel and a sill of single stones.
void _houseWall(ui.Canvas c) {
  _coursed(c, 16, 137);
  c.drawRect(_full, _fill(const ui.Color(0x38F4EEE2)));
  const w = ui.Rect.fromLTRB(116, 77, 140, 115);
  // The lintel and the sill, the jambs, and the dark of the room within,
  // darker under the lintel.
  final stone = _fill(const ui.Color(0xFFF4EDDF));
  final edge = _line(const ui.Color(0x55705E48), 1.4);
  for (final r in [
    ui.Rect.fromLTRB(w.left - 9, w.top - 9, w.right + 9, w.top),
    ui.Rect.fromLTRB(w.left - 7, w.bottom, w.right + 7, w.bottom + 6),
    ui.Rect.fromLTRB(w.left - 5, w.top, w.left, w.bottom),
    ui.Rect.fromLTRB(w.right, w.top, w.right + 5, w.bottom),
  ]) {
    c
      ..drawRect(r, stone)
      ..drawRect(r, edge);
  }
  c.drawRect(w, _fill(const ui.Color(0xFF2E261D)));
  c.drawRect(
    ui.Rect.fromLTRB(w.left, w.top, w.right, w.top + 9),
    _fill(const ui.Color(0x66000000)),
  );
  c.drawRect(
    ui.Rect.fromLTRB(w.left, w.top, w.left + 5, w.bottom),
    _fill(const ui.Color(0x44000000)),
  );
  // Streaks of rain below the sill.
  for (final x in [w.left - 2, w.center.dx, w.right + 2]) {
    c.drawLine(
      ui.Offset(x, w.bottom + 6),
      ui.Offset(x + 1, w.bottom + 40),
      _line(const ui.Color(0x14503C28), 3),
    );
  }
}

/// A lamp's light in a window by night: warm, brightest low in its middle,
/// where the lamp stands, and dying toward the jambs.
void _lamplight(ui.Canvas c) {
  c.drawRect(_full, _fill(const ui.Color(0xFF7A3E10)));
  c.drawRect(
    _full,
    ui.Paint()
      ..shader = ui.Gradient.radial(
        const ui.Offset(128, 170),
        190,
        const [
          ui.Color(0xFFFFD890),
          ui.Color(0xFFE8963A),
          ui.Color(0x00E8963A),
        ],
        const [0, .45, 1],
      ),
  );
}

/// Coursed limestone in [courses] to the cell.
void _coursed(ui.Canvas c, int courses, int seed) {
  c.drawRect(_full, _fill(const ui.Color(0xFFD8CFBF)));
  final rnd = math.Random(seed);
  const shades = [
    ui.Color(0xFFF3ECDD),
    ui.Color(0xFFEFE3CC),
    ui.Color(0xFFF2E6DA),
    ui.Color(0xFFE8E2D6),
    ui.Color(0xFFF6EFE2),
    ui.Color(0xFFEADCC2),
  ];
  final h = 256 / courses;
  final edge = _line(const ui.Color(0x40705E48), 1.6);
  final pock = _fill(const ui.Color(0x1C6A5640));
  for (var row = 0; row < courses; row++) {
    final y = row * h;
    // Each course starts part way into a stone, so the joints break, and
    // its stones fill the cell's breadth exactly, drawn again a cell
    // to each side, so that cells laid side by side run on unbroken.
    final start = -rnd.nextDouble() * 40, end = start + 256;
    var x = start;
    while (x < end - 1) {
      var w = (34 + rnd.nextDouble() * 42) * 8 / courses;
      if (end - x - w < 30 * 8 / courses) w = end - x;
      final shade = shades[rnd.nextInt(shades.length)];
      final inset = 1.5 + rnd.nextDouble() * 1.5;
      final stone = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(x + inset, y + inset, w - inset * 2, h - inset * 2),
        ui.Radius.circular(2 + rnd.nextDouble() * 3),
      );
      for (final dx in [-256.0, 0.0, 256.0]) {
        final s = stone.shift(ui.Offset(dx, 0));
        c
          ..drawRRect(s, _fill(shade))
          ..drawRRect(s, edge);
        // The lower edge in shadow, the upper catching the light.
        c.drawLine(
          ui.Offset(s.left + 2, s.bottom - 1),
          ui.Offset(s.right - 2, s.bottom - 1),
          _line(const ui.Color(0x30604C34), 2),
        );
        c.drawLine(
          ui.Offset(s.left + 2, s.top + 1.5),
          ui.Offset(s.right - 2, s.top + 1.5),
          _line(const ui.Color(0x40FFFFFF), 1.5),
        );
      }
      // The chisel's pocking.
      for (var k = 0; k < 7; k++) {
        c.drawCircle(
          ui.Offset(
            x + inset + rnd.nextDouble() * (w - inset * 2),
            y + inset + rnd.nextDouble() * (h - inset * 2),
          ),
          .6 + rnd.nextDouble() * 1.2,
          pock,
        );
      }
      x += w;
    }
  }
  _speckle(c, 132, const ui.Color(0x12604A30), 200, 1.6);
}

/// A flat roof of lime plaster over beaten earth, mottled where it has
/// been patched and rolled.
void _plaster(ui.Canvas c) {
  c.drawRect(_full, _fill(const ui.Color(0xFFEDE7DC)));
  final rnd = math.Random(141);
  for (var i = 0; i < 26; i++) {
    c.drawCircle(
      ui.Offset(rnd.nextDouble() * 256, rnd.nextDouble() * 256),
      14 + rnd.nextDouble() * 34,
      _fill(ui.Color(((0x08 + rnd.nextInt(0x0C)) << 24) | 0x7A6448)),
    );
  }
  final crack = _line(const ui.Color(0x2A6A5640), 1.2);
  for (var i = 0; i < 5; i++) {
    var p = ui.Offset(rnd.nextDouble() * 256, rnd.nextDouble() * 256);
    for (var k = 0; k < 4; k++) {
      final q =
          p + ui.Offset(rnd.nextDouble() * 30 - 15, rnd.nextDouble() * 30 - 15);
      c.drawLine(p, q, crack);
      p = q;
    }
  }
  _speckle(c, 142, const ui.Color(0x18604A30), 260, 1.4);
}

/// A mosque's carpet: red, in rows a worshipper deep, each row of niches
/// pointing to the picture's foot (laid toward the qibla), a gold line
/// between the rows.
void _carpet(ui.Canvas c) {
  c.drawRect(_full, _fill(const ui.Color(0xFF9A2B2B)));
  final gold = _line(const ui.Color(0xFFD9B45A), 3);
  final dark = _line(const ui.Color(0xFF5E1518), 2);
  for (var row = 0; row < 4; row++) {
    final y = row * 64.0;
    c.drawLine(ui.Offset(0, y + 1.5), ui.Offset(256, y + 1.5), gold);
    for (var k = 0; k < 4; k++) {
      final x = k * 64.0;
      // The niche: straight sides, its arch pointed at the foot.
      final p = ui.Path()
        ..moveTo(x + 10, y + 8)
        ..lineTo(x + 10, y + 34)
        ..quadraticBezierTo(x + 12, y + 50, x + 32, y + 58)
        ..quadraticBezierTo(x + 52, y + 50, x + 54, y + 34)
        ..lineTo(x + 54, y + 8);
      c
        ..drawPath(p, _fill(const ui.Color(0xFFA9363A)))
        ..drawPath(p, dark);
      c.drawCircle(
        ui.Offset(x + 32, y + 30),
        5,
        _fill(const ui.Color(0x66D9B45A)),
      );
    }
  }
  _speckle(c, 151, const ui.Color(0x14000000), 300, 1.2);
}
