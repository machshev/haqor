import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/meetings/meeting.dart';
import 'package:haqor/src/meetings/programme_import.dart';
import 'package:haqor/src/meetings/table_files.dart';

final now = DateTime(2026, 12, 31);

ProgrammeRead read(String text, {String title = ''}) {
  final rows = tableFromText(text);
  final plan = ImportPlan.guess((title: title, rows: rows), now: now);
  return readProgramme(rows, plan);
}

/// "2027-01-03 memorial A Brown/J Smith The way".
List<String> lines(ProgrammeRead read) => [
  for (final m in read.meetings)
    [
      dayKey(m.date),
      m.kind.name,
      if (m.title.isNotEmpty) m.title,
      '${m.person(Duty.speaker)}/${m.person(Duty.presiding)}',
      if (m.subject.isNotEmpty) m.subject,
    ].join(' '),
];

Uint8List zip(Map<String, String> files) {
  final archive = Archive();
  for (final MapEntry(:key, :value) in files.entries) {
    archive.addFile(ArchiveFile.bytes(key, utf8.encode(value)));
  }
  return ZipEncoder().encodeBytes(archive);
}

void main() {
  test('one row a week, each meeting in its own columns', () {
    final programme = read(
      'Date\tPresiding\tExhortation\tPresiding\tLecture\tSubject\tBible Class\n'
      '3rd Jan\tA Brown\tJ Smith\tC Green\tD White\tThe hope of Israel\tE Black\n'
      '10th Jan\tC Green\tD White\t-\t\t\tJ Smith\n',
    );
    expect(programme.warnings, isEmpty);
    expect(lines(programme), [
      '2027-01-03 memorial J Smith/A Brown',
      '2027-01-03 lecture D White/C Green The hope of Israel',
      // A week's class is on the Wednesday after its Sunday.
      '2027-01-06 bibleClass E Black/',
      '2027-01-10 memorial D White/C Green',
      '2027-01-13 bibleClass J Smith/',
    ]);
  });

  test('headings over groups of columns, with dates of their own', () {
    final programme = read(
      'Programme January to March 2027\n'
      '\tSunday Morning\t\tSunday Evening\t\t\tBible Class\t\t\n'
      'Date\tPresident\tSpeaker\tPresident\tSpeaker\tTitle\tDate\tSpeaker\tSubject\n'
      '3/1\tA Brown\tJ Smith\tC Green\tD White\tHope\t6/1\tE Black\tRuth 1\n'
      '10/1\tC Green\tD White\tA Brown\tJ Smith\tFaith\t13/1\tE Black\tRuth 2\n',
    );
    expect(programme.warnings, isEmpty);
    expect(lines(programme), [
      '2027-01-03 memorial J Smith/A Brown',
      '2027-01-03 lecture D White/C Green Hope',
      '2027-01-06 bibleClass E Black/ Ruth 1',
      '2027-01-10 memorial D White/C Green',
      '2027-01-10 lecture J Smith/A Brown Faith',
      '2027-01-13 bibleClass E Black/ Ruth 2',
    ]);
  });

  test('one row a meeting, the date given once', () {
    final programme = read(
      'Date,Meeting,Speaker,Presiding,Subject,Door,Tech\n'
      '"Sunday, 3 January 2027",Breaking of Bread,J Smith,A Brown,,F Gray,G Gold\n'
      ',Lecture,D White,C Green,"Hope, faith and love",,\n'
      'Sat 9 Jan,Fraternal,H Hall,A Brown,Unity,,\n',
    );
    expect(programme.warnings, isEmpty);
    expect(lines(programme), [
      '2027-01-03 memorial J Smith/A Brown',
      '2027-01-03 lecture D White/C Green Hope, faith and love',
      '2027-01-09 other Fraternal H Hall/A Brown Unity',
    ]);
    expect(programme.meetings.first.person(Duty.door), 'F Gray');
    expect(programme.meetings.first.person(Duty.tech), 'G Gold');
  });

  test('months over the dates, running into the next year', () {
    final programme = read(
      'Date\tPresiding\tExhortation\n'
      'December\t\t\n'
      'Sun 27\tA Brown\tJ Smith\n'
      'January\t\t\n'
      'Sun 3\tC Green\tD White\n',
    );
    expect(programme.warnings, isEmpty);
    expect(lines(programme), [
      '2026-12-27 memorial J Smith/A Brown',
      '2027-01-03 memorial D White/C Green',
    ]);
  });

  test('the title says which meeting, and the speaker cell the subject', () {
    final rows = [
      ['Date', 'Speaker', 'President'],
      ['Wed 6 Jan', 'E Black\nThe book of\nRuth', 'A Brown'],
    ];
    final plan = ImportPlan.guess((
      title: 'Bible Class Programme',
      rows: rows,
    ), now: now);
    expect(plan.kind, MeetingKind.bibleClass);
    expect(lines(readProgramme(rows, plan)), [
      '2027-01-06 bibleClass E Black/A Brown The book of Ruth',
    ]);
  });

  test('a year whose days are wrong is doubted', () {
    final rows = tableFromText('Date\tExhortation\nSun 3 Jan\tJ Smith\n');
    final plan = ImportPlan.guess((title: '', rows: rows), now: now);
    expect(plan.year, 2027);
    final wrong = readProgramme(rows, plan.copyWith(year: 2026));
    expect(wrong.warnings.single, contains('is the year right?'));
  });

  test('rows without a date are said to be left out', () {
    final rows = tableFromText(
      'Date\tExhortation\n\tJ Smith\n3 Jan\tA Brown\n',
    );
    final plan = ImportPlan.guess((title: '', rows: rows), now: now);
    final programme = readProgramme(rows, plan.copyWith(headerRows: 1));
    expect(programme.meetings, hasLength(1));
    expect(programme.warnings.single, contains('has no date'));
  });

  test('dates as people write them', () {
    String? on(String text) {
      final d = WrittenDate.parse(text);
      return d == null ? null : '${d.year}-${d.month}-${d.day}';
    }

    expect(on('3/1/27'), '2027-1-3');
    expect(on('03.01.2027'), '2027-1-3');
    expect(on('Sunday 3rd January 2027'), '2027-1-3');
    expect(on('Jan 3'), 'null-1-3');
    expect(on('3-Jan-27'), '2027-1-3');
    expect(on("3 Sept '27"), '2027-9-3');
    expect(on('Weds 6th'), 'null-null-6');
    expect(on('March 2027'), '2027-3-null');
    expect(on('32 Jan'), isNull);
    expect(on('J Smith'), isNull);
    expect(on('Mark'), isNull);
    expect(on('May Smith'), isNull);
  });

  test('a Word table, with cells merged across and down', () {
    String cell(String text, [String properties = '']) =>
        '<w:tc><w:tcPr>$properties</w:tcPr>'
        '<w:p><w:r><w:t>$text</w:t></w:r></w:p></w:tc>';
    final tables = readTables(
      'programme.docx',
      zip({
        'word/document.xml':
            '<w:document xmlns:w="urn:w"><w:body>'
            '<w:p><w:r><w:t>Bedford 2027</w:t></w:r></w:p><w:tbl>'
            '<w:tr>${cell('Date')}${cell('Morning', '<w:gridSpan w:val="2"/>')}</w:tr>'
            '<w:tr>${cell('')}${cell('Presiding')}${cell('Speaker')}</w:tr>'
            '<w:tr>${cell('3 Jan', '<w:vMerge w:val="restart"/>')}${cell('A Brown')}${cell('J Smith')}</w:tr>'
            '<w:tr>${cell('', '<w:vMerge/>')}${cell('')}${cell('and G Gold')}</w:tr>'
            '</w:tbl></w:body></w:document>',
      }),
    );
    expect(tables.single.title, 'Bedford 2027');
    expect(tables.single.rows, [
      ['Date', 'Morning', ''],
      ['', 'Presiding', 'Speaker'],
      ['3 Jan', 'A Brown', 'J Smith'],
      ['3 Jan', '', 'and G Gold'],
    ]);
  });

  test('a spreadsheet, its dates kept as numbers', () {
    final tables = readTables(
      'programme.xlsx',
      zip({
        'xl/workbook.xml':
            '<workbook xmlns:r="urn:r"><sheets>'
            '<sheet name="Lectures" r:id="r1"/></sheets></workbook>',
        'xl/_rels/workbook.xml.rels':
            '<Relationships><Relationship Id="r1" '
            'Target="worksheets/sheet1.xml"/></Relationships>',
        'xl/sharedStrings.xml':
            '<sst><si><t>Date</t></si><si><t>Speaker</t></si>'
            '<si><r><t>J </t></r><r><t>Smith</t></r></si></sst>',
        'xl/styles.xml':
            '<styleSheet><numFmts><numFmt numFmtId="170" '
            'formatCode="ddd d mmm"/></numFmts><cellXfs>'
            '<xf numFmtId="0"/><xf numFmtId="170"/></cellXfs></styleSheet>',
        'xl/worksheets/sheet1.xml':
            '<worksheet><sheetData>'
            '<row><c r="A1" t="s"><v>0</v></c><c r="B1" t="s"><v>1</v></c></row>'
            '<row><c r="A2" s="1"><v>46390</v></c><c r="B2" t="s"><v>2</v></c></row>'
            '</sheetData></worksheet>',
      }),
    );
    expect(tables.single.title, 'Lectures');
    expect(tables.single.rows.last, ['2027-01-03', 'J Smith']);
    final plan = ImportPlan.guess(tables.single, now: now);
    expect(lines(readProgramme(tables.single.rows, plan)), [
      '2027-01-03 lecture J Smith/',
    ]);
  });

  const rota =
      'Date\tPres\tSpeaker\tEcclesia\tTitle\tHost\tTable\tDoor\t1st col\t2nd col\t3rd col\tVisitors note\tOther note\tCleaning\n'
      'Jan 03\tXY\tA Brown\tOldtown\tHope\tQQ\tVX\tYV\tP\tb\tWelfare\tOne\tTwo\tXQ/ZQ\n'
      'Jan 10\tPMc\tP McKay\tNewtown\tFaith ... and love\t\tQV\tXY\tB\tG\t\tOne\tTwo\tQQ\n';
  // Pasted through something that makes each tab four spaces.
  for (final (how, text) in [
    ('tabs', rota),
    ('spaces', rota.replaceAll('\t', '    ')),
  ]) {
    test('a row for the whole Sunday, between $how', () {
      final programme = read(text);
      expect(programme.warnings, isEmpty);
      expect(lines(programme), [
        '2027-01-03 memorial A Brown (Oldtown)/XY',
        '2027-01-03 lecture A Brown (Oldtown)/XY Hope',
        '2027-01-10 memorial P McKay (Newtown)/PMc',
        '2027-01-10 lecture P McKay (Newtown)/PMc Faith ... and love',
      ]);
      final [first, _, morning, evening] = programme.meetings;
      expect(first.person(Duty.host), 'QQ');
      expect(morning.people, {
        'presiding': 'PMc',
        'speaker': 'P McKay (Newtown)',
        'table': 'QV',
        'door': 'XY',
        'cleaning': 'QQ',
      });
      expect(first.collections, ['Preaching', 'Building', 'Welfare']);
      expect(morning.collections, ['Building', 'General']);
      expect(evening.collections, isEmpty);
      expect(Meeting.fromJson(morning.toJson())!.toJson(), morning.toJson());
      expect(morning.note, 'Visitors note: One · Other note: Two');
      expect(evening.people.keys, ['presiding', 'speaker', 'door']);
      expect(evening.note, '');
    });
  }

  test(
    'titled talks on Sundays, with no sign of the morning, are lectures',
    () {
      expect(lines(read('Date\tSpeaker\tTitle\n3 Jan\tE Black\tHope\n')), [
        '2027-01-03 lecture E Black/ Hope',
      ]);
    },
  );

  test('columns only lined up by spaces', () {
    expect(
      tableFromText('Date    Speaker\n3 Jan   J Smith\n10 Jan  A Brown\n'),
      [
        ['Date', 'Speaker'],
        ['3 Jan', 'J Smith'],
        ['10 Jan', 'A Brown'],
      ],
    );
  });

  test('midweek dates are a Bible class', () {
    expect(lines(read('Date\tSpeaker\tSubject\nJan 6 2027\tE Black\tRuth\n')), [
      '2027-01-06 bibleClass E Black/ Ruth',
    ]);
  });

  test('files that hold no table say what to do instead', () {
    for (final (name, bytes) in [
      ('programme.pdf', utf8.encode('%PDF-1.7')),
      ('programme.doc', Uint8List.fromList([0xd0, 0xcf])),
      ('programme.docx', Uint8List.fromList([0x50, 0x4b, 3, 4, 9])),
      ('other.zip', zip({'a.txt': 'a'})),
    ]) {
      expect(() => readTables(name, bytes), throwsFormatException);
    }
  });
}
