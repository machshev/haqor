import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/bindings/bindings.dart';
import 'package:haqor/src/singing/chant_instrument.dart';
import 'package:haqor/src/singing/chant_notation.dart';
import 'package:haqor/src/singing/chant_panel.dart';
import 'package:haqor/src/singing/chant_player.dart';
import 'package:haqor/src/singing/chant_score.dart';
import 'package:haqor/src/singing/chant_settings.dart';
import 'package:haqor/src/singing/chant_sheet.dart';
import 'package:haqor/src/singing/chant_sheet_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'chant_test.dart' show FakeOutput, StillClock, syl, verse;

List<WrittenSyllable> _write(
  ChantVerseEntry verse, [
  ChantSettings settings = const ChantSettings(),
]) => writeVerse(
  verse,
  settings,
  Spelling(settings, poetic: verse.poetic),
  tempoOf: (_) => 150,
);

void main() {
  test('writes each scale on its own letters, sounding as it is sung', () {
    for (final scale in ChantScale.values) {
      for (
        var tonic = ChantSettings.minTonic;
        tonic <= ChantSettings.maxTonic;
        tonic++
      ) {
        final settings = ChantSettings(scale: scale, tonic: tonic);
        for (final poetic in [true, false]) {
          final spelling = Spelling(settings, poetic: poetic);
          final notes = [for (var s = 0; s < 8; s++) spelling.write(s)];
          for (final (sign, note) in notes.indexed) {
            expect(note.midi, settings.note(sign, poetic: poetic));
            expect(note.alter.abs(), lessThan(3));
            if (sign > 0) expect(note.step, notes[sign - 1].step + 1);
            for (var offset = -7; offset <= 8; offset++) {
              expect(
                spelling.write(sign, offset: offset).midi,
                settings.note(sign, offset: offset, poetic: poetic),
              );
            }
          }
        }
      }
    }
  });

  test('her usual scales need one sharp of their own', () {
    final prose = Spelling(const ChantSettings(), poetic: false);
    expect(
      [for (var s = 0; s < 8; s++) '${prose.write(s)}'],
      ['C3', 'D3', 'E3', 'F3', 'G♯3', 'A3', 'B3', 'C4'],
    );
    expect((prose.signature, prose.clef), (0, StaffClef.treble8));
    final psalms = Spelling(const ChantSettings(), poetic: true);
    expect(
      [for (var s = 0; s < 8; s++) '${psalms.write(s)}'],
      ['C3', 'D♯3', 'E3', 'F♯3', 'G3', 'A3', 'B3', 'C4'],
    );
    expect(psalms.signature, 1);
    // E flat, and not D sharp with its double sharps.
    const flat = ChantSettings(tonic: 51, scale: ChantScale.major);
    expect(Spelling(flat, poetic: false).signature, -3);
    // Her prose scale there is spelt with five sharps, not seven flats.
    const prose51 = ChantSettings(tonic: 51);
    expect(Spelling(prose51, poetic: false).signature, 5);
  });

  test('a lyre of sixteen strings has the accents\' notes, once retuned', () {
    expect(kLyreStrings, hasLength(16));
    expect(('${kLyreStrings.first}', '${kLyreStrings.last}'), ('G3', 'A5'));
    const settings = ChantSettings();
    expect(octavesUp(ChantInstrument.lyre, settings), 1);
    final prose = LyreTuning(settings, poetic: false);
    expect(prose.directions, 'G to G♯ (3 strings)');
    expect(easierHomeNote(settings, poetic: false), isNull);
    // The psalms from A need the same strings as prose from E.
    expect(LyreTuning(settings, poetic: true).changed, hasLength(4));
    final home = easierHomeNote(settings, poetic: true)!;
    expect(noteName(home), 'A3');
    final psalms = LyreTuning(settings.copyWith(tonic: home), poetic: true);
    expect(psalms.directions, prose.directions);
    // From every home note the flute has all eight, and the lyre from these.
    for (var t = ChantSettings.minTonic; t <= ChantSettings.maxTonic; t++) {
      final at = ChantSettings(tonic: t);
      for (final poetic in [true, false]) {
        for (final i in [ChantInstrument.lyre, ChantInstrument.flute]) {
          final lifted = settingsFor(i, at);
          final spelling = Spelling(lifted, poetic: poetic);
          for (var sign = 0; sign < 8; sign++) {
            final note = spelling.write(sign);
            expect(
              i == ChantInstrument.lyre
                  ? LyreTuning(at, poetic: poetic).plays(note)
                  : note.midi >= 60 && note.midi <= 96,
              isTrue,
              reason: '$i from ${noteName(t)}: $note',
            );
          }
        }
      }
    }
  });

  test('lengths and rests follow the stress and pause controls', () {
    final plain = _write(verse(1));
    expect(plain.map((s) => s.value), [
      NoteValue.eighth,
      NoteValue.quarter,
      NoteValue.dottedQuarter,
      NoteValue.quarter,
      NoteValue.dottedQuarter,
      NoteValue.eighth,
      NoteValue.quarter,
      NoteValue.dottedQuarter,
    ]);
    expect(plain.map((s) => s.rest).nonNulls, [
      NoteValue.dottedQuarter,
      NoteValue.half,
    ]);
    expect(plain.first.above, '♩ = 150');
    expect(plain.skip(1).every((s) => s.above == null), isTrue);
    final other = _write(verse(1), const ChantSettings(stress: 2, pauses: 0));
    expect(other[2].value, NoteValue.half);
    expect(other.every((s) => s.rest == null), isTrue);
  });

  test('ornaments share their syllable, and selah is held', () {
    final written = _write(
      ChantVerseEntry(
        verse: 1,
        poetic: false,
        syllables: [
          syl(
            0,
            's',
            'e',
            [6],
            text: 'סֶ֣',
            ornate: const [
              ChantNoteEntry(sign: 6, offset: 4),
              ChantNoteEntry(sign: 6, offset: 2),
            ],
            selah: true,
          ),
          syl(0, 'l', 'a', [2], text: 'לָה׃', selah: true, pause: 4),
        ],
      ),
      const ChantSettings(selah: ChantSelah.pause),
    );
    expect(written[0].notes, hasLength(2));
    expect(written[0].value, NoteValue.eighth);
    expect(written.map((s) => s.hold), [false, true]);
    expect(written[1].hebrew, 'לָה');
  });

  test('a part in harmony is written on its own clef, as it is sung', () {
    final settings = const ChantSettings().inHarmony(true).placed;
    final score = scoreVerse(verse(1), settings);
    for (final part in ChantVoice.values) {
      final spelling = Spelling(
        settings,
        poetic: false,
        clef: StaffClef.of(part),
      );
      final written = writeVerse(
        verse(1),
        settings,
        spelling,
        tempoOf: (_) => 150,
        part: part,
      );
      for (final (i, s) in written.indexed) {
        expect([for (final n in s.notes) n.midi], score[i].notesOf(part));
        // Near enough the staff to read.
        for (final n in s.notes) {
          expect(n.step - spelling.clef.bottom, inInclusiveRange(-5, 12));
        }
      }
    }
  });

  test('lines fit the width and break between words', () {
    for (final width in [280.0, 500.0, 900.0]) {
      final ink = SheetInk(
        space: 7,
        color: Colors.black,
        missing: Colors.red,
        hebrewFont: 'Cardo',
        words: SheetWords.both,
      );
      final written = [
        for (var i = 0; i < 6; i++) ..._write(verse(1, poetic: i.isOdd)),
      ];
      final sheet = SheetVerse(
        number: 1,
        parts: [
          SheetPart(written, Spelling(const ChantSettings(), poetic: false)),
        ],
        ink: ink,
        width: width,
      );
      expect(
        sheet.lines.expand((l) => l.syllables).map((s) => s.index),
        List.generate(written.length, (i) => i),
      );
      for (final line in sheet.lines) {
        expect(line.syllables.last.end, lessThanOrEqualTo(width + 3));
        expect(line.syllables.last.written.endsWord, isTrue);
        for (final (i, s) in line.syllables.indexed.skip(1)) {
          expect(s.x, greaterThan(line.syllables[i - 1].x));
        }
      }
      for (var i = 0; i < written.length; i++) {
        expect(sheet.syllableAt(sheet.placeOf(i)!.center), i);
      }
      ink.dispose();
    }
  });

  group('page', () {
    late FakeOutput output;
    late ChantPlayer player;

    Future<void> pump(
      WidgetTester tester,
      List<ChantVerseEntry> verses, {
      Size size = const Size(800, 700),
      ChantSettings settings = const ChantSettings(),
      Map<String, Object> prefs = const {},
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({
        'chant_settings': jsonEncode(settings.toJson()),
        ...prefs,
      });
      output = FakeOutput();
      final requests = <GetChant>[];
      player = ChantPlayer(
        sendRequest: requests.add,
        output: () => output,
        clock: StillClock(),
        render: (_) async => Uint8List(0),
      );
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: ChantSheetPage(player: player, bookName: 'Genesis'),
        ),
      );
      await player.open(1, 1);
      assignRustSignal['Chant']!(
        Chant(
          requestId: requests.last.requestId,
          verses: verses,
        ).bincodeSerialize(),
        Uint8List(0),
      );
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
    }

    SheetVerse sheetOf(WidgetTester tester, int number) => tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byKey(ValueKey('sheet-verse-$number')),
            matching: find.byType(CustomPaint),
          ),
        )
        .map((p) => p.painter)
        .whereType<SheetPainter>()
        .single
        .verse;

    testWidgets('sings from a syllable tapped, and follows the singing', (
      tester,
    ) async {
      await pump(tester, [for (var v = 1; v <= 30; v++) verse(v)]);
      final corner = tester.getTopLeft(
        find.byKey(const ValueKey('sheet-verse-2')),
      );
      await tester.tapAt(corner + sheetOf(tester, 2).placeOf(4)!.center);
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect((player.current?.verse, player.syllable.value), (2, 4));
      for (var v = 3; v <= 25; v++) {
        output.finish();
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 40));
        }
        final at = tester.getRect(find.byKey(ValueKey('sheet-verse-$v')));
        expect(at.top, greaterThanOrEqualTo(56), reason: 'verse $v');
        expect(
          at.bottom,
          lessThanOrEqualTo(tester.getRect(find.byType(ChantPanel)).top),
          reason: 'verse $v',
        );
      }
      await tester.pumpWidget(const SizedBox());
      player.dispose();
    });

    testWidgets('its words and size are chosen, and kept', (tester) async {
      await pump(tester, [verse(1)]);
      final before = sheetOf(tester, 1).height;
      await tester.tap(find.byKey(const ValueKey('sheet-words')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sounds'));
      await tester.pumpAndSettle();
      expect(sheetOf(tester, 1).ink.words, SheetWords.sounds);
      expect(sheetOf(tester, 1).height, lessThan(before));
      await tester.tap(find.byKey(const ValueKey('sheet-larger')));
      await tester.pumpAndSettle();
      expect(sheetOf(tester, 1).ink.space, 8);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('chant_sheet_words'), 'sounds');
      expect(prefs.getString('chant_sheet_size'), '8.0');
      await tester.pumpWidget(const SizedBox());
      player.dispose();
    });

    testWidgets('four voices stand on staves together, or one alone', (
      tester,
    ) async {
      Future<void> choose(String part) async {
        await tester.tap(find.byKey(const ValueKey('sheet-part')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(part).last);
        await tester.pumpAndSettle();
      }

      await pump(tester, [verse(1), verse(2)]);
      expect(sheetOf(tester, 1).parts, hasLength(1));
      // In harmony, two staves unless another part is chosen.
      player.update(player.settings.inHarmony(true));
      await tester.pumpAndSettle();
      expect(sheetOf(tester, 1).lines.first.staves, hasLength(2));
      player.update(player.settings.inHarmony(false));
      await tester.pumpAndSettle();
      await choose('Four voices, four staves');
      expect(player.settings.harmony, isTrue);
      final sheet = sheetOf(tester, 1);
      expect([for (final p in sheet.parts) p.label], ['S', 'A', 'T', 'B']);
      expect([for (final p in sheet.parts) p.own], [false, false, true, false]);
      for (final line in sheet.lines) {
        for (var i = 1; i < 4; i++) {
          final apart = line.staves[i] - line.staves[i - 1];
          expect(apart, greaterThan(6 * sheet.ink.space));
        }
        expect(line.bottom, greaterThan(line.staves.last));
      }
      for (var i = 0; i < 8; i++) {
        expect(sheet.syllableAt(sheet.placeOf(i)!.center), i);
      }
      await choose('Four voices, two staves');
      final pairs = sheetOf(tester, 1);
      expect(pairs.parts, hasLength(4));
      expect(
        [for (final p in pairs.parts) p.spelling.clef],
        [StaffClef.treble, StaffClef.treble, StaffClef.bass, StaffClef.bass],
      );
      expect(pairs.lines.first.staves, hasLength(2));
      expect(pairs.height, lessThan(0.85 * sheet.height));
      await choose('Tenor');
      expect(sheetOf(tester, 1).parts, hasLength(1));
      expect(sheetOf(tester, 1).spelling.clef, StaffClef.treble8);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      player.dispose();
    });

    testWidgets('a lyre part says how to tune, and has the lyre play', (
      tester,
    ) async {
      await pump(tester, [verse(1, poetic: true)]);
      await tester.tap(find.byKey(const ValueKey('sheet-part')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lyre').last);
      await tester.pumpAndSettle();
      expect(player.settings.instrument, ChantInstrument.lyre);
      expect(player.settings.sound, ChantSound.both);
      expect(sheetOf(tester, 1).spelling.clef, StaffClef.treble);
      expect(find.textContaining('Retune: D to D♯'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('sheet-easier')));
      await tester.pumpAndSettle();
      expect(find.text('Retune: G to G♯ (3 strings)'), findsOneWidget);
      expect(find.byKey(const ValueKey('sheet-easier')), findsNothing);
      await tester.pumpWidget(const SizedBox());
      player.dispose();
    });

    // To look at: SHEET_JSON holds verses as lists of syllables, SHEET_SHOT the
    // folder the pictures go to.
    final shot = Platform.environment['SHEET_SHOT'];
    testWidgets('pictures', skip: shot == null, (tester) async {
      Future<void> font(String family, String path) async {
        final bytes = File(path).readAsBytesSync();
        await (FontLoader(
          family,
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }

      await tester.runAsync(() async {
        await font('Haqor Music', 'fonts/HaqorMusic.otf');
        await font('Cardo', 'fonts/Cardo-Regular.ttf');
        await font('Roboto', 'fonts/DavidLibre-Regular.ttf');
        final icons = Platform.environment['SHEET_ICONS'];
        if (icons != null) await font('MaterialIcons', icons);
      });
      final rows =
          jsonDecode(
                File(Platform.environment['SHEET_JSON']!).readAsStringSync(),
              )
              as List;
      List<int> ints(Object? l) => (l! as List).cast<int>();
      final passages = <int, Map<int, List<ChantSyllableEntry>>>{};
      var last = (0, 0), part = -1;
      for (final r in rows.cast<List<Object?>>()) {
        final at = (r[0]! as int, r[1]! as int);
        if (at.$1 != last.$1 || at.$2 < last.$2) part++;
        last = at;
        ((passages[part] ??= {})[at.$2] ??= []).add(
          syl(
            r[2]! as int,
            r[4]! as String,
            r[5]! as String,
            ints(r[7]),
            text: r[3]! as String,
            coda: r[6]! as String,
            ornate: [
              for (final n in r[8]! as List)
                ChantNoteEntry(sign: ints(n)[0], offset: ints(n)[1]),
            ],
            stressed: r[9]! as bool,
            light: r[10]! as bool,
            pause: r[11]! as int,
            selah: r[12]! as bool,
            refrain: r[13]! as bool,
          ),
        );
      }
      for (final (i, size, settings, prefs) in [
        (0, const Size(900, 1000), const ChantSettings(), <String, Object>{}),
        (
          0,
          const Size(390, 900),
          const ChantSettings(tonic: 51),
          <String, Object>{},
        ),
        (
          2,
          const Size(900, 1000),
          const ChantSettings(tonic: 44, selah: ChantSelah.harp, stress: 2),
          <String, Object>{'chant_sheet_words': 'hebrew'},
        ),
        (
          1,
          const Size(900, 1000),
          const ChantSettings(),
          <String, Object>{'chant_sheet_part': 'flute'},
        ),
        (
          3,
          const Size(900, 700),
          const ChantSettings(),
          <String, Object>{'chant_sheet_part': 'lyre'},
        ),
        for (final (n, part) in ChantVoice.values.indexed)
          (
            0,
            Size(901.0 + n, 700),
            const ChantSettings().inHarmony(true).copyWith(voice: part),
            <String, Object>{'chant_sheet_part': 'voice'},
          ),
        for (final (i, size, voice) in [
          (0, const Size(915, 1200), ChantVoice.tenor),
          (0, const Size(392, 900), ChantVoice.alto),
          (1, const Size(916, 1200), ChantVoice.alto),
          (3, const Size(917, 1200), ChantVoice.soprano),
        ])
          (
            i,
            size,
            const ChantSettings().inHarmony(true).copyWith(voice: voice),
            <String, Object>{'chant_sheet_part': 'pairs'},
          ),
        // All four together, prose, a narrow screen and a psalm.
        for (final (i, size) in [
          (0, const Size(905, 1200)),
          (0, const Size(391, 900)),
          (1, const Size(906, 1200)),
          (3, const Size(907, 1200)),
        ])
          (
            i,
            size,
            const ChantSettings().inHarmony(true),
            <String, Object>{'chant_sheet_part': 'all'},
          ),
      ]) {
        await pump(
          tester,
          [
            for (final MapEntry(:key, :value) in passages[i]!.entries)
              ChantVerseEntry(
                verse: key,
                poetic: i == 1 || i == 2,
                syllables: value,
              ),
          ],
          size: size,
          settings: settings,
          prefs: prefs,
        );
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byType(RepaintBoundary).first,
        );
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1.5);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File(
            '$shot/sheet-$i-${size.width.round()}.png',
          ).writeAsBytesSync(png!.buffer.asUint8List());
        });
        await tester.pumpWidget(const SizedBox());
        player.dispose();
      }
    });
  });
}
