import 'package:flutter_test/flutter_test.dart';
import 'package:rompin_forest_explorer/models/treasure_hunt_state.dart';

void main() {
  test('treasure order matches the confirmed flow', () {
    expect(TreasureItem.defaults.map((e) => e.name), [
      'Daun Besar',
      'Daun Kecil',
      'Batu Licin',
      'Bunga Berwarna',
      'Ranting Panjang',
    ]);
  });
  test('progress uses processed completed and skipped items', () {
    for (var count = 0; count <= 5; count++) {
      final items = TreasureItem.defaults.indexed
          .map(
            (entry) => entry.$1 < count
                ? entry.$2.copyWith(
                    status: entry.$1.isEven
                        ? TreasureStatus.completed
                        : TreasureStatus.skipped,
                  )
                : entry.$2,
          )
          .toList();
      final state = TreasureHuntState(items: items);
      expect(state.processedCount, count);
      expect(state.percentage, count * 20);
    }
  });
}
