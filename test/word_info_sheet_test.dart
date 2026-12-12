import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/widgets/word_info_sheet.dart';

void main() {
  test('מוֹעֲדֵי omits the dictionary gloss but keeps contextual state', () {
    const fallback =
        'Noun (appointment; time; festival; year; assembly; congregation; place of meeting; signal)';
    expect(morphologyStateLabel(fallback), isNull);
    expect(morphologyStateLabel('Construct'), 'Construct');
    expect(morphologyStateLabel(null), isNull);
  });

  test('noun labels retain suffixes and morphological annotations', () {
    expect(morphologyStateLabel('Noun (tent) + 3ms'), '3ms');
    expect(morphologyStateLabel('Irregular (hand) + 1cs'), 'Irregular + 1cs');
    const geminate = 'Sg + 3ms (geminate)';
    expect(morphologyStateLabel(geminate), geminate);
  });
}
