// The tabernacle's texture atlas, painted once at run time: the woven
// cherubim of the linen and the veil, the embroidered screens, the goat-hair
// weave, the skins and the ground. Each [Tex] cell is a square of
// [atlasCell] pixels; the mesh's vertex colours tint them.

import 'dart:math' as math;
import 'dart:ui' as ui;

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
  final image = picture.toImageSync(atlasSize, atlasSize);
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
  }
}
