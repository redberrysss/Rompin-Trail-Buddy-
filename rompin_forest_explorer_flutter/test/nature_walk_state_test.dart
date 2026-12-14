import 'package:flutter_test/flutter_test.dart';
import 'package:rompin_forest_explorer/models/nature_walk_state.dart';

void main() {
  test('Nature Walk uses the confirmed six-item order', () {
    expect(NatureWalkItem.defaults.map((item) => item.name), [
      'Burung',
      'Rama-rama',
      'Serangga',
      'Daun',
      'Bunga',
      'Pokok',
    ]);
  });

  test('progress percentage floors processed items over six', () {
    for (var processed = 0; processed <= 6; processed++) {
      final items = NatureWalkItem.defaults.indexed.map((entry) {
        return entry.$1 < processed
            ? entry.$2.copyWith(
                status: ObservationStatus.completed,
                completionMethod: 'manual',
              )
            : entry.$2;
      }).toList();
      final state = NatureWalkState(items: items);
      expect(state.percentage, [0, 16, 33, 50, 66, 83, 100][processed]);
    }
  });

  test('skipped items count as processed but not detected', () {
    final items = NatureWalkItem.defaults
        .map(
          (item) => item.copyWith(
            status: ObservationStatus.skipped,
            completionMethod: 'skipped',
          ),
        )
        .toList();
    final state = NatureWalkState(items: items);
    expect(state.completedCount, 0);
    expect(state.skippedCount, 6);
    expect(state.processedCount, 6);
    expect(state.isComplete, isTrue);
  });
}
