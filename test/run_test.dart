import 'dart:async';
import 'package:antra/run.dart';
import 'package:antra/map_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'store_test.dart' show fresh;

void main() {
  test('discard cancels active GPS tracking and clears the route', () async {
    final tracker = RunTracker();
    final store = await fresh();
    var cancelled = false;
    final positions = StreamController<Never>(onCancel: () {
      cancelled = true;
    });
    tracker
      ..running = true
      ..started = DateTime.now()
      ..meters = 200
      ..route = [
        [0.0, 0.0],
      ]
      ..sub = positions.stream.listen((_) {});

    await tracker.discard();
    await positions.close();

    expect(cancelled, isTrue);
    expect(tracker.running, isFalse);
    expect(tracker.route, isEmpty);
    expect(tracker.meters, 0);
    expect(await tracker.stop(store), isFalse);
    expect(store.history, isEmpty);
  });

  test('a run being stopped cannot repopulate deleted history', () async {
    final tracker = RunTracker();
    final store = await fresh();
    final cancellation = Completer<void>();
    final positions = StreamController<Never>(onCancel: () => cancellation.future);
    tracker
      ..running = true
      ..started = DateTime.now()
      ..meters = 200
      ..sub = positions.stream.listen((_) {});

    final stopped = tracker.stop(store);
    await tracker.discard();
    await store.reset();
    cancellation.complete();

    expect(await stopped, isFalse);
    expect(store.history, isEmpty);
    expect(store.hasAutoBackup, isFalse);
    await positions.close();
  });

  test('pause and resume freeze elapsed time', () async {
    final tracker = RunTracker()
      ..running = true
      ..started = DateTime.now().subtract(const Duration(seconds: 10));
    tracker.togglePause();
    expect(tracker.paused, isTrue);
    final t1 = tracker.elapsed.inMilliseconds;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final t2 = tracker.elapsed.inMilliseconds;
    expect(t2 - t1, lessThan(20));
    tracker.togglePause();
    expect(tracker.paused, isFalse);
  });

  test('googleMapsMode maps activities cleanly', () {
    expect(googleMapsMode('Cycling'), 'bicycling');
    expect(googleMapsMode('Running'), 'walking');
    expect(googleMapsMode('Walking'), 'walking');
  });
}
