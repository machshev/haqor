// The tabernacle's texture atlas, painted once at run time: the woven
// cherubim of the linen and the veil, the embroidered screens, the goat-hair
// weave, the skins and the ground. Each [Tex] cell is a square of
// [atlasCell] pixels; the mesh's vertex colours tint them.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'camp.dart';
import 'scene.dart';

const _blue = ui.Color(0xFF2F4FA2);
const _purple = ui.Color(0xFF6B2D7B);
const _scarlet = ui.Color(0xFFB3202A);
const _linen = ui.Color(0xFFF4EFE2);
const _gold = ui.Color(0xFFD6A93A);

ui.Image? _atlas;

/// The atlas, painted on first use.
ui.Image tabernacleAtlas() => _atlas ??= _paintAtlas();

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

/// A cherub as a woven figure: the text gives no form in Exodus, so a
/// winged figure, wings spread up, in the threads' colours.
void _cherub(
  ui.Canvas canvas,
  ui.Offset at,
  double s, {
  required ui.Color body,
  required ui.Color wing,
  bool facingLeft = false,
}) {
  canvas.save();
  canvas.translate(at.dx, at.dy);
  if (facingLeft) canvas.scale(-1, 1);
  canvas.scale(s / 100);
  final wings = ui.Path()
    ..moveTo(-4, -8)
    ..quadraticBezierTo(-40, -60, -62, -78)
    ..quadraticBezierTo(-36, -38, -30, 6)
    ..quadraticBezierTo(-16, -2, -4, 6)
    ..close()
    ..moveTo(4, -8)
    ..quadraticBezierTo(40, -64, 66, -76)
    ..quadraticBezierTo(42, -34, 34, 8)
    ..quadraticBezierTo(18, -2, 4, 6)
    ..close();
  canvas.drawPath(wings, _fill(wing));
  final feathers = ui.Paint()
    ..color = const ui.Color(0x66FFFFFF)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 2;
  for (var i = 0; i < 4; i++) {
    canvas.drawLine(
      ui.Offset(-12 - i * 10, -10 - i * 12),
      ui.Offset(-26 - i * 8, 2 - i * 9),
      feathers,
    );
    canvas.drawLine(
      ui.Offset(12 + i * 10, -10 - i * 12),
      ui.Offset(28 + i * 8, 2 - i * 9),
      feathers,
    );
  }
  final figure = ui.Path()
    ..moveTo(-10, -6)
    ..lineTo(10, -6)
    ..lineTo(14, 52)
    ..lineTo(4, 52)
    ..lineTo(0, 20)
    ..lineTo(-4, 52)
    ..lineTo(-14, 52)
    ..close();
  canvas.drawPath(figure, _fill(body));
  canvas.drawCircle(const ui.Offset(0, -18), 10, _fill(body));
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
    case Tex.solid:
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
      );
      canvas.drawCircle(const ui.Offset(128, 100), 7, _fill(_purple));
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
        wing: _gold.withValues(alpha: .85),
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
    case Tex.sand:
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, 256, 256),
        _fill(const ui.Color(0xFFD9C29A)),
      );
      _noise(canvas, 31, const ui.Color(0x228A6A3A), 500, 3);
      _noise(canvas, 32, const ui.Color(0x18FFFFFF), 300, 2.5);
    case Tex.wood:
      canvas.drawRect(
        const ui.Rect.fromLTWH(0, 0, 256, 256),
        _fill(const ui.Color(0xFF9A6B3F)),
      );
      final grain = ui.Paint()
        ..color = const ui.Color(0x33331A08)
        ..strokeWidth = 2;
      for (var x = 4.0; x < 256; x += 11) {
        canvas.drawLine(ui.Offset(x, 0), ui.Offset(x + 6, 256), grain);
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
    default:
      _banner(canvas, campTribes.firstWhere((t) => t.banner == tex));
  }
}

const _faceGold = ui.Color(0xFFE0B24A);
const _faceShade = ui.Color(0xFFB0812A);
const _faceLine = ui.Color(0xFF4A3410);

/// A face of the living creatures (Ezekiel 1:10), seen from the front, in
/// gold on a field like the sapphire under the throne (1:26), with its
/// Hebrew beneath. The cell is mapped onto a disc, so its corners are not
/// seen.
void _faceRoundel(ui.Canvas c, Tex tex) {
  c.drawRect(
    const ui.Rect.fromLTWH(0, 0, 256, 256),
    _fill(const ui.Color(0xFF1C2C66)),
  );
  final ring = ui.Paint()
    ..color = _faceGold
    ..style = ui.PaintingStyle.stroke;
  c
    ..drawCircle(const ui.Offset(128, 128), 122, ring..strokeWidth = 8)
    ..drawCircle(const ui.Offset(128, 128), 110, ring..strokeWidth = 2.5);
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
            fontSize: 30,
            maxLines: 1,
          ),
        )
        ..pushStyle(ui.TextStyle(color: _faceGold, fontFamily: 'Cardo'))
        ..addText(word);
  final paragraph = builder.build()
    ..layout(const ui.ParagraphConstraints(width: 256));
  c.drawParagraph(paragraph, ui.Offset(0, 226 - paragraph.height));
  paragraph.dispose();
}

ui.Paint _line(double w) => ui.Paint()
  ..color = _faceLine
  ..style = ui.PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = ui.StrokeCap.round
  ..strokeJoin = ui.StrokeJoin.round;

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

/// Two eyes, mirrored about the middle, at [dx] out and [y] down.
void _eyes(ui.Canvas c, double dx, double y, double size) {
  for (final s in [-1.0, 1.0]) {
    _ovalOf(c, _faceLine, 128 + s * dx, y, size * 1.6, size);
  }
}

void _lionFace(ui.Canvas c) {
  // The mane, in points round the head.
  final mane = ui.Path();
  const points = 18;
  for (var i = 0; i <= points * 2; i++) {
    final a = i * math.pi / points - math.pi / 2;
    final r = i.isEven ? 84.0 : 64.0;
    final p = ui.Offset(128 + math.cos(a) * r, 108 + math.sin(a) * r);
    i == 0 ? mane.moveTo(p.dx, p.dy) : mane.lineTo(p.dx, p.dy);
  }
  c.drawPath(mane..close(), _fill(_faceShade));
  for (final s in [-1.0, 1.0]) {
    _ovalOf(c, _faceGold, 128 + s * 40, 58, 24, 22);
    _ovalOf(c, _faceShade, 128 + s * 40, 60, 12, 11);
  }
  _ovalOf(c, _faceGold, 128, 112, 100, 112);
  _eyes(c, 22, 96, 9);
  // Brows, the nose's bridge and its broad end, the muzzle and mouth.
  for (final s in [-1.0, 1.0]) {
    c.drawLine(
      ui.Offset(128 + s * 12, 86),
      ui.Offset(128 + s * 34, 82),
      _line(3.5),
    );
    _ovalOf(c, const ui.Color(0xFFEAC56C), 128 + s * 15, 140, 32, 24);
  }
  c.drawPath(
    ui.Path()
      ..moveTo(114, 118)
      ..lineTo(142, 118)
      ..lineTo(128, 132)
      ..close(),
    _fill(_faceLine),
  );
  c.drawPath(
    ui.Path()
      ..moveTo(128, 132)
      ..lineTo(128, 146)
      ..moveTo(110, 152)
      ..quadraticBezierTo(128, 160, 146, 152),
    _line(3),
  );
}

void _manFace(ui.Canvas c) {
  // Hair and beard, then the face within them.
  _ovalOf(c, _faceShade, 128, 92, 108, 96);
  c.drawPath(
    ui.Path()
      ..moveTo(78, 108)
      ..quadraticBezierTo(80, 180, 128, 192)
      ..quadraticBezierTo(176, 180, 178, 108)
      ..close(),
    _fill(_faceShade),
  );
  for (final s in [-1.0, 1.0]) {
    _ovalOf(c, _faceGold, 128 + s * 44, 112, 14, 26);
  }
  _ovalOf(c, _faceGold, 128, 112, 84, 104);
  // The beard over the jaw, leaving the mouth.
  c.drawPath(
    ui.Path()
      ..moveTo(86, 124)
      ..quadraticBezierTo(92, 176, 128, 184)
      ..quadraticBezierTo(164, 176, 170, 124)
      ..quadraticBezierTo(156, 150, 128, 148)
      ..quadraticBezierTo(100, 150, 86, 124)
      ..close(),
    _fill(_faceShade),
  );
  _eyes(c, 18, 104, 7);
  for (final s in [-1.0, 1.0]) {
    c.drawLine(
      ui.Offset(128 + s * 10, 92),
      ui.Offset(128 + s * 28, 92),
      _line(3),
    );
  }
  c.drawPath(
    ui.Path()
      ..moveTo(126, 104)
      ..lineTo(122, 128)
      ..lineTo(132, 130),
    _line(2.5),
  );
  c.drawLine(const ui.Offset(116, 140), const ui.Offset(140, 140), _line(3));
}

void _oxFace(ui.Canvas c) {
  // Horns out and up, then ears below them.
  for (final s in [-1.0, 1.0]) {
    c.drawPath(
      ui.Path()
        ..moveTo(128 + s * 26, 72)
        ..cubicTo(128 + s * 58, 78, 128 + s * 80, 66, 128 + s * 66, 46),
      ui.Paint()
        ..color = const ui.Color(0xFFF1DDA8)
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = ui.StrokeCap.round,
    );
    _ovalOf(c, _faceShade, 128 + s * 58, 94, 46, 20, s * .35);
  }
  // The head, broad above and narrowing to the muzzle.
  c.drawPath(
    ui.Path()
      ..moveTo(84, 78)
      ..quadraticBezierTo(128, 56, 172, 78)
      ..lineTo(156, 164)
      ..quadraticBezierTo(128, 176, 100, 164)
      ..close(),
    _fill(_faceGold),
  );
  _ovalOf(c, const ui.Color(0xFFEAC56C), 128, 166, 70, 42);
  for (final s in [-1.0, 1.0]) {
    _ovalOf(c, _faceLine, 128 + s * 32, 102, 12, 9, s * .3);
    _ovalOf(c, _faceLine, 128 + s * 14, 166, 9, 12, s * -.3);
  }
  // A curl of hair on the brow.
  c.drawPath(
    ui.Path()
      ..moveTo(116, 78)
      ..quadraticBezierTo(128, 70, 140, 78)
      ..quadraticBezierTo(128, 90, 120, 82),
    _line(3),
  );
}

void _eagleFace(ui.Canvas c) {
  // Ruff of feathers below, the head over it.
  final ruff = ui.Path();
  const points = 14;
  for (var i = 0; i <= points * 2; i++) {
    final a = math.pi * (.05 + .9 * i / (points * 2));
    final r = i.isEven ? 74.0 : 60.0;
    final p = ui.Offset(128 + math.cos(a) * r, 118 + math.sin(a) * r);
    i == 0 ? ruff.moveTo(p.dx, p.dy) : ruff.lineTo(p.dx, p.dy);
  }
  c.drawPath(ruff..close(), _fill(_faceShade));
  _ovalOf(c, _faceGold, 128, 106, 104, 104);
  // Brows drawn down over the eyes, which are set to the sides.
  for (final s in [-1.0, 1.0]) {
    _ovalOf(c, _faceLine, 128 + s * 30, 98, 13, 13);
    _ovalOf(c, const ui.Color(0xFFF6E3B0), 128 + s * 32, 96, 4, 4);
    c.drawLine(
      ui.Offset(128 + s * 14, 86),
      ui.Offset(128 + s * 46, 82),
      _line(4),
    );
  }
  // The hooked beak, from the brow down past the chin.
  c.drawPath(
    ui.Path()
      ..moveTo(116, 92)
      ..quadraticBezierTo(128, 86, 140, 92)
      ..lineTo(142, 140)
      ..quadraticBezierTo(140, 160, 128, 170)
      ..quadraticBezierTo(116, 160, 114, 140)
      ..close(),
    _fill(const ui.Color(0xFFF1DDA8)),
  );
  c.drawPath(
    ui.Path()
      ..moveTo(128, 100)
      ..lineTo(128, 150)
      ..moveTo(116, 140)
      ..quadraticBezierTo(128, 148, 140, 140),
    _line(2.5),
  );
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
