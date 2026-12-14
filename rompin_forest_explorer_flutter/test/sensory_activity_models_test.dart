import 'package:flutter_test/flutter_test.dart';
import 'package:rompin_forest_explorer/models/sensory_activity_models.dart';

void main() {
  test('Activity 2 uses the confirmed station order', () {
    expect(SensoryStationConfig.all.map((station) => station.id), [
      'seeing',
      'hearing',
      'touching',
      'smelling',
    ]);
  });

  test('Activity 2 progress is 0, 25, 50, 75 and 100 percent', () {
    for (var processed = 0; processed <= 4; processed++) {
      final stations = SensoryStationConfig.all.indexed.map((entry) {
        final response = SensoryStationResponse.empty(entry.$2);
        return entry.$1 < processed
            ? response.copyWith(
                status: SensoryStationStatus.completed,
                completionMethod: 'response',
              )
            : response;
      }).toList();
      expect(
        SensoryActivityState(stations: stations).percentage,
        processed * 25,
      );
    }
  });

  test('skipped stations are processed but not completed', () {
    final stations = SensoryStationConfig.all
        .map(
          (config) => SensoryStationResponse.empty(config).copyWith(
            status: SensoryStationStatus.skipped,
            completionMethod: 'skipped',
          ),
        )
        .toList();
    final state = SensoryActivityState(stations: stations);
    expect(state.completedCount, 0);
    expect(state.skippedCount, 4);
    expect(state.processedCount, 4);
    expect(state.percentage, 100);
  });
}
