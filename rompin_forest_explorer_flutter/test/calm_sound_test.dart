import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rompin_forest_explorer/services/calm_sound_service.dart';
import 'package:rompin_forest_explorer/theme/app_theme.dart';
import 'package:rompin_forest_explorer/views/main_tab_view.dart';

class FakePlayer implements AudioPlayer {
  final calls = <String>[];
  final playingEvents = StreamController<bool>.broadcast(sync: true);
  double level = 1;
  bool fail = false;

  @override
  Stream<bool> get playingStream => playingEvents.stream;

  @override
  dynamic noSuchMethod(Invocation i) {
    if (i.memberName == #setVolume) {
      level = i.positionalArguments.first as double;
      return Future<void>.value();
    }
    if (i.memberName == #setAsset) {
      if (fail) return Future<Duration?>.error(StateError('missing'));
      calls.add(i.positionalArguments.first as String);
      return Future<Duration?>.value(Duration.zero);
    }
    if (i.memberName == #setLoopMode) {
      calls.add('${i.positionalArguments.first}');
      return Future<void>.value();
    }
    if (i.memberName == #play || i.memberName == #stop) {
      calls.add(i.memberName == #play ? 'play' : 'stop');
      return Future<void>.value();
    }
    if (i.memberName == #dispose) return Future<void>.value();
    return super.noSuchMethod(i);
  }
}

void main() {
  late FakePlayer player;
  late CalmSoundService service;
  setUp(() {
    player = FakePlayer();
    service = CalmSoundService.instance = CalmSoundService(
      createPlayer: () => player,
    );
  });

  Future<void> pumpBar(
    WidgetTester tester, {
    bool facilitator = false,
    Size size = const Size(390, 844),
    double scale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          bottomNavigationBar: AppBottomNavigationBar(
            isFacilitator: facilitator,
            currentIndex: 0,
            onSelected: (_) {},
          ),
        ),
      ),
    );
  }

  test('every sound is bundled', () {
    expect(CalmSound.values, hasLength(3));
    for (final sound in CalmSound.values) {
      expect(File(sound.asset).lengthSync(), greaterThan(100000));
    }
  });

  testWidgets('child picks, changes and stops a sound', (tester) async {
    await pumpBar(tester);
    await tester.tap(find.text('Bunyi Tenang'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hujan'));
    await tester.pump();
    expect(service.current, CalmSound.rain);
    expect(player.calls, [CalmSound.rain.asset, 'LoopMode.one', 'play']);
    expect(player.level, 0, reason: 'starts silent');
    await tester.pump(const Duration(seconds: 2));
    expect(player.level, 1, reason: 'fades in');

    await tester.tap(find.text('Ombak'));
    await tester.pump(const Duration(seconds: 2));
    expect(service.current, CalmSound.waves);
    expect(find.text('Sedang dimainkan'), findsOneWidget);

    await tester.tap(find.text('Ombak'));
    await tester.pump();
    expect(service.current, isNull);
    expect(player.calls.last, 'stop');
  });

  testWidgets('sound continues after leaving and stops from the bar', (
    tester,
  ) async {
    await pumpBar(tester);
    await tester.tap(find.text('Bunyi Tenang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muzik lembut'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(service.current, CalmSound.music);
    await tester.tap(find.text('Henti'));
    await tester.pump();
    expect(service.current, isNull);
    expect(find.text('Bunyi Tenang'), findsOneWidget);
  });

  testWidgets('a phone call pauses and resumes the shown state', (
    tester,
  ) async {
    await service.play(CalmSound.rain);
    player.playingEvents.add(false);
    expect(service.current, isNull);
    player.playingEvents.add(true);
    expect(service.current, CalmSound.rain);
    await service.stop();
  });

  testWidgets('a failure explains itself and can be retried', (tester) async {
    player.fail = true;
    await service.play(CalmSound.rain);
    expect(service.current, isNull);
    expect(service.error, isNotNull);
    player.fail = false;
    await service.play(CalmSound.rain);
    expect(service.error, isNull);
    expect(service.current, CalmSound.rain);
    await service.stop();
  });

  testWidgets('facilitators do not see the child button', (tester) async {
    await pumpBar(tester, facilitator: true);
    expect(find.text('Bunyi Tenang'), findsNothing);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await pumpBar(tester, size: const Size(320, 568), scale: 2);
    await service.play(CalmSound.music);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Muzik lembut'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await service.stop();
  });
}
