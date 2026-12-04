import 'dart:math';

import 'package:chahut/game/engine.dart';
import 'package:chahut/game/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const pack = Pack(
    id: 't',
    name: 'Test',
    desc: '',
    color: 0xFFD9CFC2,
    adult: false,
    cards: [
      CardDef(packId: 't', type: CardType.dare, text: '{p1}, défi doux. Refus : {T} {2}.', level: 1),
      CardDef(packId: 't', type: CardType.dare, text: '{p1}, défi moyen. Refus : {T} {2}.', level: 2),
      CardDef(packId: 't', type: CardType.dare, text: '{p1}, défi fort. Refus : {T} {3}.', level: 3),
    ],
  );

  GameEngine engine(GameSettings s) => GameEngine(
        packs: const [pack],
        players: const ['Inès', 'Karim', 'Léa'],
        settings: s,
        random: Random(3),
      );

  test('penalty words change mid-game', () {
    final e = engine(const GameSettings(bomb: false));
    e.next();
    e.updateSettings(e.settings.copyWith(mode: PenaltyMode.squats));
    expect(e.words.unitPlural, 'squats');
    final c = e.next()!;
    expect(c.text, contains('squat'));
  });

  test('lower intensity rebuilds the deck', () {
    final e = engine(const GameSettings(bomb: false, intensity: 3, length: 0));
    e.updateSettings(e.settings.copyWith(intensity: 1));
    for (var i = 0; i < 10; i++) {
      expect(e.next()!.text, contains('doux'));
    }
  });

  test('a filter with no card keeps the old deck', () {
    const onlyStrong = Pack(
      id: 's',
      name: 'Fort',
      desc: '',
      color: 0xFFD9CFC2,
      adult: false,
      cards: [CardDef(packId: 's', type: CardType.dare, text: 'Fort.', level: 3)],
    );
    final e = GameEngine(
      packs: const [onlyStrong],
      players: const ['A', 'B'],
      settings: const GameSettings(bomb: false, intensity: 3),
      random: Random(1),
    );
    e.updateSettings(e.settings.copyWith(intensity: 1));
    expect(e.settings.intensity, 3);
    expect(e.next(), isNotNull);
  });

  test('contact cards carry a consent line without penalty', () {
    const adult = Pack(
      id: 'a',
      name: 'Adulte',
      desc: '',
      color: 0xFF7A1F30,
      adult: true,
      cards: [
        CardDef(packId: 'a', type: CardType.dare, text: '{p1}, un slow avec {p2}.', level: 3, extra: {'x': 1}),
      ],
    );
    final e = GameEngine(
      packs: const [adult],
      players: const ['A', 'B'],
      settings: const GameSettings(bomb: false, intensity: 3, contact: true),
      random: Random(1),
    );
    final c = e.next()!;
    expect(c.contact, isTrue);
    expect(c.footer, contains('sans aucune pénalité'));
    expect(DrawnCard.fromJson(c.toJson()).contact, isTrue);
  });
}
