import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/widgets/place_map.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('all lossless terrain layers decode and share their images', () async {
    final layers = await Relief.load();
    expect(layers, hasLength(11));
    for (final layer in layers) {
      expect(layer.file, endsWith('.webp'));
      final a = layer.image(Colors.white, dark: false);
      final b = layer.image(Colors.white, dark: false);
      final image = await a;
      expect(await b, same(image));
      expect(await layer.image(Colors.white, dark: false), same(image));
      expect(image.width, greaterThan(0));
    }
  });
}
