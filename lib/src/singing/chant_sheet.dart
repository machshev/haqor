import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'chant_notation.dart';

/// Which words are set under the notes.
enum SheetWords {
  both('Both'),
  hebrew('Hebrew'),
  sounds('Sounds');

  const SheetWords(this.label);
  final String label;
}

/// The signs of the music font, by their places in SMuFL.
abstract final class _Sign {
  static const clefs = {
    StaffClef.treble8: '\uE052',
    StaffClef.treble: '\uE050',
    StaffClef.bass: '\uE062',
  };
  static const wholeHead = '\uE0A2', halfHead = '\uE0A3', head = '\uE0A4';
  static const dot = '\uE1E7';
  static const flagsUp = ['\uE240', '\uE242'], flagsDown = ['\uE241', '\uE243'];
  static const accidentals = {
    -2: '\uE264',
    -1: '\uE260',
    0: '\uE261',
    1: '\uE262',
    2: '\uE263',
  };
  static const fermata = '\uE4C0', breath = '\uE4CE';

  static String rest(NoteValue value) => switch (value) {
    NoteValue.whole => '\uE4E3',
    NoteValue.half || NoteValue.dottedHalf => '\uE4E4',
    NoteValue.quarter || NoteValue.dottedQuarter => '\uE4E5',
    NoteValue.eighth || NoteValue.dottedEighth => '\uE4E6',
    NoteValue.sixteenth => '\uE4E7',
  };
}

/// Text measured once and drawn as often as wanted, in the sizes and colour of
/// one sheet. [space] is the distance between two staff lines.
class SheetInk {
  SheetInk({
    required this.space,
    required this.color,
    required this.missing,
    this.font,
    required this.hebrewFont,
    required this.words,
  });

  final double space;
  final Color color;

  /// Marks the notes an instrument does not have.
  final Color missing;

  /// The font of all but the Hebrew and the music.
  final String? font;
  final String hebrewFont;
  final SheetWords words;

  final _painters = <(String, String), TextPainter>{};

  TextPainter _text(String kind, String text, TextStyle style, bool rtl) =>
      _painters[(kind, text)] ??= TextPainter(
        text: TextSpan(
          text: text,
          style: style.copyWith(color: style.color ?? color),
        ),
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      )..layout();

  TextPainter sign(String text, {bool amiss = false}) => _text(
    amiss ? 'amiss' : 'sign',
    text,
    TextStyle(
      fontFamily: 'Haqor Music',
      fontSize: 4 * space,
      color: amiss ? missing : color,
    ),
    false,
  );
  TextPainter hebrew(String text) => _text(
    'hebrew',
    text,
    TextStyle(
      fontFamily: hebrewFont,
      fontFamilyFallback: const ['Noto Serif Hebrew', 'Cardo'],
      fontSize: 3 * space,
    ),
    true,
  );
  TextPainter sounds(String text, {bool bold = false}) => _text(
    bold ? 'bold' : 'sounds',
    text,
    TextStyle(
      fontFamily: font,
      fontSize: 1.8 * space,
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
    ),
    false,
  );
  TextPainter direction(String text) {
    final style = TextStyle(
      color: color,
      fontFamily: font,
      fontSize: 1.6 * space,
      fontStyle: FontStyle.italic,
    );
    // The note of a tempo is the music font's: few others have it.
    final parts = text.split(kPlainNote);
    return _painters[('direction', text)] ??= TextPainter(
      text: TextSpan(
        style: style,
        children: [
          for (final (i, part) in parts.indexed) ...[
            if (i > 0)
              TextSpan(
                text: '\uE1D5',
                style: TextStyle(
                  color: color,
                  fontFamily: 'Haqor Music',
                  fontSize: 2.2 * space,
                  fontStyle: FontStyle.normal,
                ),
              ),
            TextSpan(text: part),
          ],
        ],
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  /// Draws [text] with its baseline at [at].
  void draw(Canvas canvas, TextPainter text, Offset at) => text.paint(
    canvas,
    at -
        Offset(
          0,
          text.computeDistanceToActualBaseline(TextBaseline.alphabetic),
        ),
  );

  void dispose() {
    for (final painter in _painters.values) {
      painter.dispose();
    }
    _painters.clear();
  }
}

/// A note head of a syllable: how far right of the first it stands, and the
/// accidental written before it.
typedef _Head = ({
  double dx,
  double y,
  int position,
  int? accidental,
  bool amiss,
});

/// A syllable placed on its line of music.
class PlacedSyllable {
  PlacedSyllable._(this.index, this.written, this._heads, this._ink) {
    final space = _ink.space;
    final last = _heads.last;
    _notesEnd =
        last.dx +
        (written.value == NoteValue.whole ? 1.7 : 1.2) * space +
        (written.value.dotted ? 0.7 * space : 0);
    _lyric = [
      if (_ink.words != SheetWords.sounds) _ink.hebrew(written.hebrew).width,
      if (_ink.words != SheetWords.hebrew)
        _ink.sounds(written.sounds, bold: written.stressed).width,
    ].fold(0.0, math.max);
    // One note stands over the middle of its syllable, several start with it.
    _lyricStart = _heads.length > 1 ? 0 : 0.6 * space - _lyric / 2;
    var after = _notesEnd + 0.4 * space;
    if (written.rest != null) {
      _restAt = after + 0.8 * space;
      after = _restAt! + (written.rest!.dotted ? 2.2 : 1.6) * space;
    } else if (written.pause > 0 && written.pause < 3) {
      _breathAt = after;
      after += space;
    }
    if (written.pause >= 3) {
      _barAt = after + 0.3 * space;
      after = _barAt! + (written.pause > 3 ? 0.8 : 0.4) * space;
    }
    _after = after;
  }

  /// Its place among the verse's syllables.
  final int index;
  final WrittenSyllable written;
  final List<_Head> _heads;
  final SheetInk _ink;

  /// Where its first note head stands on the line; the rest are from there.
  double x = 0;
  late final double _notesEnd, _lyric, _lyricStart, _after;
  double? _restAt, _breathAt, _barAt;

  double get _before => _heads.first.accidental == null ? 0 : 1.2 * _ink.space;
  double get _left => math.min(-_before, _lyricStart);
  double get _right => math.max(_after, _lyricStart + _lyric);

  /// The least distance from its first note to that of [next].
  double _to(PlacedSyllable next) {
    final space = _ink.space;
    final value = written.value.quarters;
    return math.max(
      _after + next._before + (0.3 + 0.9 * math.sqrt(value)) * space,
      _lyricStart +
          _lyric -
          next._lyricStart +
          (written.endsWord ? 1.6 : 1.2) * space,
    );
  }

  double get start => x + _left - 0.3 * _ink.space;
  double get end =>
      x + math.max(_notesEnd, _lyricStart + _lyric) + 0.3 * _ink.space;
}

/// One line of music: a staff with its syllables.
class SheetLine {
  SheetLine._(this.syllables, this.first);

  final List<PlacedSyllable> syllables;

  /// Whether it opens its verse.
  final bool first;

  /// From the top of the verse to the line's own, to its staff's highest line
  /// and to the end of its words.
  late final double top, staff, bottom;

  /// Where its staff ends: at the last bar line if the verse ends short.
  late final double end;
  late final double _hebrewBase, _soundsBase, _directionBase;
}

/// A verse's music laid out in lines [width] wide.
class SheetVerse {
  SheetVerse({
    required this.number,
    required List<WrittenSyllable> syllables,
    required this.spelling,
    required this.ink,
    required this.width,
    this.has,
  }) {
    _place(syllables);
  }

  final int number;
  final Spelling spelling;
  final SheetInk ink;
  final double width;

  /// Whether the instrument has a note; all, without it.
  final bool Function(StaffNote note)? has;

  /// How many notes it does not have.
  int amiss = 0;
  final List<SheetLine> lines = [];
  late final double height;

  double get _space => ink.space;

  /// Room for the clef and key signature.
  double get _heading => (4.4 + spelling.signature.abs()) * _space;

  void _place(List<WrittenSyllable> syllables) {
    final placed = <PlacedSyllable>[];
    // The sharps and flats in force since the last bar line.
    final inForce = <int, int>{};
    for (final (i, s) in syllables.indexed) {
      final heads = <_Head>[];
      var dx = 0.0;
      for (final (n, note) in s.notes.indexed) {
        final usual = inForce[note.step] ?? spelling.alterOf(note.step);
        final accidental = note.alter == usual ? null : note.alter;
        inForce[note.step] = note.alter;
        if (n > 0) {
          dx +=
              (1.7 +
                  0.6 * s.value.quarters +
                  (s.value.dotted ? 0.5 : 0) +
                  (accidental == null ? 0 : 1.1)) *
              _space;
        }
        final position = note.step - spelling.clef.bottom;
        final missed = !(has?.call(note) ?? true);
        if (missed) amiss++;
        heads.add((
          dx: dx,
          y: (8 - position) * _space / 2,
          position: position,
          accidental: accidental,
          amiss: missed,
        ));
      }
      placed.add(PlacedSyllable._(i, s, heads, ink));
      if (s.pause >= 3) inForce.clear();
    }
    var from = 0;
    var top = 0.0;
    while (from < placed.length) {
      final to = _break(placed, from);
      final line = SheetLine._(placed.sublist(from, to), from == 0);
      _justify(line, last: to == placed.length);
      top = _stack(line, top);
      lines.add(line);
      from = to;
    }
    height = top;
  }

  /// Sets a line's syllables from [from] as close as they go, and returns where
  /// the next line starts: between words if it can.
  int _break(List<PlacedSyllable> placed, int from) {
    var x = _heading - placed[from]._left;
    var wordEnd = from;
    for (var i = from; i < placed.length; i++) {
      if (i > from) x += placed[i - 1]._to(placed[i]);
      if (i > from && x + placed[i]._right > width) {
        return wordEnd > from ? wordEnd : i;
      }
      placed[i].x = x;
      if (placed[i].written.endsWord) wordEnd = i + 1;
    }
    return placed.length;
  }

  /// Spreads a line out to the full width, unless it is a short last one.
  void _justify(SheetLine line, {required bool last}) {
    final syllables = line.syllables;
    final start = syllables.first.x;
    final spread = syllables.last.x - start;
    final stretch = spread <= 0
        ? 1.0
        : (width - syllables.last._right - start) / spread;
    final bar = syllables.last._barAt;
    if (last && stretch > 1.25 && bar != null) {
      line.end = syllables.last.x + bar + 0.5 * _space;
      return;
    }
    line.end = width;
    if (stretch <= 1) return;
    for (final s in syllables) {
      s.x = start + (s.x - start) * stretch;
    }
  }

  /// Gives a line its height, and returns where the next begins.
  double _stack(SheetLine line, double top) {
    // From the staff's top line, up being less.
    var high = -1.5 * _space, low = 5.5 * _space;
    var directions = false;
    for (final s in line.syllables) {
      final up = _stemUp(s);
      final many = s._heads.length > 1;
      for (final h in s._heads) {
        high = math.min(high, h.y - (up ? 3.8 : (many ? 1.8 : 0.8)) * _space);
        low = math.max(low, h.y + (up ? (many ? 1.8 : 0.8) : 3.8) * _space);
      }
      // The fermata of a held rest stands under the directions.
      if (s.written.hold) high = math.min(high, -2.4 * _space);
      directions |= s.written.above != null || s.written.hold;
    }
    line.top = top;
    if (directions) high -= 2 * _space;
    // The verse's number stands over the clef.
    if (line.first) high = math.min(high, -3.4 * _space);
    line.staff = top - high + 0.5 * _space;
    line._directionBase = top + 2 * _space;
    var base = line.staff + low;
    if (ink.words != SheetWords.sounds) base += 2.8 * _space;
    line._hebrewBase = base;
    if (ink.words == SheetWords.both) base += 1.2 * _space;
    if (ink.words != SheetWords.hebrew) base += 1.9 * _space;
    line._soundsBase = base;
    line.bottom = base + (ink.words == SheetWords.hebrew ? 1.4 : 0.8) * _space;
    return line.bottom + 1.2 * _space;
  }

  static bool _stemUp(PlacedSyllable s) =>
      s._heads.fold(0, (sum, h) => sum + h.position) < 4 * s._heads.length;

  /// The syllable at a point of the verse, or null off its lines.
  int? syllableAt(Offset at) {
    for (final line in lines) {
      if (at.dy < line.top || at.dy > line.bottom) continue;
      PlacedSyllable? found;
      for (final s in line.syllables) {
        if (found == null || s.start <= at.dx) found = s;
      }
      return found?.index;
    }
    return null;
  }

  /// The line a syllable stands on.
  SheetLine lineOf(int syllable) =>
      lines.lastWhere((l) => l.syllables.first.index <= syllable);

  /// The ground behind a syllable and its notes.
  Rect? placeOf(int syllable) {
    if (lines.isEmpty) return null;
    final line = lineOf(syllable);
    final s = line.syllables.where((s) => s.index == syllable).firstOrNull;
    if (s == null) return null;
    return Rect.fromLTRB(s.start, line.top, s.end, line.bottom);
  }

  void paint(Canvas canvas) {
    for (final line in lines) {
      _paintLine(canvas, line);
    }
  }

  void _paintLine(Canvas canvas, SheetLine line) {
    final thin = Paint()
      ..color = ink.color
      ..strokeWidth = math.max(0.8, 0.13 * _space);
    for (var i = 0; i < 5; i++) {
      final y = line.staff + i * _space;
      canvas.drawLine(Offset(0, y), Offset(line.end, y), thin);
    }
    void sign(String glyph, double x, double y, {bool amiss = false}) => ink
        .draw(canvas, ink.sign(glyph, amiss: amiss), Offset(x, line.staff + y));

    final clef = spelling.clef;
    sign(
      _Sign.clefs[clef]!,
      0.4 * _space,
      (clef == StaffClef.bass ? 1 : 3) * _space,
    );
    // Where each sharp or flat of a signature stands on a treble staff.
    final sharp = spelling.signature > 0;
    final places = sharp
        ? const [8, 5, 9, 6, 3, 7, 4]
        : const [4, 7, 3, 6, 2, 5, 1];
    for (var i = 0; i < spelling.signature.abs(); i++) {
      final position = places[i] - (clef == StaffClef.bass ? 2 : 0);
      sign(
        _Sign.accidentals[sharp ? 1 : -1]!,
        (3.5 + i) * _space,
        (8 - position) * _space / 2,
      );
    }
    if (line.first) {
      final text = ink.sounds('$number', bold: true);
      ink.draw(canvas, text, Offset(0, line._directionBase));
    }
    for (final (i, s) in line.syllables.indexed) {
      _paintNotes(canvas, line, s, thin, sign);
      _paintWords(canvas, line, s, line.syllables.elementAtOrNull(i + 1));
    }
  }

  void _paintNotes(
    Canvas canvas,
    SheetLine line,
    PlacedSyllable s,
    Paint thin,
    void Function(String glyph, double x, double y, {bool amiss}) sign,
  ) {
    final value = s.written.value;
    final heads = s._heads;
    final whole = value == NoteValue.whole;
    final headWidth = (whole ? 1.69 : 1.18) * _space;
    final up = _stemUp(s);
    final ys = heads.map((h) => h.y);
    // Notes of one syllable share a beam, level with the furthest stem.
    final beamed = heads.length > 1 && value.flags > 0;
    final beam = up
        ? ys.reduce(math.min) - 3.2 * _space
        : ys.reduce(math.max) + 3.2 * _space;
    final stemX = up ? headWidth - thin.strokeWidth / 2 : thin.strokeWidth / 2;
    for (final h in heads) {
      final x = s.x + h.dx;
      if (h.accidental != null) {
        sign(
          _Sign.accidentals[h.accidental]!,
          x - 1.2 * _space,
          h.y,
          amiss: h.amiss,
        );
      }
      for (var p = -2; p >= h.position; p -= 2) {
        _ledger(canvas, line, x, headWidth, p, thin);
      }
      for (var p = 10; p <= h.position; p += 2) {
        _ledger(canvas, line, x, headWidth, p, thin);
      }
      sign(
        whole
            ? _Sign.wholeHead
            : value.quarters >= 2
            ? _Sign.halfHead
            : _Sign.head,
        x,
        h.y,
        amiss: h.amiss,
      );
      if (value.dotted) {
        // In the space above, for a note on a line.
        final lift = h.position.isEven ? _space / 2 : 0;
        sign(_Sign.dot, x + headWidth + 0.35 * _space, h.y - lift);
      }
      if (whole) continue;
      final tip = beamed ? beam : h.y + (up ? -3.5 : 3.5) * _space;
      canvas.drawLine(
        Offset(x + stemX, line.staff + h.y + (up ? -0.17 : 0.17) * _space),
        Offset(x + stemX, line.staff + tip),
        thin,
      );
      if (value.flags > 0 && !beamed) {
        sign(
          (up ? _Sign.flagsUp : _Sign.flagsDown)[value.flags - 1],
          x + stemX - thin.strokeWidth / 2,
          tip,
        );
      }
    }
    if (beamed) {
      final half = thin.strokeWidth / 2;
      for (var b = 0; b < value.flags; b++) {
        final y = line.staff + beam + (up ? b : -b - 0.67) * 0.75 * _space;
        canvas.drawRect(
          Rect.fromLTWH(
            s.x + stemX - half,
            y,
            heads.last.dx + 2 * half,
            0.5 * _space,
          ),
          Paint()..color = ink.color,
        );
      }
    }
    if (heads.length > 1) _slur(canvas, line, s, headWidth, above: !up);

    final (rest, breath, bar) = (s._restAt, s._breathAt, s._barAt);
    if (rest != null) {
      final written = s.written.rest!;
      // A whole rest hangs from the second line; the others stand on the third.
      final y = (written == NoteValue.whole ? 1 : 2) * _space;
      sign(_Sign.rest(written), s.x + rest, y);
      if (written.dotted) {
        sign(_Sign.dot, s.x + rest + 1.45 * _space, 1.5 * _space);
      }
      if (s.written.hold) {
        sign(_Sign.fermata, s.x + rest - 0.65 * _space, -0.6 * _space);
      }
    }
    if (breath != null) sign(_Sign.breath, s.x + breath, -0.3 * _space);
    if (bar != null) {
      final x = s.x + bar;
      final from = line.staff - thin.strokeWidth / 2;
      final to = line.staff + 4 * _space + thin.strokeWidth / 2;
      canvas.drawLine(Offset(x, from), Offset(x, to), thin);
      if (s.written.pause > 3) {
        canvas.drawLine(
          Offset(x + 0.5 * _space, from),
          Offset(x + 0.5 * _space, to),
          thin,
        );
      }
    }
  }

  void _ledger(
    Canvas canvas,
    SheetLine line,
    double x,
    double headWidth,
    int position,
    Paint thin,
  ) {
    final y = line.staff + (8 - position) * _space / 2;
    canvas.drawLine(
      Offset(x - 0.35 * _space, y),
      Offset(x + headWidth + 0.35 * _space, y),
      thin,
    );
  }

  /// The slur over a syllable of several notes, on the side away from the stems.
  void _slur(
    Canvas canvas,
    SheetLine line,
    PlacedSyllable s,
    double headWidth, {
    required bool above,
  }) {
    final side = above ? -1 : 1;
    final heads = s._heads;
    Offset end(_Head h) => Offset(
      s.x + h.dx + headWidth / 2,
      line.staff + h.y + side * 0.8 * _space,
    );
    final (a, b) = (end(heads.first), end(heads.last));
    // Clear of the notes between.
    final far = heads
        .map((h) => line.staff + h.y + side * 0.8 * _space)
        .reduce(above ? math.min : math.max);
    double bend(double thickness) => far + side * (1.1 * _space + thickness);
    final dx = (b.dx - a.dx) / 4;
    canvas.drawPath(
      Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx + dx, bend(0), b.dx - dx, bend(0), b.dx, b.dy)
        ..cubicTo(
          b.dx - dx,
          bend(0.3 * _space),
          a.dx + dx,
          bend(0.3 * _space),
          a.dx,
          a.dy,
        ),
      Paint()..color = ink.color,
    );
  }

  void _paintWords(
    Canvas canvas,
    SheetLine line,
    PlacedSyllable s,
    PlacedSyllable? next,
  ) {
    final left = s.x + s._lyricStart;
    final several = s._heads.length > 1;
    void put(TextPainter text, double base) => ink.draw(
      canvas,
      text,
      Offset(left + (several ? 0 : (s._lyric - text.width) / 2), base),
    );
    if (ink.words != SheetWords.sounds) {
      put(ink.hebrew(s.written.hebrew), line._hebrewBase);
    }
    if (ink.words != SheetWords.hebrew) {
      put(
        ink.sounds(s.written.sounds, bold: s.written.stressed),
        line._soundsBase,
      );
    }
    if (!s.written.endsWord) {
      // At the end of a line the word runs on into the next.
      final end = left + s._lyric;
      final to = next == null ? end + 1.2 * _space : next.x + next._lyricStart;
      final hyphen = ink.sounds('-');
      final at = (end + to - hyphen.width) / 2;
      ink.draw(
        canvas,
        hyphen,
        Offset(
          at,
          ink.words == SheetWords.hebrew
              ? line._hebrewBase - 0.3 * _space
              : line._soundsBase,
        ),
      );
    }
    final above = s.written.above;
    if (above != null) {
      ink.draw(
        canvas,
        ink.direction(above),
        // Clear of the verse's number.
        Offset(math.max(s.x, 3.5 * _space), line._directionBase),
      );
    }
  }
}

class SheetPainter extends CustomPainter {
  const SheetPainter(this.verse);
  final SheetVerse verse;

  @override
  void paint(Canvas canvas, Size size) => verse.paint(canvas);

  @override
  bool shouldRepaint(SheetPainter old) => old.verse != verse;
}

/// The ground behind the syllable being sung, if it is in this verse.
class SheetLightPainter extends CustomPainter {
  SheetLightPainter(this.verse, this.syllable, this.color)
    : super(repaint: syllable);

  final SheetVerse verse;

  /// Null while another verse is sung.
  final ValueNotifier<int?>? syllable;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final at = syllable?.value;
    final place = at == null ? null : verse.placeOf(at);
    if (place == null) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(place, const Radius.circular(4)),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(SheetLightPainter old) =>
      old.verse != verse || old.syllable != syllable || old.color != color;
}
