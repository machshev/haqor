// The ground's cells of the texture atlas: the loam of the plains, the hill
// country's red earth strewn with limestone, the desert's gravel, the dried
// silt of the rivers' plains, bare limestone, and sand where the sea or the
// wind lays it. Painted once, with the rest, by textures.dart.
//
// Each cell tiles: whatever crosses an edge is drawn again on the far side.
// The mesh's vertex colour tints a cell, so each is painted in its own
// colours, about as bright as the others, and [groundMean] gives the colour
// it averages to, for ground drawn too far off to show its grain.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'scene.dart';

const _full = ui.Rect.fromLTWH(0, 0, 256, 256);

ui.Paint _fill(ui.Color c) => ui.Paint()..color = c;

/// The colour [tex] averages to, as a vertex colour multiplies it.
int groundMean(Tex tex) => switch (tex) {
  Tex.sand => 0xFFD7C39E,
  Tex.earth => 0xFFB7A089,
  Tex.stony => 0xFFB49D88,
  Tex.gravel => 0xFFC4B69C,
  Tex.silt => 0xFFC0B39B,
  Tex.rock => 0xFFC3BCAE,
  _ => 0xFFFFFFFF,
};

/// Draws [draw] at [o], and again across each edge [o] lies within [r] of,
/// so the cell tiles without a seam.
void _wrapped(ui.Offset o, double r, void Function(ui.Offset at) draw) {
  for (final dx in const [-256.0, 0.0, 256.0]) {
    if (o.dx + dx + r < 0 || o.dx + dx - r > 256) continue;
    for (final dy in const [-256.0, 0.0, 256.0]) {
      if (o.dy + dy + r < 0 || o.dy + dy - r > 256) continue;
      draw(o.translate(dx, dy));
    }
  }
}

ui.Offset _at(math.Random rnd) =>
    ui.Offset(rnd.nextDouble() * 256, rnd.nextDouble() * 256);

/// Broad soft patches of [colors], so a cell is not one flat colour.
void _patches(
  ui.Canvas c,
  int seed,
  List<ui.Color> colors,
  int n,
  double size,
) {
  final rnd = math.Random(seed);
  for (var i = 0; i < n; i++) {
    final r = size * (.5 + rnd.nextDouble() * .5);
    final p = _fill(colors[i % colors.length])
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, r * .45);
    _wrapped(_at(rnd), r * 2, (o) => c.drawCircle(o, r, p));
  }
}

/// Fine grains of [colors], up to [size] across.
void _grains(ui.Canvas c, int seed, List<ui.Color> colors, int n, double size) {
  final rnd = math.Random(seed);
  final paints = [for (final col in colors) _fill(col)];
  for (var i = 0; i < n; i++) {
    final r = .4 + rnd.nextDouble() * size / 2;
    final p = paints[rnd.nextInt(paints.length)];
    _wrapped(_at(rnd), r, (o) => c.drawCircle(o, r, p));
  }
}

/// An irregular stone's outline about the origin, [r] across at most,
/// [flat] squashing it.
ui.Path _stoneShape(math.Random rnd, double r, {double flat = .75}) {
  final n = 5 + rnd.nextInt(4);
  final turn = rnd.nextDouble() * math.pi;
  final path = ui.Path();
  for (var k = 0; k < n; k++) {
    final a = turn + 2 * math.pi * (k + rnd.nextDouble() * .5) / n;
    final d = r * (.65 + rnd.nextDouble() * .35);
    final p = ui.Offset(math.cos(a) * d, math.sin(a) * d * flat);
    k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

/// Stones lying on the ground, [minR] to [maxR] across, in [colors]: each
/// with its shadow on the ground to the south-east and its light side to the
/// north-west.
void _stones(
  ui.Canvas c,
  int seed,
  List<ui.Color> colors,
  int n,
  double minR,
  double maxR, {
  double shadow = .35,
}) {
  final rnd = math.Random(seed);
  final shade = _fill(ui.Color.fromARGB((shadow * 255).round(), 40, 28, 18));
  for (var i = 0; i < n; i++) {
    final r = minR + (maxR - minR) * math.pow(rnd.nextDouble(), 2.2).toDouble();
    final shape = _stoneShape(rnd, r);
    final col = colors[rnd.nextInt(colors.length)];
    final tone = rnd.nextDouble() * .16 - .08;
    final body = _fill(
      tone > 0
          ? ui.Color.lerp(col, const ui.Color(0xFFFFFFFF), tone)!
          : ui.Color.lerp(col, const ui.Color(0xFF000000), -tone)!,
    );
    final lit = _fill(const ui.Color(0x30FFFFFF));
    final dim = _fill(const ui.Color(0x26000000));
    final lift = math.max(.8, r * .22);
    _wrapped(_at(rnd), r + lift * 2, (o) {
      c
        ..save()
        ..translate(o.dx + lift, o.dy + lift * 1.3)
        ..drawPath(shape, shade)
        ..restore()
        ..save()
        ..translate(o.dx, o.dy)
        ..drawPath(shape, body)
        ..save()
        ..translate(lift * .35, lift * .45)
        ..scale(.8)
        ..drawPath(shape, dim)
        ..restore()
        ..translate(-lift * .3, -lift * .35)
        ..scale(.55)
        ..drawPath(shape, lit)
        ..restore();
    });
  }
}

/// Short dry stems of [color] in tufts, as on ground that is not walked bare.
void _tufts(ui.Canvas c, int seed, ui.Color color, int n, double size) {
  final rnd = math.Random(seed);
  final p = ui.Paint()
    ..color = color
    ..strokeWidth = 1.1
    ..strokeCap = ui.StrokeCap.round;
  for (var i = 0; i < n; i++) {
    final blades = 4 + rnd.nextInt(6);
    final seed = rnd.nextInt(1 << 30);
    _wrapped(_at(rnd), size, (o) {
      final r = math.Random(seed);
      for (var k = 0; k < blades; k++) {
        final a = -math.pi / 2 + (r.nextDouble() - .5) * 2.4;
        final l = size * (.4 + r.nextDouble() * .6);
        final base = o.translate((r.nextDouble() - .5) * 3, 0);
        c.drawLine(
          base,
          base.translate(math.cos(a) * l, math.sin(a) * l * .6),
          p,
        );
      }
    });
  }
}

/// Hairline cracks wandering from random points, of [color].
void _cracks(
  ui.Canvas c,
  int seed,
  ui.Color color,
  int n,
  double length,
  double width,
) {
  final rnd = math.Random(seed);
  final p = ui.Paint()
    ..color = color
    ..strokeWidth = width
    ..style = ui.PaintingStyle.stroke
    ..strokeJoin = ui.StrokeJoin.round;
  for (var i = 0; i < n; i++) {
    final start = _at(rnd);
    var a = rnd.nextDouble() * 2 * math.pi;
    final path = ui.Path()..moveTo(0, 0);
    var at = ui.Offset.zero;
    final steps = 4 + rnd.nextInt(6);
    for (var k = 0; k < steps; k++) {
      a += (rnd.nextDouble() - .5) * .7;
      at = at.translate(
        math.cos(a) * length / steps,
        math.sin(a) * length / steps,
      );
      path.lineTo(at.dx, at.dy);
    }
    _wrapped(start, length, (o) {
      c
        ..save()
        ..translate(o.dx, o.dy)
        ..drawPath(path, p)
        ..restore();
    });
  }
}

/// Paints [tex], one of the ground's cells.
void paintGroundCell(ui.Canvas c, Tex tex) {
  switch (tex) {
    case Tex.sand:
      _sand(c);
    case Tex.earth:
      _earth(c);
    case Tex.stony:
      _stony(c);
    case Tex.gravel:
      _gravel(c);
    case Tex.silt:
      _silt(c);
    case Tex.rock:
      _rock(c);
    default:
      c.drawRect(_full, _fill(const ui.Color(0xFFFFFFFF)));
  }
}

/// Sand where the sea or the wind lays it: fine, pale, in low ripples.
void _sand(ui.Canvas c) {
  c.drawRect(_full, _fill(const ui.Color(0xFFD9C6A2)));
  _patches(c, 301, const [ui.Color(0x18FFFFFF), ui.Color(0x148A6A3A)], 14, 60);
  final ripple = ui.Paint()
    ..color = const ui.Color(0x1A6E5530)
    ..strokeWidth = 2.2
    ..style = ui.PaintingStyle.stroke;
  final light = ui.Paint()
    ..color = const ui.Color(0x16FFFFFF)
    ..strokeWidth = 1.6
    ..style = ui.PaintingStyle.stroke;
  // Ripples wave across the cell a whole number of times, so they meet
  // themselves at its edges.
  for (var y = 0.0; y < 256; y += 16) {
    final path = ui.Path(), hi = ui.Path();
    for (var x = 0.0; x <= 256; x += 4) {
      final w = math.sin(x / 256 * 2 * math.pi * 3 + y * .3) * 3;
      x == 0 ? path.moveTo(x, y + w) : path.lineTo(x, y + w);
      x == 0 ? hi.moveTo(x, y + w - 2.5) : hi.lineTo(x, y + w - 2.5);
    }
    c
      ..drawPath(path, ripple)
      ..drawPath(hi, light);
  }
  _grains(
    c,
    302,
    const [ui.Color(0x28806040), ui.Color(0x22FFFFFF), ui.Color(0x18403020)],
    1400,
    1.6,
  );
}

/// Loam: a brown earth, clods and small stones in it, and dry stems.
void _earth(ui.Canvas c) {
  c.drawRect(_full, _fill(const ui.Color(0xFFB8A08A)));
  _patches(
    c,
    311,
    const [ui.Color(0x2A6E5440), ui.Color(0x20E0CCB0), ui.Color(0x1E8A6A4E)],
    22,
    46,
  );
  _grains(
    c,
    312,
    const [ui.Color(0x38554030), ui.Color(0x28F0E0CC), ui.Color(0x30705848)],
    1600,
    2.4,
  );
  // Clods: the earth's own colour, lumped.
  _stones(
    c,
    313,
    const [ui.Color(0xFFA89078), ui.Color(0xFFB59C84)],
    50,
    2,
    6,
    shadow: .22,
  );
  _stones(
    c,
    314,
    const [ui.Color(0xFFC8C0B0), ui.Color(0xFF9A8E80), ui.Color(0xFFB0A090)],
    28,
    1.5,
    5,
  );
  _tufts(c, 315, const ui.Color(0x70707040), 10, 9);
}

/// The hill country: red earth between grey-white limestone, stones of all
/// sizes lying on it, and stems in the hollows.
void _stony(ui.Canvas c) {
  c.drawRect(_full, _fill(const ui.Color(0xFFA9866C)));
  _patches(
    c,
    321,
    const [ui.Color(0x2E8E5E44), ui.Color(0x22D8C8B4), ui.Color(0x1C5C4434)],
    20,
    50,
  );
  _grains(
    c,
    322,
    const [ui.Color(0x36503828), ui.Color(0x26F0E4D4)],
    1200,
    2.2,
  );
  // Limestone breaking the surface in low flat slabs.
  _stones(
    c,
    323,
    const [ui.Color(0xFFCBC4B6), ui.Color(0xFFBDB5A6)],
    7,
    14,
    26,
    shadow: .28,
  );
  _stones(
    c,
    324,
    const [ui.Color(0xFFD2CBBE), ui.Color(0xFFB8AE9E), ui.Color(0xFFC6BAA6)],
    70,
    2.5,
    9,
  );
  _grains(c, 325, const [ui.Color(0x50C8C0B2)], 260, 2.6);
  _tufts(c, 326, const ui.Color(0x7C6E7044), 14, 10);
}

/// The desert's floor: a pale ground packed with gravel, the stones dark
/// with varnish, rusty, grey and pink.
void _gravel(ui.Canvas c) {
  c.drawRect(_full, _fill(const ui.Color(0xFFCEBFA4)));
  _patches(c, 331, const [ui.Color(0x20FFFFFF), ui.Color(0x1E8A6A48)], 16, 56);
  _grains(
    c,
    332,
    const [ui.Color(0x30705840), ui.Color(0x24FFFFFF)],
    1400,
    1.8,
  );
  _stones(
    c,
    333,
    const [
      ui.Color(0xFF5E4A3C),
      ui.Color(0xFF7A5A44),
      ui.Color(0xFF9C7458),
      ui.Color(0xFFB09A86),
      ui.Color(0xFFC09486),
      ui.Color(0xFF8C8478),
    ],
    340,
    1.4,
    5.5,
    shadow: .3,
  );
  _stones(
    c,
    334,
    const [ui.Color(0xFF6A5444), ui.Color(0xFFA89484)],
    12,
    6,
    11,
  );
}

/// The silt of a rivers' plain, dried and split into plates.
void _silt(ui.Canvas c) {
  const crack = ui.Color(0xFF8E7E68);
  c.drawRect(_full, _fill(crack));
  final rnd = math.Random(341);
  // The plates are the cells about points jittered on a 5 × 5 grid, which
  // wraps: each plate is a square cut by the halfway line to each neighbour.
  const n = 5, step = 256 / n;
  final sites = [
    for (var j = 0; j < n; j++)
      for (var i = 0; i < n; i++)
        ui.Offset(
          (i + .05 + rnd.nextDouble() * .9) * step,
          (j + .05 + rnd.nextDouble() * .9) * step,
        ),
  ];
  const plates = [
    ui.Color(0xFFC4B69C),
    ui.Color(0xFFBEB096),
    ui.Color(0xFFC8BBA2),
    ui.Color(0xFFB9AA90),
  ];
  for (var j = 0; j < n; j++) {
    for (var i = 0; i < n; i++) {
      final s = sites[j * n + i];
      var poly = [
        s.translate(-step * 2, -step * 2),
        s.translate(step * 2, -step * 2),
        s.translate(step * 2, step * 2),
        s.translate(-step * 2, step * 2),
      ];
      for (var dj = -2; dj <= 2; dj++) {
        for (var di = -2; di <= 2; di++) {
          if (di == 0 && dj == 0) continue;
          final ii = (i + di) % n, jj = (j + dj) % n;
          final wrapX = ((i + di) - ii) ~/ n * 256.0;
          final wrapY = ((j + dj) - jj) ~/ n * 256.0;
          final o = sites[jj * n + ii].translate(wrapX, wrapY);
          poly = _clip(poly, s, o);
        }
      }
      if (poly.length < 3) continue;
      // Shrunk toward the middle, to open the crack between plates.
      var mid = ui.Offset.zero;
      for (final p in poly) {
        mid += p;
      }
      mid = mid / poly.length.toDouble();
      final gap = .7 + rnd.nextDouble() * 1.1;
      ui.Path shrunk(double by) {
        final path = ui.Path();
        for (var k = 0; k < poly.length; k++) {
          final d = poly[k] - mid;
          final p = mid + d * math.max(0, 1 - by / d.distance);
          k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        return path..close();
      }

      final body = shrunk(gap);
      final top = shrunk(gap + 7);
      final col = plates[rnd.nextInt(plates.length)];
      final topPaint = _fill(
        ui.Color.lerp(col, const ui.Color(0xFFFFFFFF), .08)!,
      )..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 2.5);
      _wrapped(mid, step * 1.6, (o) {
        c
          ..save()
          ..translate(o.dx - mid.dx, o.dy - mid.dy)
          ..drawPath(body, _fill(col))
          ..drawPath(top, topPaint)
          ..restore();
      });
    }
  }
  _grains(
    c,
    342,
    const [ui.Color(0x26604C38), ui.Color(0x20FFFFFF)],
    1100,
    1.6,
  );
  _tufts(c, 343, const ui.Color(0x66707040), 5, 8);
}

/// [poly] cut to the side of the halfway line between [s] and [o] that [s]
/// lies on.
List<ui.Offset> _clip(List<ui.Offset> poly, ui.Offset s, ui.Offset o) {
  final m = (s + o) / 2, d = o - s;
  double side(ui.Offset p) => (p.dx - m.dx) * d.dx + (p.dy - m.dy) * d.dy;
  final out = <ui.Offset>[];
  for (var k = 0; k < poly.length; k++) {
    final a = poly[k], b = poly[(k + 1) % poly.length];
    final sa = side(a), sb = side(b);
    if (sa <= 0) out.add(a);
    if ((sa < 0) != (sb < 0)) {
      out.add(a + (b - a) * (sa / (sa - sb)));
    }
  }
  return out;
}

/// Bare limestone: grey and buff, weathered into pits, cracked, with lichen.
void _rock(ui.Canvas c) {
  c.drawRect(_full, _fill(const ui.Color(0xFFC4BDAF)));
  _patches(
    c,
    351,
    const [ui.Color(0x30A89878), ui.Color(0x26E8E4DC), ui.Color(0x20807868)],
    24,
    50,
  );
  // Bedding: faint bands across, waving a whole number of times so they
  // meet themselves at the edges.
  final band = ui.Paint()
    ..color = const ui.Color(0x16504636)
    ..strokeWidth = 5
    ..style = ui.PaintingStyle.stroke
    ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 2);
  for (var y = 12.0; y < 256; y += 37) {
    final path = ui.Path();
    for (var x = 0.0; x <= 256; x += 8) {
      final w = math.sin(x / 256 * 2 * math.pi + y) * 6;
      x == 0 ? path.moveTo(x, y + w) : path.lineTo(x, y + w);
    }
    c.drawPath(path, band);
  }
  _grains(c, 352, const [ui.Color(0x2A403628), ui.Color(0x2CFFFFFF)], 1500, 2);
  // Pits, dark within and lit on the far rim.
  final rnd = math.Random(353);
  final pit = _fill(const ui.Color(0x40302820));
  final rim = _fill(const ui.Color(0x30FFFFFF));
  for (var i = 0; i < 60; i++) {
    final r = 1 + rnd.nextDouble() * 3.5;
    _wrapped(_at(rnd), r + 2, (o) {
      c
        ..drawCircle(o.translate(.8, 1), r, rim)
        ..drawCircle(o, r, pit);
    });
  }
  _cracks(c, 354, const ui.Color(0x4A403426), 6, 90, 1.8);
  _cracks(c, 355, const ui.Color(0x26403426), 8, 40, 1.1);
  // Lichen: grey-black and orange crusts.
  _patches(c, 356, const [ui.Color(0x2A3A3A34), ui.Color(0x22B07A30)], 18, 8);
}
