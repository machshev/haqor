// The tabernacle's texture atlas, painted once at run time: the woven
// cherubim of the linen and the veil, the embroidered screens, the goat-hair
// weave, the skins and the ground. Each [Tex] cell is a square of
// [atlasCell] pixels; the mesh's vertex colours tint them.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'camp.dart';
import 'ground_textures.dart';
import 'scene.dart';
import 'temple_textures.dart';

const _blue = ui.Color(0xFF2F4FA2);
const _purple = ui.Color(0xFF6B2D7B);
const _scarlet = ui.Color(0xFFB3202A);
const _linen = ui.Color(0xFFF4EFE2);

ui.Image? _atlas;

/// The atlas, painted on first use.
ui.Image walkAtlas() => _atlas ??= _paintAtlas();

ui.Image _paintAtlas() {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  for (final tex in Tex.values) {
    final ox = (tex.index % atlasColumns) * atlasCell.toDouble();
    final oy = (tex.index ~/ atlasColumns) * atlasCell.toDouble();
    canvas
      ..save()
      ..translate(ox, oy)
      ..clipRect(const ui.Rect.fromLTWH(0, 0, 256, 256));
    _paintCell(canvas, tex);
    canvas.restore();
  }
  final picture = recorder.endRecording();
  final rows = (Tex.values.length / atlasColumns).ceil();
  final image = picture.toImageSync(atlasSize, rows * atlasCell);
  picture.dispose();
  return image;
}

ui.Paint _fill(ui.Color c) => ui.Paint()..color = c;

void _weave(ui.Canvas canvas, ui.Color base, ui.Color thread, double pitch) {
  canvas.drawRect(const ui.Rect.fromLTWH(0, 0, 256, 256), _fill(base));
  final p = ui.Paint()
    ..color = thread
    ..strokeWidth = pitch * .45;
  for (var x = 0.0; x < 256; x += pitch) {
    canvas.drawLine(ui.Offset(x, 0), ui.Offset(x, 256), p);
  }
  p.color = thread.withValues(alpha: thread.a * .6);
  for (var y = 0.0; y < 256; y += pitch) {
    canvas.drawLine(ui.Offset(0, y), ui.Offset(256, y), p);
  }
}

/// A cherub as a woven figure, seen from before, in the form Ezekiel saw
/// the cherubim (Exodus gives none): two wings stretched upward and two
/// covering the body (Ezekiel 1:11), straight legs with soles like a
/// calf's (1:7), hands under the wings (1:8), and four faces (1:10): the
/// man's before, the lion's on the right side (the viewer's left), the
/// ox's on the left, the eagle's behind and unseen.
void _cherub(
  ui.Canvas canvas,
  ui.Offset at,
  double s, {
  required ui.Color body,
  required ui.Color wing,
  required ui.Color lower,
  required ui.Color face,
  required ui.Color detail,
}) {
  canvas.save();
  canvas.translate(at.dx, at.dy);
  canvas.scale(s / 100);
  final line = ui.Paint()
    ..color = detail
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.8
    ..strokeCap = ui.StrokeCap.round
    ..strokeJoin = ui.StrokeJoin.round;
  final feather = ui.Paint()
    ..color = const ui.Color(0x55FFFFFF)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 1.6;

  // Two wings stretched upward.
  for (final k in [-1.0, 1.0]) {
    final p = ui.Path()
      ..moveTo(k * 8, -14)
      ..quadraticBezierTo(k * 26, -52, k * 52, -86)
      ..quadraticBezierTo(k * 48, -50, k * 36, -16)
      ..quadraticBezierTo(k * 22, -8, k * 10, -2)
      ..close();
    canvas
      ..drawPath(p, _fill(wing))
      ..drawPath(p, line);
    for (var i = 1; i <= 5; i++) {
      final t = i / 6;
      canvas.drawLine(
        ui.Offset(k * (8 + 40 * t), -14 - 68 * t),
        ui.Offset(k * (12 + 26 * t), -4 - 14 * t - 30 * t * t),
        feather,
      );
    }
  }

  // Straight legs, the soles like a calf's foot.
  for (final k in [-1.0, 1.0]) {
    final leg = ui.Rect.fromLTRB(k < 0 ? -9 : 2, 26, k < 0 ? -2 : 9, 50);
    canvas
      ..drawRect(leg, _fill(body))
      ..drawRect(leg, line);
    for (final h in [-1.0, 1.0]) {
      final x = k * 5.5 + h * 1.9;
      final hoof = ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(center: ui.Offset(x, 53), width: 3.4, height: 6),
        const ui.Radius.circular(1.6),
      );
      canvas.drawRRect(hoof, _fill(detail));
    }
  }

  // The body.
  final trunk = ui.RRect.fromRectAndRadius(
    const ui.Rect.fromLTRB(-12, -16, 12, 30),
    const ui.Radius.circular(5),
  );
  canvas
    ..drawRRect(trunk, _fill(body))
    ..drawRRect(trunk, line);

  // Two wings covering the body, and the hands of a man under them.
  for (final k in [-1.0, 1.0]) {
    final p = ui.Path()
      ..moveTo(k * 9, -14)
      ..quadraticBezierTo(k * 27, 0, k * 19, 36)
      ..lineTo(k * 3, 28)
      ..quadraticBezierTo(k * 5, 4, k * 9, -14)
      ..close();
    canvas
      ..drawPath(p, _fill(lower))
      ..drawPath(p, line);
    for (var i = 1; i <= 3; i++) {
      final y = -6.0 + i * 9;
      canvas.drawLine(
        ui.Offset(k * 7, y),
        ui.Offset(k * (19 + i), y + 6),
        feather,
      );
    }
    canvas
      ..drawCircle(ui.Offset(k * 22, 39), 3.6, _fill(face))
      ..drawCircle(ui.Offset(k * 22, 39), 3.6, line);
  }

  // The neck, and the faces at the sides behind the man's.
  canvas.drawRect(const ui.Rect.fromLTRB(-4, -21, 4, -14), _fill(face));
  // The lion, on the right side: mane, muzzle, nose, eye, ear.
  final mane = ui.Path();
  for (var i = 0; i <= 12; i++) {
    final a = math.pi * .5 + i / 12 * math.pi;
    final r = i.isEven ? 10.5 : 7.5;
    final p = ui.Offset(-11 + math.cos(a) * r, -28 + math.sin(a) * r);
    i == 0 ? mane.moveTo(p.dx, p.dy) : mane.lineTo(p.dx, p.dy);
  }
  mane.close();
  canvas
    ..drawPath(mane, _fill(detail))
    ..drawOval(
      ui.Rect.fromCenter(
        center: const ui.Offset(-17, -26),
        width: 12,
        height: 9,
      ),
      _fill(face),
    )
    ..drawOval(
      ui.Rect.fromCenter(
        center: const ui.Offset(-17, -26),
        width: 12,
        height: 9,
      ),
      line,
    )
    ..drawCircle(const ui.Offset(-22.5, -27), 1.6, _fill(detail))
    ..drawCircle(const ui.Offset(-15, -29), 1.1, _fill(detail));
  // The ox, on the left side: horn, broad muzzle, nostril, eye.
  final horn = ui.Path()
    ..moveTo(11, -33)
    ..quadraticBezierTo(17, -38, 16, -46)
    ..quadraticBezierTo(21, -38, 14, -31)
    ..close();
  final muzzle = ui.RRect.fromRectAndRadius(
    const ui.Rect.fromLTRB(10, -32, 24, -21),
    const ui.Radius.circular(4),
  );
  canvas
    ..drawPath(horn, _fill(_linen))
    ..drawPath(horn, line)
    ..drawRRect(muzzle, _fill(face))
    ..drawRRect(muzzle, line)
    ..drawCircle(const ui.Offset(21.5, -24), 1.3, _fill(detail))
    ..drawCircle(const ui.Offset(15, -29), 1.1, _fill(detail));
  // The man, before: hair, face, eyes, nose and mouth.
  canvas
    ..drawCircle(const ui.Offset(0, -28), 9, _fill(face))
    ..drawCircle(const ui.Offset(0, -28), 9, line);
  final hair = ui.Path()
    ..addArc(
      ui.Rect.fromCircle(center: const ui.Offset(0, -28), radius: 9),
      math.pi * 1.08,
      math.pi * .84,
    );
  canvas
    ..drawPath(hair, line..strokeWidth = 3.2)
    ..drawCircle(const ui.Offset(-3.2, -29.5), 1.3, _fill(detail))
    ..drawCircle(const ui.Offset(3.2, -29.5), 1.3, _fill(detail))
    ..drawLine(
      const ui.Offset(0, -28.5),
      const ui.Offset(0, -25),
      line..strokeWidth = 1.4,
    )
    ..drawLine(const ui.Offset(-2.6, -22.5), const ui.Offset(2.6, -22.5), line);
  canvas.restore();
}

void _noise(ui.Canvas canvas, int seed, ui.Color c, int count, double size) {
  final rnd = math.Random(seed);
  final p = _fill(c);
  for (var i = 0; i < count; i++) {
    canvas.drawCircle(
      ui.Offset(rnd.nextDouble() * 256, rnd.nextDouble() * 256),
      rnd.nextDouble() * size,
      p,
    );
  }
}

void _paintCell(ui.Canvas canvas, Tex tex) {
  switch (tex) {
    case Tex.burnishedBrass:
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, 256, 256),
        _fill(const ui.Color(0xFFFDFBF6)),
      );
      _noise(canvas, 38, const ui.Color(0x16543216), 1500, 3);
      _noise(canvas, 39, const ui.Color(0x28FFFFFF), 800, 2);
    case Tex.feather:
      // The shaft follows the centre of the mesh from root to tip.
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, 256, 256),
        ui.Paint()
          ..shader = ui.Gradient.linear(
            ui.Offset.zero,
            const ui.Offset(0, 256),
            const [
              ui.Color(0xFF937454),
              ui.Color(0xFFE8DBBC),
              ui.Color(0xFFFFFFFF),
            ],
            const [0, .52, 1],
          ),
      );
      final rng = math.Random(16);
      final ink = ui.Paint()..style = ui.PaintingStyle.stroke;
      for (final side in [-1, 1]) {
        for (var y = 0.0; y < 315; y += 7 + rng.nextDouble() * 3) {
          final lift = 40 + rng.nextDouble() * 15;
          canvas.drawPath(
            ui.Path()
              ..moveTo(128, y)
              ..quadraticBezierTo(
                128 + side * 85.0,
                y - 16,
                128 + side * 132.0,
                y - lift,
              ),
            ink
              ..color = const ui.Color(0x50422D20)
              ..strokeWidth = 1 + rng.nextDouble(),
          );
        }
      }
      canvas.drawPath(
        ui.Path()
          ..moveTo(122, 0)
          ..lineTo(128, 250)
          ..lineTo(134, 0)
          ..close(),
        _fill(const ui.Color(0xFFF8E8BD)),
      );
    case Tex.tiledBay || Tex.blindBay:
      _tiledBay(canvas, tex == Tex.tiledBay);
    case Tex.solid || Tex.flame || Tex.cloud || Tex.water:
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, 256, 256),
        _fill(const ui.Color(0xFFFFFFFF)),
      );
    case Tex.linen:
      // Fine twined linen, blue, purple and scarlet, with cherubim
      // (Exodus 26:1): a cherub to each two cubits.
      _weave(canvas, _linen, const ui.Color(0x22806A40), 4);
      _cherub(
        canvas,
        const ui.Offset(128, 150),
        110,
        body: _scarlet,
        wing: _blue,
        lower: _purple,
        face: _scarlet,
        detail: const ui.Color(0xFF2A1630),
      );
    case Tex.veil:
      // The veil: blue, purple, scarlet and linen, cherubim of skilled
      // work (Exodus 26:31).
      _weave(canvas, _blue, const ui.Color(0x33000000), 4);
      canvas.drawRect(const ui.Rect.fromLTWH(0, 0, 256, 26), _fill(_purple));
      canvas.drawRect(const ui.Rect.fromLTWH(0, 230, 256, 26), _fill(_scarlet));
      _cherub(
        canvas,
        const ui.Offset(128, 140),
        120,
        body: _linen,
        wing: _scarlet,
        lower: _purple,
        face: _linen,
        detail: const ui.Color(0xFF1C1A3A),
      );
    case Tex.screen:
      // Embroiderer's work in blue, purple, scarlet and linen, without
      // cherubim (Exodus 26:36; 27:16): bands with a worked border.
      _weave(canvas, _linen, const ui.Color(0x22806A40), 4);
      const bands = [_blue, _purple, _scarlet];
      for (var i = 0; i < 3; i++) {
        final x = 10.0 + i * 82;
        canvas.drawRect(ui.Rect.fromLTWH(x, 0, 72, 256), _fill(bands[i]));
        final edge = ui.Paint()
          ..color = _linen.withValues(alpha: .8)
          ..strokeWidth = 2.5
          ..style = ui.PaintingStyle.stroke;
        for (var y = 0.0; y < 256; y += 32) {
          final path = ui.Path()
            ..moveTo(x + 36, y + 4)
            ..lineTo(x + 58, y + 16)
            ..lineTo(x + 36, y + 28)
            ..lineTo(x + 14, y + 16)
            ..close();
          canvas.drawPath(path, edge);
        }
      }
    case Tex.goatHair:
      _weave(canvas, const ui.Color(0xFF2B2522), const ui.Color(0x55615548), 6);
      _noise(canvas, 7, const ui.Color(0x22FFFFFF), 260, 1.6);
    case Tex.ramSkin:
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, 256, 256),
        _fill(const ui.Color(0xFFA0352B)),
      );
      _noise(canvas, 11, const ui.Color(0x22000000), 160, 9);
      _noise(canvas, 12, const ui.Color(0x16FFFFFF), 120, 6);
    case Tex.tachash:
      // The text names the animal but not its colour.
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, 256, 256),
        _fill(const ui.Color(0xFF6F6457)),
      );
      _noise(canvas, 21, const ui.Color(0x26000000), 180, 10);
      final seam = ui.Paint()
        ..color = const ui.Color(0x55302820)
        ..strokeWidth = 2;
      canvas.drawLine(const ui.Offset(0, 128), const ui.Offset(256, 128), seam);
      canvas.drawLine(const ui.Offset(128, 0), const ui.Offset(128, 256), seam);
    case Tex.courtLinen:
      _weave(canvas, _linen, const ui.Color(0x28806A40), 5);
    case Tex.sand ||
        Tex.earth ||
        Tex.stony ||
        Tex.gravel ||
        Tex.silt ||
        Tex.rock:
      paintGroundCell(canvas, tex);
    case Tex.wood:
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, 256, 256),
        _fill(const ui.Color(0xFF9A6B3F)),
      );
      // Annual growth lines bend around a knot. Match the ends of the
      // grain where the next panel repeats, with no runtime noise shader.
      final rnd = math.Random(67);
      final grain = ui.Paint()..style = ui.PaintingStyle.stroke;
      for (var x = 2.0; x < 256; x += 1.5 + rnd.nextDouble() * 4) {
        final dx = x - 102;
        final bend = dx.sign * 12 * math.exp(-dx.abs() / 21);
        final wave = 1 + rnd.nextDouble();
        final line = ui.Path()..moveTo(x, 0);
        for (var y = 4.0; y <= 256; y += 4) {
          final dy = (y - 146) / 32;
          line.lineTo(
            x + bend * math.exp(-dy * dy) + wave * math.sin(y * math.pi / 64),
            y,
          );
        }
        grain
          ..strokeWidth = .5 + rnd.nextDouble() * 2
          ..color = rnd.nextBool()
              ? const ui.Color(0x3D391C09)
              : const ui.Color(0x29FFE2AC);
        canvas.drawPath(line, grain);
      }
      for (final r in [3.0, 6.0, 9.0]) {
        canvas.drawOval(
          ui.Rect.fromCenter(
            center: const ui.Offset(102, 146),
            width: 2 * r,
            height: 4 * r,
          ),
          grain
            ..color = const ui.Color(0x66391C09)
            ..strokeWidth = 1.4,
        );
      }
    case Tex.bronzeNet:
      // A network of bronze (Exodus 27:4): open lattice.
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, 256, 256),
        _fill(const ui.Color(0xFF3A2A1C)),
      );
      final bar = ui.Paint()
        ..color = const ui.Color(0xFFFFFFFF)
        ..strokeWidth = 9;
      for (var i = -256.0; i < 512; i += 42) {
        canvas.drawLine(ui.Offset(i, 0), ui.Offset(i + 256, 256), bar);
        canvas.drawLine(ui.Offset(i + 256, 0), ui.Offset(i, 256), bar);
      }
    case Tex.tent:
      // The tents' cloth is not described: a woven hair cloth in bands.
      _weave(canvas, const ui.Color(0xFF7A6450), const ui.Color(0x33241A10), 5);
      for (var y = 20.0; y < 256; y += 64) {
        canvas.drawRect(
          ui.Rect.fromLTWH(0, y, 256, 14),
          _fill(const ui.Color(0x553A2A1C)),
        );
      }
      _noise(canvas, 41, const ui.Color(0x14FFFFFF), 200, 2);
    case Tex.faceLion || Tex.faceMan || Tex.faceOx || Tex.faceEagle:
      _faceRoundel(canvas, tex);
    case Tex.ashlar ||
        Tex.herodian ||
        Tex.paving ||
        Tex.goldCarved ||
        Tex.goldPlanks ||
        Tex.lattice ||
        Tex.bronzeDoor ||
        Tex.marble ||
        Tex.goldPlates ||
        Tex.vine ||
        Tex.heavens ||
        Tex.coffer ||
        Tex.inscription ||
        Tex.houseStone ||
        Tex.plaster ||
        Tex.houseWall ||
        Tex.lamplight ||
        Tex.carpet ||
        Tex.carvedWood ||
        Tex.palmStone:
      paintTempleCell(canvas, tex);
    default:
      _banner(canvas, campTribes.firstWhere((t) => t.banner == tex));
  }
}

const _goldHi = ui.Color(0xFFF8E2A0);
const _goldMid = ui.Color(0xFFD7A743);
const _goldLo = ui.Color(0xFF8A5E1C);
const _goldDeep = ui.Color(0xFF3E2A0C);
const _ivory = ui.Color(0xFFF1E2BC);

/// A face of the living creatures (Ezekiel 1:10), seen from the front, as
/// beaten gold in relief on a field like the sapphire under the throne
/// (1:26), with its Hebrew beneath. The cell is mapped onto a disc, so its
/// corners are not seen.
void _faceRoundel(ui.Canvas c, Tex tex) {
  c.drawRect(
    const ui.Rect.fromLTWH(0, 0, 256, 256),
    ui.Paint()
      ..shader = ui.Gradient.radial(const ui.Offset(110, 100), 170, const [
        ui.Color(0xFF2A3F86),
        ui.Color(0xFF142152),
      ]),
  );
  final ring = ui.Paint()
    ..color = _goldMid
    ..style = ui.PaintingStyle.stroke;
  c
    ..drawCircle(const ui.Offset(128, 128), 122, ring..strokeWidth = 8)
    ..drawCircle(
      const ui.Offset(128, 128),
      122,
      _ink(1.2, .6)..color = _goldHi.withValues(alpha: .7),
    )
    ..drawCircle(const ui.Offset(128, 128), 110, ring..strokeWidth = 2);
  final (word, draw) = switch (tex) {
    Tex.faceLion => ('אַרְיֵה', _lionFace),
    Tex.faceMan => ('אָדָם', _manFace),
    Tex.faceOx => ('שׁוֹר', _oxFace),
    _ => ('נֶשֶׁר', _eagleFace),
  };
  draw(c);
  final builder =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            textAlign: ui.TextAlign.center,
            textDirection: ui.TextDirection.rtl,
            fontFamily: 'Cardo',
            fontSize: 24,
            maxLines: 1,
          ),
        )
        ..pushStyle(ui.TextStyle(color: _goldHi, fontFamily: 'Cardo'))
        ..addText(word);
  final paragraph = builder.build()
    ..layout(const ui.ParagraphConstraints(width: 256));
  c.drawParagraph(paragraph, ui.Offset(0, 230 - paragraph.height));
  paragraph.dispose();
}

/// Beaten gold over [path], lit from the upper left of the circle about
/// [o] of radius [r], with a darker edge.
void _relief(ui.Canvas c, ui.Path path, ui.Offset o, double r) {
  c
    ..drawPath(
      path,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          o.translate(-r * .35, -r * .45),
          r * 1.6,
          const [_goldHi, _goldMid, _goldLo],
          const [0, .45, 1],
        ),
    )
    ..drawPath(path, _ink(1.2, .55));
}

void _reliefOval(ui.Canvas c, double x, double y, double w, double h) {
  final rect = ui.Rect.fromCenter(center: ui.Offset(x, y), width: w, height: h);
  _relief(c, ui.Path()..addOval(rect), ui.Offset(x, y), math.max(w, h) / 2);
}

/// A chased line in the gold.
ui.Paint _ink(double w, [double alpha = .85]) => ui.Paint()
  ..color = _goldDeep.withValues(alpha: alpha)
  ..style = ui.PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = ui.StrokeCap.round
  ..strokeJoin = ui.StrokeJoin.round;

/// A burnished line catching the light.
ui.Paint _shine(double w, [double alpha = .6]) => ui.Paint()
  ..color = _goldHi.withValues(alpha: alpha)
  ..style = ui.PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = ui.StrokeCap.round;

/// Calls [f] for the left side (-1) and the right (1).
void _sides(void Function(double s) f) {
  f(-1);
  f(1);
}

/// An almond eye at [x], [y], its outer corner raised by [tilt]; [s] is
/// the side, so the outer corner is away from the middle.
void _almond(
  ui.Canvas c,
  double x,
  double y,
  double w,
  double h,
  double tilt,
  double s,
) {
  c
    ..save()
    ..translate(x, y)
    ..scale(s, 1)
    ..rotate(-tilt);
  final eye = ui.Path()
    ..moveTo(-w / 2, 0)
    ..quadraticBezierTo(0, -h, w / 2, 0)
    ..quadraticBezierTo(0, h * .75, -w / 2, 0)
    ..close();
  c
    ..drawPath(eye, _fill(const ui.Color(0xFF6B4A16)))
    ..drawCircle(ui.Offset(-w * .06, -h * .08), h * .5, _fill(_goldDeep))
    ..drawCircle(ui.Offset(-w * .14, -h * .3), h * .16, _fill(_goldHi))
    ..drawPath(
      ui.Path()
        ..moveTo(-w / 2 - 1.5, .5)
        ..quadraticBezierTo(0, -h - 3, w / 2 + 2, -.5),
      _ink(2.2, .95),
    )
    ..drawPath(
      ui.Path()
        ..moveTo(-w / 2 + 2, -h - 2)
        ..quadraticBezierTo(0, -h * 1.7, w / 2, -h * .8),
      _shine(1.4, .5),
    )
    ..restore();
}

/// A small spiral curl, as on a carved beard or forelock.
void _curl(ui.Canvas c, double x, double y, double r) {
  c
    ..drawCircle(ui.Offset(x, y), r, _fill(_goldMid))
    ..drawCircle(
      ui.Offset(x - r * .25, y - r * .25),
      r * .6,
      _fill(_goldHi.withValues(alpha: .5)),
    )
    ..drawCircle(ui.Offset(x, y), r, _ink(1, .7))
    ..drawArc(
      ui.Rect.fromCircle(center: ui.Offset(x, y), radius: r * .5),
      0,
      math.pi * 1.4,
      false,
      _ink(1, .7),
    );
}

void _lionFace(ui.Canvas c) {
  const o = ui.Offset(128, 116);
  // The mane: locks like flames, an outer ring and an inner, shorter below
  // where the chin is.
  void lock(double a, double r0, double r1, double width, double bend) {
    final d = ui.Offset(math.cos(a), math.sin(a));
    final n = ui.Offset(-d.dy, d.dx);
    final base = o + d * r0;
    final tip = o + d * r1 + n * bend;
    final mid = o + d * (r0 + (r1 - r0) * .45);
    final path = ui.Path()
      ..moveTo((base + n * width * .6).dx, (base + n * width * .6).dy)
      ..quadraticBezierTo(
        (mid + n * (width + bend * .4)).dx,
        (mid + n * (width + bend * .4)).dy,
        tip.dx,
        tip.dy,
      )
      ..quadraticBezierTo(
        (mid - n * (width - bend * .4)).dx,
        (mid - n * (width - bend * .4)).dy,
        (base - n * width * .6).dx,
        (base - n * width * .6).dy,
      )
      ..close();
    _relief(c, path, o, r1);
    final mid2 = o + d * ((r0 + r1) / 2) + n * bend * .5;
    c.drawPath(
      ui.Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(mid2.dx, mid2.dy, tip.dx, tip.dy),
      _ink(1, .45),
    );
  }

  double reach(double a, double full) => full - 24 * math.max(0, math.sin(a));
  // The mane's depth behind the locks, so no field shows through.
  c.drawCircle(o, 70, _fill(const ui.Color(0xFF7A5418)));
  const outer = 34, inner = 28;
  for (var i = 0; i < outer; i++) {
    final a = i * 2 * math.pi / outer;
    lock(a, 52, reach(a, 92), 11, i.isEven ? 7 : -7);
  }
  for (var i = 0; i < inner; i++) {
    final a = (i + .5) * 2 * math.pi / inner;
    lock(a, 40, reach(a, 78), 10, i.isEven ? -6 : 6);
  }
  // Ears, half in the mane.
  _sides((s) {
    _reliefOval(c, 128 + s * 44, 70, 26, 24);
    _ovalOf(c, _goldLo, 128 + s * 44, 72, 13, 12);
  });
  final head = ui.Path()
    ..moveTo(128, 62)
    ..cubicTo(160, 62, 178, 82, 176, 106)
    ..cubicTo(175, 126, 166, 138, 160, 150)
    ..cubicTo(154, 168, 142, 178, 128, 180)
    ..cubicTo(114, 178, 102, 168, 96, 150)
    ..cubicTo(90, 138, 81, 126, 80, 106)
    ..cubicTo(78, 82, 96, 62, 128, 62)
    ..close();
  _relief(c, head, const ui.Offset(128, 116), 60);
  // Fur on the brow and cheeks.
  _sides((s) {
    for (var i = 0; i < 5; i++) {
      final y = 112.0 + i * 8;
      c.drawLine(
        ui.Offset(128 + s * (36 - i), y),
        ui.Offset(128 + s * (46 - i * 1.5), y + 6),
        _ink(1, .4),
      );
    }
    for (var i = 0; i < 4; i++) {
      c.drawLine(
        ui.Offset(128 + s * (14 + i * 7), 74.0 + i),
        ui.Offset(128 + s * (16 + i * 8), 66.0 + i * 2),
        _ink(.9, .35),
      );
    }
  });
  // The heavy brow and the furrows between.
  _sides((s) {
    c
      ..drawPath(
        ui.Path()
          ..moveTo(128 + s * 6, 93)
          ..quadraticBezierTo(128 + s * 24, 80, 128 + s * 44, 92),
        _ink(3.2, .9),
      )
      ..drawPath(
        ui.Path()
          ..moveTo(128 + s * 8, 89)
          ..quadraticBezierTo(128 + s * 24, 77, 128 + s * 42, 87),
        _shine(2, .55),
      );
    _almond(c, 128 + s * 24, 101, 20, 8, .28, s);
  });
  c
    ..drawLine(
      const ui.Offset(123, 88),
      const ui.Offset(125, 74),
      _ink(1.4, .55),
    )
    ..drawLine(
      const ui.Offset(133, 88),
      const ui.Offset(131, 74),
      _ink(1.4, .55),
    );
  // The broad bridge of the nose.
  c
    ..drawLine(
      const ui.Offset(120, 98),
      const ui.Offset(115, 128),
      _ink(1.4, .5),
    )
    ..drawLine(
      const ui.Offset(136, 98),
      const ui.Offset(141, 128),
      _ink(1.4, .5),
    )
    ..drawLine(
      const ui.Offset(128, 92),
      const ui.Offset(128, 124),
      _shine(6, .45),
    );
  // Whisker pads, then the nose over them.
  _sides((s) {
    _reliefOval(c, 128 + s * 13, 155, 30, 22);
    for (var i = 0; i < 3; i++) {
      for (var j = 0; j < 3; j++) {
        c.drawCircle(
          ui.Offset(128 + s * (8 + j * 6), 150 + i * 5.0),
          1.1,
          _fill(_goldDeep),
        );
      }
    }
  });
  final nose = ui.Path()
    ..moveTo(111, 126)
    ..quadraticBezierTo(128, 119, 145, 126)
    ..quadraticBezierTo(142, 136, 134, 141)
    ..quadraticBezierTo(128, 146, 122, 141)
    ..quadraticBezierTo(114, 136, 111, 126)
    ..close();
  c
    ..drawPath(nose, _fill(const ui.Color(0xFF5A3C12)))
    ..drawPath(
      ui.Path()
        ..moveTo(116, 126)
        ..quadraticBezierTo(128, 122, 140, 126),
      _shine(2, .5),
    )
    ..drawLine(const ui.Offset(128, 144), const ui.Offset(128, 152), _ink(2))
    ..drawPath(
      ui.Path()
        ..moveTo(104, 160)
        ..quadraticBezierTo(116, 171, 128, 162)
        ..quadraticBezierTo(140, 171, 152, 160),
      _ink(2.2),
    );
  _reliefOval(c, 128, 173, 22, 11);
}

void _manFace(ui.Canvas c) {
  // Hair, falling in locks to either side.
  _reliefOval(c, 128, 96, 114, 104);
  _sides((s) {
    final lock = ui.Path()
      ..moveTo(128 + s * 44, 88)
      ..cubicTo(128 + s * 58, 118, 128 + s * 56, 150, 128 + s * 51, 168)
      ..lineTo(128 + s * 40, 166)
      ..cubicTo(128 + s * 44, 148, 128 + s * 45, 120, 128 + s * 34, 100)
      ..close();
    _relief(c, lock, ui.Offset(128 + s * 48, 130), 44);
    for (var y = 104.0; y < 164; y += 7) {
      c.drawPath(
        ui.Path()
          ..moveTo(128 + s * 40, y)
          ..quadraticBezierTo(128 + s * 47, y - 4, 128 + s * 54, y + 1),
        _ink(1, .55),
      );
    }
    _curl(c, 128 + s * 46, 170, 6);
    _reliefOval(c, 128 + s * 38, 112, 12, 22);
  });
  final face = ui.Path()
    ..moveTo(128, 70)
    ..cubicTo(150, 70, 163, 86, 163, 108)
    ..cubicTo(163, 130, 155, 150, 142, 162)
    ..lineTo(114, 162)
    ..cubicTo(101, 150, 93, 130, 93, 108)
    ..cubicTo(93, 86, 106, 70, 128, 70)
    ..close();
  _relief(c, face, const ui.Offset(128, 112), 46);
  // A fringe of curls over the brow.
  for (var x = 98.0; x <= 158; x += 10) {
    final d = (x - 128) / 30;
    _curl(c, x, 75 + d * d * 6, 5.5);
  }
  // Brows, eyes, the straight nose.
  _sides((s) {
    c.drawPath(
      ui.Path()
        ..moveTo(128 + s * 7, 93)
        ..quadraticBezierTo(128 + s * 20, 86, 128 + s * 32, 92),
      _ink(2.4),
    );
    _almond(c, 128 + s * 19, 102, 16, 6, .06, s);
    c.drawPath(
      ui.Path()
        ..moveTo(128 + s * 12, 108)
        ..quadraticBezierTo(128 + s * 19, 111, 128 + s * 26, 108),
      _ink(.9, .35),
    );
  });
  c
    ..drawLine(
      const ui.Offset(124, 98),
      const ui.Offset(121, 124),
      _ink(1.3, .5),
    )
    ..drawLine(
      const ui.Offset(130, 96),
      const ui.Offset(132, 122),
      _shine(3, .55),
    )
    ..drawPath(
      ui.Path()
        ..moveTo(119, 125)
        ..quadraticBezierTo(122, 131, 128, 130)
        ..quadraticBezierTo(134, 131, 137, 125),
      _ink(1.6),
    );
  // The beard in rows of curls, leaving the lips.
  final beard = ui.Path()
    ..moveTo(94, 118)
    ..cubicTo(96, 150, 104, 176, 128, 196)
    ..cubicTo(152, 176, 160, 150, 162, 118)
    ..cubicTo(156, 138, 147, 150, 140, 150)
    ..quadraticBezierTo(128, 156, 116, 150)
    ..cubicTo(109, 150, 100, 138, 94, 118)
    ..close();
  _relief(c, beard, const ui.Offset(128, 160), 40);
  for (var y = 156.0; y < 192; y += 8) {
    final half = 30 * (1 - (y - 150) / 50) + 4;
    final n = (half * 2 / 9).floor();
    for (var i = 0; i <= n; i++) {
      final x = 128 - half + i * (half * 2 / math.max(1, n));
      _curl(c, x, y + (i.isEven ? 0 : 2), 3.6);
    }
  }
  _sides((s) {
    for (var i = 0; i < 4; i++) {
      final y = 124.0 + i * 7;
      c.drawLine(
        ui.Offset(128 + s * (33 - i * 1.5), y),
        ui.Offset(128 + s * (30 - i * 2), y + 6),
        _ink(1, .5),
      );
    }
  });
  // Lips, and the moustache over them.
  _reliefOval(c, 128, 147, 16, 6);
  c.drawLine(const ui.Offset(120, 143), const ui.Offset(136, 143), _ink(1.5));
  _sides((s) {
    final m = ui.Path()
      ..moveTo(128, 136)
      ..cubicTo(128 + s * 10, 132, 128 + s * 20, 136, 128 + s * 24, 146)
      ..cubicTo(128 + s * 14, 141, 128 + s * 6, 141, 128, 140)
      ..close();
    _relief(c, m, ui.Offset(128 + s * 12, 138), 14);
  });
}

void _oxFace(ui.Canvas c) {
  // Horns, out and up, ringed at the base.
  _sides((s) {
    final horn = ui.Path()
      ..moveTo(128 + s * 30, 78)
      ..cubicTo(128 + s * 58, 84, 128 + s * 76, 64, 128 + s * 64, 42)
      ..cubicTo(128 + s * 60, 60, 128 + s * 48, 68, 128 + s * 30, 64)
      ..close();
    c
      ..drawPath(
        horn,
        ui.Paint()
          ..shader = ui.Gradient.linear(
            ui.Offset(128 + s * 30, 72),
            ui.Offset(128 + s * 64, 42),
            const [_goldMid, _ivory, ui.Color(0xFF9C8460)],
            const [0, .6, 1],
          ),
      )
      ..drawPath(horn, _ink(1.2, .6));
    for (var i = 0; i < 3; i++) {
      final x = 128 + s * (38 + i * 6);
      c.drawLine(
        ui.Offset(x, 66 + i * .5),
        ui.Offset(x + s * 2, 79.0 - i),
        _ink(1, .4),
      );
    }
  });
  // Ears, out beneath the horns.
  _sides((s) {
    final ear = ui.Path()
      ..moveTo(128 + s * 36, 86)
      ..quadraticBezierTo(128 + s * 62, 74, 128 + s * 78, 96)
      ..quadraticBezierTo(128 + s * 58, 106, 128 + s * 36, 98)
      ..close();
    _relief(c, ear, ui.Offset(128 + s * 56, 92), 22);
    c.drawPath(
      ui.Path()
        ..moveTo(128 + s * 42, 92)
        ..quadraticBezierTo(128 + s * 58, 88, 128 + s * 70, 95),
      _ink(1.4, .6),
    );
  });
  final head = ui.Path()
    ..moveTo(128, 62)
    ..cubicTo(150, 62, 166, 70, 168, 86)
    ..cubicTo(170, 104, 160, 118, 154, 132)
    ..cubicTo(150, 146, 152, 160, 156, 172)
    ..cubicTo(158, 190, 140, 196, 128, 196)
    ..cubicTo(116, 196, 98, 190, 100, 172)
    ..cubicTo(104, 160, 106, 146, 102, 132)
    ..cubicTo(96, 118, 86, 104, 88, 86)
    ..cubicTo(90, 70, 106, 62, 128, 62)
    ..close();
  _relief(c, head, const ui.Offset(128, 120), 62);
  // The long face: its ridge and folds.
  c
    ..drawLine(
      const ui.Offset(128, 88),
      const ui.Offset(128, 152),
      _shine(7, .35),
    )
    ..drawLine(
      const ui.Offset(117, 112),
      const ui.Offset(114, 150),
      _ink(1.2, .4),
    )
    ..drawLine(
      const ui.Offset(139, 112),
      const ui.Offset(142, 150),
      _ink(1.2, .4),
    );
  // Eyes set to the sides, under heavy lids.
  _sides((s) {
    _reliefOval(c, 128 + s * 31, 101, 26, 17);
    _almond(c, 128 + s * 31, 102, 18, 8, -.18, s);
    for (var i = 0; i < 2; i++) {
      c.drawPath(
        ui.Path()
          ..moveTo(128 + s * 22, 112 + i * 5)
          ..quadraticBezierTo(
            128 + s * 30,
            116 + i * 5,
            128 + s * 38,
            112 + i * 5,
          ),
        _ink(.9, .35),
      );
    }
  });
  // The curly forelock between the horns.
  for (final (x, y) in [
    (114.0, 72.0),
    (128.0, 68.0),
    (142.0, 72.0),
    (121.0, 81.0),
    (135.0, 81.0),
    (128.0, 90.0),
  ]) {
    _curl(c, x, y, 6.5);
  }
  // The broad wet muzzle, its nostrils and lip.
  _reliefOval(c, 128, 174, 60, 40);
  _sides((s) {
    c.drawPath(
      ui.Path()
        ..moveTo(128 + s * 7, 168)
        ..quadraticBezierTo(128 + s * 22, 158, 128 + s * 24, 172)
        ..quadraticBezierTo(128 + s * 21, 182, 128 + s * 12, 178)
        ..quadraticBezierTo(128 + s * 16, 172, 128 + s * 7, 168)
        ..close(),
      _fill(const ui.Color(0xFF4A3010)),
    );
  });
  c
    ..drawLine(
      const ui.Offset(128, 170),
      const ui.Offset(128, 186),
      _ink(1.2, .5),
    )
    ..drawPath(
      ui.Path()
        ..moveTo(106, 186)
        ..quadraticBezierTo(128, 195, 150, 186),
      _ink(1.8),
    );
}

/// The eagle's head in profile, looking to the right: front on, an eagle
/// reads as an owl.
void _eagleFace(ui.Canvas c) {
  final head = ui.Path()
    ..moveTo(84, 196)
    ..cubicTo(70, 160, 66, 110, 92, 80)
    ..cubicTo(112, 58, 150, 58, 168, 74)
    ..cubicTo(176, 82, 180, 90, 182, 96)
    ..lineTo(178, 120)
    ..cubicTo(168, 134, 160, 150, 156, 172)
    ..cubicTo(154, 184, 150, 192, 146, 198)
    ..close();
  _relief(c, head, const ui.Offset(124, 120), 70);
  // Small feathers on the crown and cheek, long hackles down the neck.
  for (var y = 66.0; y < 194; y += 7) {
    final shift = (y ~/ 7).isEven ? 0.0 : 5.0;
    for (var x = 72.0 + shift; x < 180; x += 10) {
      if (!head.contains(ui.Offset(x, y + 4))) continue;
      if ((x - 152).abs() < 16 && (y - 100).abs() < 14) continue;
      if (y < 128) {
        c.drawPath(
          ui.Path()
            ..moveTo(x - 5, y)
            ..quadraticBezierTo(x, y + 5, x + 5, y),
          _ink(.9, .4),
        );
      } else {
        c.drawPath(
          ui.Path()
            ..moveTo(x - 4, y - 2)
            ..quadraticBezierTo(x - 3, y + 6, x - 1, y + 11)
            ..quadraticBezierTo(x + 2, y + 6, x + 4, y - 2),
          _ink(.9, .45),
        );
      }
    }
  }
  // The brow overhanging the eye, and the gape running back beneath it.
  final brow = ui.Path()
    ..moveTo(128, 88)
    ..quadraticBezierTo(152, 74, 182, 92)
    ..quadraticBezierTo(160, 92, 136, 100)
    ..close();
  _relief(c, brow, const ui.Offset(156, 88), 26);
  c
    ..drawPath(
      ui.Path()
        ..moveTo(136, 100)
        ..quadraticBezierTo(160, 92, 182, 93),
      _ink(2.4),
    )
    ..drawPath(
      ui.Path()
        ..moveTo(180, 120)
        ..quadraticBezierTo(162, 126, 146, 116),
      _ink(1.8, .8),
    );
  const eye = ui.Offset(154, 103);
  c
    ..drawCircle(eye, 9, _fill(const ui.Color(0xFFF2C25A)))
    ..drawCircle(eye, 9, _ink(1.6))
    ..drawCircle(eye.translate(1.5, 0), 4.8, _fill(const ui.Color(0xFF1E1406)))
    ..drawCircle(eye.translate(0, -2.5), 1.5, _fill(_goldHi));
  // The cere and its nostril, then the hooked beak.
  final cere = ui.Path()
    ..moveTo(176, 88)
    ..quadraticBezierTo(184, 90, 187, 98)
    ..lineTo(183, 120)
    ..lineTo(176, 120)
    ..close();
  c
    ..drawPath(cere, _fill(const ui.Color(0xFFE8C86E)))
    ..drawPath(cere, _ink(1, .6))
    ..drawOval(
      ui.Rect.fromCenter(
        center: const ui.Offset(182, 103),
        width: 5,
        height: 3,
      ),
      _fill(_goldDeep),
    );
  final upper = ui.Path()
    ..moveTo(185, 90)
    ..cubicTo(204, 90, 220, 104, 216, 124)
    ..cubicTo(214, 136, 208, 144, 200, 149)
    ..cubicTo(204, 138, 204, 128, 196, 122)
    ..lineTo(181, 120)
    ..close();
  final lower = ui.Path()
    ..moveTo(181, 120)
    ..lineTo(196, 122)
    ..cubicTo(200, 128, 198, 134, 192, 136)
    ..quadraticBezierTo(184, 132, 177, 124)
    ..close();
  c
    ..drawPath(lower, _fill(const ui.Color(0xFFB8903E)))
    ..drawPath(lower, _ink(1, .7))
    ..drawPath(
      upper,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          const ui.Offset(186, 92),
          const ui.Offset(204, 148),
          const [_ivory, ui.Color(0xFFD9B864), ui.Color(0xFF5E4418)],
          const [0, .5, 1],
        ),
    )
    ..drawPath(upper, _ink(1.2, .75))
    ..drawPath(
      ui.Path()
        ..moveTo(190, 94)
        ..quadraticBezierTo(209, 100, 212, 120),
      _shine(2.5, .7),
    );
}

void _ovalOf(
  ui.Canvas c,
  ui.Color colour,
  double x,
  double y,
  double w,
  double h, [
  double turn = 0,
]) {
  c
    ..save()
    ..translate(x, y)
    ..rotate(turn)
    ..drawOval(
      ui.Rect.fromCenter(center: ui.Offset.zero, width: w, height: h),
      _fill(colour),
    )
    ..restore();
}

const _cream = ui.Color(0xFFF4E9CF);

/// A tribe's sign: its field, the device drawn for it, and its name.
void _banner(ui.Canvas canvas, CampTribe tribe) {
  _weave(canvas, ui.Color(tribe.colour), const ui.Color(0x18000000), 4);
  canvas.drawRect(
    const ui.Rect.fromLTWH(10, 10, 236, 236),
    ui.Paint()
      ..color = _cream.withValues(alpha: .85)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 6,
  );
  canvas
    ..save()
    // The device in the upper part, within the border.
    ..translate(36, 16)
    ..scale(184 / 256);
  _emblem(canvas, tribe.id);
  canvas.restore();
  final builder =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            textAlign: ui.TextAlign.center,
            textDirection: ui.TextDirection.rtl,
            fontFamily: 'Cardo',
            fontSize: 40,
            maxLines: 1,
          ),
        )
        ..pushStyle(ui.TextStyle(color: _cream, fontFamily: 'Cardo'))
        ..addText(tribe.hebrew);
  final paragraph = builder.build()
    ..layout(const ui.ParagraphConstraints(width: 236));
  canvas.drawParagraph(paragraph, ui.Offset(10, 238 - paragraph.height));
  paragraph.dispose();
}

ui.Paint _stroke(double w) => ui.Paint()
  ..color = _cream
  ..style = ui.PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = ui.StrokeCap.round
  ..strokeJoin = ui.StrokeJoin.round;

void _limb(ui.Canvas c, double x0, double y0, double x1, double y1, double w) =>
    c.drawLine(ui.Offset(x0, y0), ui.Offset(x1, y1), _stroke(w));

void _oval(
  ui.Canvas c,
  double x,
  double y,
  double w,
  double h, [
  double turn = 0,
]) {
  c
    ..save()
    ..translate(x, y)
    ..rotate(turn)
    ..drawOval(
      ui.Rect.fromCenter(center: ui.Offset.zero, width: w, height: h),
      _fill(_cream),
    )
    ..restore();
}

void _curve(ui.Canvas c, List<double> p, double w) {
  final path = ui.Path()..moveTo(p[0], p[1]);
  if (p.length == 6) {
    path.quadraticBezierTo(p[2], p[3], p[4], p[5]);
  } else {
    path.cubicTo(p[2], p[3], p[4], p[5], p[6], p[7]);
  }
  c.drawPath(path, _stroke(w));
}

void _shape(ui.Canvas c, List<double> p) {
  final path = ui.Path()..moveTo(p[0], p[1]);
  for (var i = 2; i + 1 < p.length; i += 2) {
    path.lineTo(p[i], p[i + 1]);
  }
  c.drawPath(path..close(), _fill(_cream));
}

/// The device drawn on a tribe's sign, in a 256 square, standing at about
/// 190: what Jacob's and Moses' blessings liken the tribe to (Genesis 49;
/// Deuteronomy 33). Beasts face right.
void _emblem(ui.Canvas c, String tribe) {
  switch (tribe) {
    case 'judah' || 'gad':
      // A lion; for Gad a lioness, without the mane.
      final mane = tribe == 'judah';
      _oval(c, 118, 120, 116, 52);
      for (final (x0, x1) in [(80.0, 76.0), (96.0, 100.0)]) {
        _limb(c, x0, 128, x1, 186, 14);
      }
      for (final (x0, x1) in [(146.0, 144.0), (162.0, 168.0)]) {
        _limb(c, x0, 128, x1, 186, 14);
      }
      _curve(c, [64, 112, 30, 120, 34, 82], 6);
      _oval(c, 34, 76, 14, 18);
      final hy = mane ? 92.0 : 86.0;
      if (mane) _oval(c, 172, 96, 64, 72);
      _limb(c, 160, 112, 180, hy, 26);
      _oval(c, 186, hy, 38, 32);
      _oval(c, 204, hy + 8, 24, 16);
      _oval(c, 178, hy - 18, 10, 12);
    case 'issachar':
      // A strong ass couching down between two burdens.
      c
        ..drawRRect(
          ui.RRect.fromLTRBR(20, 104, 58, 188, const ui.Radius.circular(6)),
          _fill(_cream),
        )
        ..drawRRect(
          ui.RRect.fromLTRBR(212, 118, 244, 188, const ui.Radius.circular(6)),
          _fill(_cream),
        );
      _oval(c, 124, 160, 98, 44);
      _oval(c, 98, 184, 40, 12);
      _oval(c, 148, 186, 44, 12);
      _limb(c, 158, 150, 176, 112, 18);
      _oval(c, 186, 104, 40, 20, .5);
      _oval(c, 170, 82, 8, 30, -.2);
      _oval(c, 179, 82, 8, 30, .1);
      _limb(c, 76, 154, 66, 176, 4);
      _limb(c, 58, 140, 100, 140, 3);
      _limb(c, 150, 146, 212, 146, 3);
    case 'zebulun':
      // A ship: "a haven of ships".
      _shape(c, [36, 140, 220, 140, 196, 172, 58, 172]);
      _limb(c, 128, 140, 128, 40, 6);
      c.drawPath(
        ui.Path()
          ..moveTo(80, 52)
          ..lineTo(176, 52)
          ..quadraticBezierTo(166, 92, 176, 128)
          ..lineTo(80, 128)
          ..quadraticBezierTo(90, 92, 80, 52)
          ..close(),
        _fill(_cream),
      );
      _wave(c, 192, 8, 6);
    case 'reuben':
      // Waters.
      for (final y in [70.0, 112.0, 154.0]) {
        _wave(c, y, 22, 12);
      }
    case 'simeon':
      // A sword.
      _shape(c, [128, 20, 140, 44, 138, 148, 118, 148, 116, 44]);
      _limb(c, 92, 152, 164, 152, 12);
      _limb(c, 128, 156, 128, 184, 12);
      _oval(c, 128, 192, 20, 20);
    case 'ephraim':
      // A young bull.
      _oval(c, 116, 120, 124, 64);
      _oval(c, 136, 98, 52, 28);
      for (final x in [74.0, 94.0, 140.0, 158.0]) {
        _limb(c, x, 136, x + (x > 120 ? 2 : -2), 186, 16);
      }
      _curve(c, [56, 108, 44, 140, 48, 164], 5);
      _oval(c, 48, 168, 10, 14);
      _limb(c, 170, 112, 186, 120, 30);
      _oval(c, 194, 128, 34, 40, -.3);
      _curve(c, [190, 110, 208, 104, 212, 84], 7);
      _curve(c, [180, 108, 170, 96, 176, 82], 6);
    case 'manasseh':
      // The horns of a wild ox: its head seen from the front.
      c.drawPath(
        ui.Path()
          ..moveTo(96, 112)
          ..quadraticBezierTo(128, 96, 160, 112)
          ..lineTo(148, 186)
          ..quadraticBezierTo(128, 200, 108, 186)
          ..close(),
        _fill(_cream),
      );
      for (final s in [-1.0, 1.0]) {
        _curve(c, [
          128 + s * 26,
          110,
          128 + s * 80,
          110,
          128 + s * 104,
          70,
          128 + s * 84,
          26,
        ], 15);
        _oval(c, 128 + s * 42, 122, 30, 14, s * .4);
      }
    case 'benjamin':
      // A wolf.
      _oval(c, 116, 118, 108, 40);
      for (final (x0, x1) in [
        (78.0, 72.0),
        (92.0, 96.0),
        (142.0, 146.0),
        (154.0, 164.0),
      ]) {
        _limb(c, x0, 126, x1, 188, 9);
      }
      _curve(c, [66, 112, 40, 130, 36, 160], 14);
      _limb(c, 156, 112, 178, 84, 24);
      _oval(c, 184, 80, 30, 22);
      _limb(c, 190, 84, 216, 90, 10);
      _shape(c, [172, 74, 176, 50, 186, 72]);
    case 'dan':
      // A serpent by the way.
      _curve(c, [30, 180, 80, 120, 40, 90, 100, 110], 16);
      _curve(c, [100, 110, 160, 130, 120, 60, 190, 70], 16);
      _oval(c, 198, 68, 34, 22, -.15);
      _limb(c, 212, 66, 226, 62, 2.5);
      _limb(c, 226, 62, 232, 56, 2.5);
      _limb(c, 226, 62, 234, 66, 2.5);
    case 'asher':
      // An olive branch: "let him dip his foot in oil".
      _curve(c, [44, 190, 110, 140, 214, 40], 6);
      // Leaves in pairs, pointing forward along the stem; olives below.
      const stem = -.72;
      for (var i = 0; i < 6; i++) {
        final x = 62.0 + i * 26, y = 174 - i * 24.0;
        for (final s in [-1.0, 1.0]) {
          final a = stem + s * .7;
          _oval(c, x + math.cos(a) * 20, y + math.sin(a) * 20, 38, 11, a);
        }
      }
      for (final (x, y) in [(96.0, 176.0), (148.0, 132.0), (196.0, 86.0)]) {
        _limb(c, x - 8, y - 14, x, y, 2);
        c
          ..drawCircle(ui.Offset(x, y), 10, _fill(_cream))
          ..drawCircle(ui.Offset(x, y), 6.5, _fill(const ui.Color(0xFF1E2410)));
      }
    case 'naphtali':
      // A hind let loose, leaping.
      _oval(c, 118, 110, 96, 38, -.12);
      _limb(c, 84, 118, 52, 150, 8);
      _limb(c, 52, 150, 34, 178, 6);
      _limb(c, 96, 120, 70, 158, 8);
      _limb(c, 70, 158, 56, 186, 6);
      _limb(c, 146, 112, 178, 140, 8);
      _limb(c, 178, 140, 200, 150, 6);
      _limb(c, 156, 108, 186, 126, 8);
      _limb(c, 186, 126, 208, 128, 6);
      _limb(c, 154, 100, 176, 58, 14);
      _oval(c, 184, 52, 32, 18, .3);
      _oval(c, 172, 34, 8, 24, -.4);
      _oval(c, 180, 34, 8, 24, -.1);
      _oval(c, 70, 100, 12, 18, -.6);
  }
}

/// A row of waves across the square at [y].
void _wave(ui.Canvas c, double y, double amplitude, double width) {
  final path = ui.Path()..moveTo(24, y);
  for (var x = 24.0; x < 232; x += 52) {
    path
      ..quadraticBezierTo(x + 13, y - amplitude, x + 26, y)
      ..quadraticBezierTo(x + 39, y + amplitude, x + 52, y);
  }
  c.drawPath(path, _stroke(width));
}

// One bay of the Dome of the Rock. The tile colours and lattice suggest
// the surface at walking distance without reproducing inscriptions.
void _tiledBay(ui.Canvas c, bool window) {
  void band(double y, double h, int color) =>
      c.drawRect(ui.Rect.fromLTWH(0, y, 256, h), _fill(ui.Color(color)));
  band(0, 256, 0xff24508c);
  final turquoise = _fill(const ui.Color(0xff48a7ac));
  final ivory = _fill(const ui.Color(0xffe2dfc9));
  for (var x = 0.0; x <= 256; x += 16) {
    for (var y = 0.0; y <= 256; y += 8) {
      c.drawOval(
        ui.Rect.fromCenter(center: ui.Offset(x, y), width: 12, height: 6),
        turquoise,
      );
      c.drawOval(
        ui.Rect.fromCenter(center: ui.Offset(x, y), width: 5, height: 2.5),
        ivory,
      );
    }
  }
  band(10, 27, 0xff17386f);
  band(7, 3, 0xffe5d3a4);
  band(37, 3, 0xffe5d3a4);
  band(235, 8, 0xff17386f);
  for (var x = 8.0; x < 256; x += 16) {
    c.drawOval(
      ui.Rect.fromCenter(center: ui.Offset(x, 24), width: 11, height: 11),
      turquoise,
    );
  }
  void arch(double inset, int color) {
    final left = 30 + inset, right = 256 - left;
    c.drawPath(
      ui.Path()
        ..moveTo(left, 224 - inset / 2)
        ..lineTo(left, 107)
        ..quadraticBezierTo(left, 74 + inset / 2, 128, 51 + inset / 2)
        ..quadraticBezierTo(right, 74 + inset / 2, right, 107)
        ..lineTo(right, 224 - inset / 2)
        ..close(),
      _fill(ui.Color(color)),
    );
  }

  arch(0, 0xff17386f);
  arch(7, 0xffe4d9b8);
  arch(14, 0xff348a9c);
  arch(22, window ? 0xff172c45 : 0xff24508c);
  for (var y = 78.0; y < 210; y += 7) {
    final span = math.min(69.0, (y - 67) * 1.8);
    for (var x = 128 - span; x <= 128 + span; x += 14) {
      c.drawOval(
        ui.Rect.fromCenter(center: ui.Offset(x, y), width: 6, height: 3),
        window ? ivory : turquoise,
      );
    }
  }
}
