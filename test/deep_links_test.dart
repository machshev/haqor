import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haqor/src/commentary.dart';
import 'package:haqor/src/deep_links.dart';
import 'package:haqor/src/element_hub.dart';

ElementHub _hub(List<ElementRef> opened) => ElementHub(
  commentary: CommentaryStore(),
  changes: ChangeNotifier(),
  useEnglishBookNames: () => true,
  open: opened.add,
  isInStudy: (_) => false,
  toggleStudy: (_) async => false,
  addCommentary: (_) async => false,
  linkCommentary: (_) async => false,
  onCommentaryAction: (_, _) {},
);

void main() {
  tearDown(() => elementHub.value = null);

  testWidgets('a link that comes before the reader opens once it is up', (
    tester,
  ) async {
    final opened = <ElementRef>[];
    handleLink(Uri.parse('https://machshev.github.io/haqor/#/Gen.1.1-3'));
    await tester.pump();
    expect(opened, isEmpty);
    elementHub.value = _hub(opened);
    await tester.pump();
    await tester.pump();
    expect(opened.map((e) => e.key), ['passage:0:1:1-1:3']);
  });

  testWidgets('a link while the reader is up opens at once', (tester) async {
    final opened = <ElementRef>[];
    elementHub.value = _hub(opened);
    handleLink(Uri.parse('https://machshev.github.io/haqor/#/name/1234?l=X'));
    expect(opened.single.key, 'name:1234');
  });

  testWidgets('other links open nothing', (tester) async {
    final opened = <ElementRef>[];
    elementHub.value = _hub(opened);
    handleLink(Uri.parse('https://example.org/haqor/#/Gen.1.1'));
    handleLink(Uri.parse('https://machshev.github.io/haqor/'));
    expect(opened, isEmpty);
  });
}
