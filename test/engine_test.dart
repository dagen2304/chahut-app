import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:chahut/game/engine.dart';
import 'package:chahut/game/models.dart';
import 'package:chahut/game/modes.dart';
import 'package:flutter_test/flutter_test.dart';

const _packIds = [
  'apero',
  'filet',
  'potins',
  'aveux',
  'dilemmes',
  'tribunal',
  'chrono',
  'afterwork',
  'duo',
  'piment',
  'brulant',
  'duocoquin',
];

List<Pack> _loadPacks() {
  return _packIds.map((id) {
    final raw = File('assets/packs/$id.json').readAsStringSync();
    return Pack.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }).toList();
}

void main() {
  final packs = _loadPacks();
  const players = ['Inès', 'Karim', 'Léa', 'Tom'];

  group('packs', () {
    test('twelve packs, at least forty cards each, more for couples and 18+', () {
      expect(packs.length, 12);
      for (final p in packs) {
        expect(p.cards.length, greaterThanOrEqualTo(40), reason: p.id);
      }
      for (final id in ['duo', 'duocoquin', 'piment', 'brulant']) {
        expect(packs.firstWhere((p) => p.id == id).cards.length, greaterThanOrEqualTo(70), reason: id);
      }
    });

    test('no two cards share the same text in a pack', () {
      for (final p in packs) {
        final texts = p.cards.where((c) => c.type != CardType.wouldRather).map((c) => c.text).toList();
        expect(texts.toSet().length, texts.length, reason: p.id);
      }
    });

    test('every card uses known tokens only', () {
      final token = RegExp(r'\{([^}]*)\}');
      const allowed = {'p1', 'p2', 'p3', 'B', 'T', 'BP', 'BV', '1', '2', '3', '4', '5'};
      for (final p in packs) {
        for (final c in p.cards) {
          final all = [c.text, ...c.extra.values.whereType<String>()].join(' ');
          for (final m in token.allMatches(all)) {
            expect(allowed, contains(m.group(1)), reason: '${p.id}: ${c.text}');
          }
          expect(CardType.labels.containsKey(c.type), isTrue, reason: c.type);
        }
      }
    });
  });

  group('modes', () {
    test('every mode uses existing packs', () {
      final ids = packs.map((p) => p.id).toSet();
      for (final m in GameMode.all) {
        expect(ids.containsAll(m.packs), isTrue, reason: m.id);
        expect(m.adult, m.packs.any((id) => packs.firstWhere((p) => p.id == id).adult), reason: m.id);
      }
    });

    test('couple modes only keep cards playable by two', () {
      for (final id in ['couple', 'couplecoquin']) {
        final m = GameMode.byId(id);
        final g = GameEngine(
          packs: packs.where((p) => m.packs.contains(p.id)).toList(),
          players: const ['Léa', 'Tom'],
          settings: m.apply(const GameSettings(length: 0, bomb: false)),
          random: Random(4),
        );
        expect(g.deckSize, greaterThan(30), reason: id);
        for (var i = 0; i < 200; i++) {
          final c = g.next()!;
          expect(CardDef.groupTypes.contains(c.type), isFalse, reason: c.text);
        }
      }
    });

    test('naughty couple allows contact, afterwork counts points', () {
      expect(GameMode.byId('couplecoquin').apply(const GameSettings()).contact, isTrue);
      expect(GameMode.byId('couple').apply(const GameSettings(contact: true)).contact, isFalse);
      expect(GameMode.byId('afterwork').apply(const GameSettings()).mode, PenaltyMode.points);
      expect(GameMode.byId('surmesure').custom, isTrue);
    });
  });

  group('fillTemplate', () {
    test('fills names and penalty words', () {
      const t = '{p1} contre {p2}. Le perdant {B} {2}. Refus : {T} {1}. Ils {BP} {3}, vous {BV} {1}.';
      expect(
        fillTemplate(t, ['Léa', 'Tom'], PenaltyWords.gorgees),
        'Léa contre Tom. Le perdant boit 2 gorgées. Refus : bois 1 gorgée. '
        'Ils boivent 3 gorgées, vous buvez 1 gorgée.',
      );
      expect(
        fillTemplate(t, ['Léa', 'Tom'], PenaltyWords.squats),
        'Léa contre Tom. Le perdant fait 2 squats. Refus : fais 1 squat. '
        'Ils font 3 squats, vous faites 1 squat.',
      );
      expect(
        fillTemplate(t, ['Léa', 'Tom'], PenaltyWords.points),
        'Léa contre Tom. Le perdant prend 2 points. Refus : prends 1 point. '
        'Ils prennent 3 points, vous prenez 1 point.',
      );
    });

    test('falls back to the first name when a slot is missing', () {
      expect(fillTemplate('{p3} lit', ['Léa'], PenaltyWords.gorgees), 'Léa lit');
    });
  });

  group('GameEngine', () {
    GameEngine engine({GameSettings settings = const GameSettings(), int seed = 1}) {
      return GameEngine(
        packs: packs.where((p) => !p.adult).toList(),
        players: players,
        settings: settings,
        bombThemes: const ['Un fruit'],
        random: Random(seed),
      );
    }

    test('needs two players', () {
      expect(
        () => GameEngine(packs: packs, players: const ['Solo'], settings: const GameSettings()),
        throwsArgumentError,
      );
    });

    test('a 30-card game ends after 30 numbered cards', () {
      final g = engine(settings: const GameSettings(length: 30));
      var numbered = 0;
      var guard = 0;
      while (g.next() != null && guard++ < 500) {
        if (g.current!.number > 0) numbered++;
      }
      expect(g.over, isTrue);
      expect(numbered, 30);
      expect(g.drawn, 30);
    });

    test('no placeholder survives in drawn cards', () {
      for (final mode in PenaltyMode.values) {
        final g = engine(settings: GameSettings(length: 0, mode: mode, intensity: 3), seed: 7);
        for (var i = 0; i < 600; i++) {
          final c = g.next()!;
          final all = [c.text, c.footer ?? '', c.optionA ?? '', c.optionB ?? ''].join(' ');
          expect(all.contains('{'), isFalse, reason: all);
        }
      }
    });

    test('intensity filters cards', () {
      final g = engine(settings: const GameSettings(intensity: 1));
      final soft = packs.where((p) => !p.adult).expand((p) => p.cards).where((c) => c.level == 1);
      expect(g.deckSize, soft.length);
    });

    test('rules end and are announced', () {
      final g = engine(settings: const GameSettings(length: 0, bomb: false), seed: 3);
      var sawRule = false;
      var sawEnd = false;
      for (var i = 0; i < 400; i++) {
        final c = g.next()!;
        if (c.type == CardType.rule) sawRule = true;
        if (c.isRuleEnd) sawEnd = true;
      }
      expect(sawRule, isTrue);
      expect(sawEnd, isTrue);
      expect(g.rules.every((r) => r.left >= 0), isTrue);
    });

    test('bomb shows up when enabled, never twice in a row', () {
      final g = engine(settings: const GameSettings(length: 0, bomb: true), seed: 5);
      var bombs = 0;
      var lastWasBomb = false;
      for (var i = 0; i < 200; i++) {
        final c = g.next()!;
        if (c.isBomb) {
          expect(lastWasBomb, isFalse);
          bombs++;
        }
        lastWasBomb = c.isBomb;
      }
      expect(bombs, greaterThan(5));
    });

    test('no bomb when disabled, no rules when disabled', () {
      final g = engine(settings: const GameSettings(length: 0, bomb: false, rules: false));
      for (var i = 0; i < 300; i++) {
        final c = g.next()!;
        expect(c.isBomb, isFalse);
        expect(c.type == CardType.rule || c.isRuleEnd, isFalse);
      }
    });

    test('contact cards only when allowed, with a consent line', () {
      final adult = packs.where((p) => p.adult).toList();
      final contactCount = adult.expand((p) => p.cards).where((c) => c.contact).length;
      expect(contactCount, greaterThan(5));

      GameEngine adultEngine(bool contact) => GameEngine(
            packs: adult,
            players: players,
            settings: GameSettings(length: 0, intensity: 3, bomb: false, contact: contact),
            random: Random(11),
          );
      final total = adult.expand((p) => p.cards).length;
      expect(adultEngine(false).deckSize, total - contactCount);
      expect(adultEngine(true).deckSize, total);

      final g = adultEngine(true);
      var consent = 0;
      for (var i = 0; i < 300; i++) {
        final c = g.next()!;
        if (c.footer?.contains('libre de refuser') ?? false) consent++;
      }
      expect(consent, greaterThan(0));
    });

    test('drawn cards survive a JSON round trip', () {
      final g = engine(settings: const GameSettings(length: 0, intensity: 3), seed: 9);
      for (var i = 0; i < 100; i++) {
        final c = g.next()!;
        final back = DrawnCard.fromJson(jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>);
        expect(back.text, c.text);
        expect(back.type, c.type);
        expect(back.names, c.names);
        expect(back.optionA, c.optionA);
        expect(back.footer, c.footer);
        expect(back.bombTheme, c.bombTheme);
      }
    });

    test('readers take turns', () {
      final g = engine(settings: const GameSettings(length: 0, bomb: false, rules: false));
      final readers = List.generate(8, (_) => g.next()!.reader);
      expect(readers, [...players, ...players]);
    });

    test('penalties never go below zero and rank players', () {
      final g = engine();
      g.addPenalty('Tom', 3);
      g.addPenalty('Léa', 1);
      g.addPenalty('Léa', -5);
      expect(g.scores['Léa'], 0);
      expect(g.ranking.first.key, 'Tom');
    });
  });
}
