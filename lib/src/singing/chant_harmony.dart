import 'dart:math' as math;

import '../bindings/bindings.dart';
import 'chant_settings.dart';

/// The notes under one note of the melody, as steps of the scale from the
/// soprano's home note.
typedef Chord = Map<ChantVoice, int>;

/// Each voice's own notes, as MIDI notes: leaving them is a last resort.
const _compass = {
  ChantVoice.alto: (53, 74),
  ChantVoice.tenor: (48, 67),
  ChantVoice.bass: (40, 60),
};

/// How many ways of setting each note are weighed against the next.
const _kept = 32;

/// Three parts under a verse's melody: for each syllable, one chord for each
/// of its notes.
///
/// The accents give one melody and no harmony; this is plain four-part writing
/// in the scale it is sung in. A chord holds for as long as the melody stays on
/// its note, as when a psalm is chanted in parts, and ornaments pass over it.
/// Of all the ways to set the verse it takes the one that moves the parts
/// least, keeps each in its compass, and comes home at the verse's end.
List<List<Chord>> harmonize(ChantVerseEntry verse, ChantSettings settings) {
  // Kept, for the player and the sheet music both ask, at every change.
  final s = settings;
  final made = (s.tonic, s.scale, s.key, s.shuffle, s.ornaments);
  if (_made[verse] case (final by, final chords) when by == made) return chords;
  final chords = _harmonize(verse, settings);
  _made[verse] = (made, chords);
  return chords;
}

final _made = Expando<(Object, List<List<Chord>>)>();

List<List<Chord>> _harmonize(ChantVerseEntry verse, ChantSettings settings) {
  // The signs sung in each syllable, once for each note of it.
  final signs = [
    for (final s in verse.syllables)
      settings.ornaments ? [for (final n in s.ornate) n.sign] : s.signs,
  ];
  final events = <({int step, int pause})>[];
  final places = <List<int>>[];
  for (final (i, sung) in signs.indexed) {
    places.add([
      for (final (n, sign) in sung.indexed)
        () {
          final step = settings.steps[sign];
          final pause = n + 1 == sung.length ? verse.syllables[i].pause : 0;
          if (events.isNotEmpty && events.last.step == step) {
            events.last = (
              step: step,
              pause: math.max(events.last.pause, pause),
            );
          } else {
            events.add((step: step, pause: pause));
          }
          return events.length - 1;
        }(),
    ]);
  }
  final chords = _Harmonizer(settings, verse.poetic).set(events);
  return [
    for (final at in places) [for (final n in at) chords[n]],
  ];
}

/// One way to set a note: its four parts from the top, and what it costs by
/// itself.
class _Setting {
  const _Setting(this.parts, this.cost);
  final List<int> parts;
  final double cost;
}

class _Harmonizer {
  _Harmonizer(this.settings, this.poetic);

  final ChantSettings settings;
  final bool poetic;
  final _midi = <int, int>{};

  int midi(int step) =>
      _midi[step] ??= settings.noteAt(2 * step, poetic: poetic);

  List<Chord> set(List<({int step, int pause})> events) {
    if (events.isEmpty) return const [];
    final ways = [for (final e in events) _ways(e.step, e.pause)];
    // The cheapest road to each setting, and where it came from.
    var costs = [for (final w in ways.first) w.cost];
    final from = <List<int>>[];
    for (var n = 1; n < ways.length; n++) {
      final next = <double>[], back = <int>[];
      for (final way in ways[n]) {
        var best = 0, least = double.infinity;
        for (final (i, last) in ways[n - 1].indexed) {
          final cost = costs[i] + _move(last.parts, way.parts);
          if (cost < least) (best, least) = (i, cost);
        }
        next.add(least + way.cost);
        back.add(best);
      }
      costs = next;
      from.add(back);
    }
    var at = 0;
    for (var i = 1; i < costs.length; i++) {
      if (costs[i] < costs[at]) at = i;
    }
    final out = <Chord>[];
    for (var n = ways.length - 1; n >= 0; n--) {
      final [_, alto, tenor, bass] = ways[n][at].parts;
      out.add({
        ChantVoice.alto: alto,
        ChantVoice.tenor: tenor,
        ChantVoice.bass: bass,
      });
      if (n > 0) at = from[n - 1][at];
    }
    return out.reversed.toList();
  }

  List<_Setting> _ways(int top, int pause) {
    final out = <_Setting>[];
    for (final under in const [0, 2, 4]) {
      final root = (top - under) % 7;
      final chord = _chord(root, pause);
      bool holds(int step) =>
          (step - root) % 7 % 2 == 0 && (step - root) % 7 < 5;
      for (var alto = top; alto >= top - 7; alto--) {
        if (!holds(alto)) continue;
        for (var tenor = alto; tenor >= alto - 7; tenor--) {
          if (!holds(tenor)) continue;
          for (var bass = tenor; bass >= tenor - 11; bass--) {
            if (!holds(bass)) continue;
            final parts = [top, alto, tenor, bass];
            out.add(_Setting(parts, chord + _voicing(parts, root, pause)));
          }
        }
      }
    }
    out.sort((a, b) => a.cost.compareTo(b.cost));
    return out.length > _kept ? out.sublist(0, _kept) : out;
  }

  /// What a chord costs on a degree of the scale, before a break of [pause].
  double _chord(int root, int pause) {
    final third = midi(root + 2) - midi(root);
    final fifth = midi(root + 4) - midi(root);
    final plain = fifth == 7 && (third == 3 || third == 4);
    final rest = switch (pause) {
      >= 4 => root == 0 ? 0.0 : 8.0,
      3 => const {0, 3, 4}.contains(root) ? 0.0 : 1.5,
      _ => 0.0,
    };
    return rest +
        (plain ? 0 : 4) +
        const [0, 1.5, 1.2, 0.5, 0.5, 0.8, 1.2][root];
  }

  double _voicing(List<int> parts, int root, int pause) {
    final [top, alto, tenor, bass] = parts;
    var cost = 0.0;
    for (final (part, step) in [
      (ChantVoice.alto, alto),
      (ChantVoice.tenor, tenor),
      (ChantVoice.bass, bass),
    ]) {
      final (low, high) = _compass[part]!;
      final note = midi(step);
      cost += 3.0 * (math.max(0, low - note) + math.max(0, note - high));
    }
    final thirds = parts.where((p) => (p - root) % 7 == 2).length;
    final fifths = parts.where((p) => (p - root) % 7 == 4).length;
    cost += thirds == 0 ? 5 : 1.5 * (thirds - 1);
    cost += fifths == 0 ? 1 : 0.7 * (fifths - 1);
    // The root in the bass, above all at a break.
    final firm = pause >= 3 ? 3.0 : 1.0;
    cost += switch ((bass - root) % 7) {
      0 => 0,
      2 => 0.8 * firm,
      _ => 2.5 * firm,
    };
    // Two voices on one note are a voice lost.
    if (top == alto) cost += 1.5;
    if (alto == tenor) cost += 1.5;
    if (tenor == bass) cost += 2;
    return cost;
  }

  double _move(List<int> a, List<int> b) {
    var cost = 0.0;
    for (var i = 1; i < 4; i++) {
      final by = (b[i] - a[i]).abs();
      // A bass leaps more readily than an inner part.
      cost += i == 3 ? 0.3 * by : 0.5 * by + (by > 3 ? 1.5 : 0);
      // Hard to sing: a step of three semitones, or a leap of six.
      final semitones = (midi(b[i]) - midi(a[i])).abs();
      if ((by == 1 && semitones == 3) || semitones == 6) cost += 1.5;
    }
    // Two parts moving together a fifth or an octave apart sound as one.
    for (var i = 0; i < 4; i++) {
      for (var j = i + 1; j < 4; j++) {
        if (a[i] == b[i] || a[j] == b[j]) continue;
        final apart = (b[i] - b[j]) % 7;
        if (apart == (a[i] - a[j]) % 7 && (apart == 0 || apart == 4)) cost += 4;
      }
    }
    return cost;
  }
}
