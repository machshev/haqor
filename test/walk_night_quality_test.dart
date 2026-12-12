import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/walkthrough/gpu_walk.dart';

void main() {
  test('sustained slow frames drop shadows before resolution', () {
    final q = NightQuality();
    for (final ms in [250, 250, 35, 250, 250]) {
      expect(q.record(ms.toDouble(), tracing: true), isFalse);
    }
    expect(q.record(250, tracing: true), isTrue);
    expect(q.shadows, isFalse);
    expect(q.scale, 1);
    for (var i = 0; i < 9; i++) {
      q.record(100, tracing: true);
    }
    expect(q.scale, 0.5);
    for (var i = 0; i < 60; i++) {
      q.record(15, tracing: true);
    }
    expect(q.scale, 1);
    expect(q.shadows, isFalse);
  });

  test('without rays the first reduction saves pixels', () {
    final q = NightQuality();
    for (var i = 0; i < 3; i++) {
      q.record(250, tracing: false);
    }
    expect(q.scale, 0.75);
  });
}
