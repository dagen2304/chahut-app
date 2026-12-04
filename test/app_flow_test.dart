import 'package:chahut/main.dart';
import 'package:chahut/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<AppState> boot(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await tester.runAsync(state.load);
    await tester.pumpWidget(ChahutApp(state: state));
    await tester.pumpAndSettle();
    return state;
  }

  testWidgets('age screen, then a mode, then a few cards', (tester) async {
    final state = await boot(tester);

    expect(find.text('Un jeu de soirée pour adultes'), findsOneWidget);
    await tester.tap(find.text('J’ai 18 ans ou plus'));
    await tester.pumpAndSettle();
    expect(state.ageOk, isTrue);
    expect(find.text('Choisis ta soirée'), findsOneWidget);

    await tester.tap(find.text('Entre amis'));
    await tester.pumpAndSettle();
    expect(state.game, isNotNull);
    expect(state.modeId, 'amis');
    // Keep the bomb away: this test only walks through cards.
    state.updateSettings(state.settings.copyWith(bomb: false));
    await tester.pumpAndSettle();
    expect(find.text('Touche l’écran pour continuer'), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Touche l’écran pour continuer'));
      await tester.pumpAndSettle();
    }
    expect(state.game!.drawn, greaterThanOrEqualTo(5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('pause sheet changes the penalties mid-game', (tester) async {
    final state = await boot(tester);
    state.passAgeGate();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Entre amis'));
    await tester.pumpAndSettle();
    state.updateSettings(state.settings.copyWith(bomb: false));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Pause et réglages'));
    await tester.pumpAndSettle();
    expect(find.text('Partie en pause'), findsOneWidget);

    await tester.ensureVisible(find.text('Squats'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Squats'));
    await tester.pumpAndSettle();
    expect(state.game!.words.unitPlural, 'squats');

    await tester.ensureVisible(find.text('Reprendre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reprendre'));
    await tester.pumpAndSettle();
    expect(find.text('Partie en pause'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('players can be reordered from the app state', (tester) async {
    final state = await boot(tester);
    state.passAgeGate();
    await tester.pumpAndSettle();

    final first = state.players.first;
    state.movePlayer(0, state.players.length);
    expect(state.players.last, first);
  });
}
