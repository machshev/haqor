import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haqor/src/walkthrough/gpu_walk.dart';

void main() {
  test('only Linux Moab starts with GPU shadows off', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        initialWalkShadows('tabernacle-moab'),
        !kIsWeb && platform == TargetPlatform.linux ? isFalse : isNull,
      );
      expect(initialWalkShadows('tabernacle'), isNull);
    }
  });
  test('a transient black readback never replaces the visible frame', () {
    final guard = WalkFrameGuard();
    final night = Uint8List.fromList([0, 0, 0, 255, 0, 0, 2, 255]);
    final blank = Uint8List.fromList([0, 0, 0, 255, 1, 1, 1, 255]);
    expect(guard.accepts(night, 2, 1), isTrue);
    expect(guard.accepts(blank, 2, 1), isFalse);
    expect(guard.accepts(blank, 2, 1), isFalse);
    expect(guard.exhausted, isFalse);
    expect(guard.accepts(night, 2, 1), isTrue);
    expect(guard.accepts(blank, 2, 1), isFalse);
    expect(guard.exhausted, isFalse);
  });

  test(
    'persistent empty, truncated or transparent frames trigger fallback',
    () {
      final guard = WalkFrameGuard();
      expect(guard.accepts(Uint8List(0), 0, 0), isFalse);
      expect(
        guard.accepts(Uint8List.fromList([255, 255, 255, 255]), 2, 1),
        isFalse,
      );
      expect(guard.exhausted, isFalse);
      expect(
        guard.accepts(Uint8List.fromList([255, 255, 255, 0]), 1, 1),
        isFalse,
      );
      expect(guard.exhausted, isTrue);
    },
  );
}
