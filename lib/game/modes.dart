import 'models.dart';

/// A ready-made kind of evening: packs and settings chosen together.
class GameMode {
  final String id;
  final String name;
  final String desc;
  final String meta;
  final int color;
  final bool adult;

  /// Packs selected by the mode. Empty for "Sur mesure".
  final List<String> packs;

  /// Settings the mode imposes, applied over the player's current ones.
  final GameSettings Function(GameSettings) apply;

  /// Number of players the mode is designed for, if any.
  final int? players;

  const GameMode({
    required this.id,
    required this.name,
    required this.desc,
    required this.meta,
    required this.color,
    required this.packs,
    required this.apply,
    this.adult = false,
    this.players,
  });

  bool get custom => packs.isEmpty;

  static GameSettings _friends(GameSettings s) =>
      s.copyWith(intensity: 2, bomb: true, contact: false, twoPlayers: false);

  static GameSettings _couple(GameSettings s) =>
      s.copyWith(intensity: 2, bomb: false, contact: false, twoPlayers: true);

  static GameSettings _naughtyCouple(GameSettings s) =>
      s.copyWith(intensity: 3, bomb: false, contact: true, twoPlayers: true);

  static GameSettings _naughtyParty(GameSettings s) =>
      s.copyWith(intensity: 3, bomb: true, twoPlayers: false);

  static GameSettings _icebreaker(GameSettings s) =>
      s.copyWith(intensity: 1, bomb: true, contact: false, twoPlayers: false);

  static GameSettings _afterwork(GameSettings s) => s.copyWith(
        intensity: 1,
        bomb: true,
        contact: false,
        twoPlayers: false,
        mode: PenaltyMode.points,
      );

  static GameSettings _custom(GameSettings s) => s.copyWith(twoPlayers: false);

  static const all = <GameMode>[
    GameMode(
      id: 'amis',
      name: 'Entre amis',
      desc: 'Défis, potins, votes et Bombe',
      meta: '3 joueurs et plus · Ça chauffe',
      color: 0xFFD9CFC2,
      packs: ['apero', 'filet', 'potins', 'dilemmes', 'tribunal', 'chrono'],
      apply: _friends,
    ),
    GameMode(
      id: 'couple',
      name: 'En couple',
      desc: 'Se découvrir, se taquiner, se rapprocher',
      meta: '2 joueurs · Ça chauffe',
      color: 0xFFD9CFC2,
      packs: ['duo', 'dilemmes', 'aveux'],
      apply: _couple,
      players: 2,
    ),
    GameMode(
      id: 'couplecoquin',
      name: 'Couple coquin',
      desc: 'Bisous, massages et défis de plus en plus osés',
      meta: '2 joueurs · Sans limite · contact activé',
      color: 0xFF7A1F30,
      packs: ['duocoquin', 'duo'],
      apply: _naughtyCouple,
      adult: true,
      players: 2,
    ),
    GameMode(
      id: 'coquine',
      name: 'Soirée coquine',
      desc: 'Piment, Brûlant, Tribunal et dilemmes osés',
      meta: '3 joueurs et plus · Sans limite',
      color: 0xFF7A1F30,
      packs: ['piment', 'brulant', 'dilemmes', 'tribunal'],
      apply: _naughtyParty,
      adult: true,
    ),
    GameMode(
      id: 'briseglace',
      name: 'Brise-glace',
      desc: 'Pour un groupe qui se connaît peu',
      meta: 'Tranquille · sans questions gênantes',
      color: 0xFFD9CFC2,
      packs: ['apero', 'dilemmes', 'aveux', 'chrono'],
      apply: _icebreaker,
    ),
    GameMode(
      id: 'afterwork',
      name: 'Afterwork',
      desc: 'Entre collègues, en restant pro',
      meta: 'Tranquille · pénalités en points',
      color: 0xFFD9CFC2,
      packs: ['afterwork', 'apero', 'dilemmes', 'chrono'],
      apply: _afterwork,
    ),
    GameMode(
      id: 'surmesure',
      name: 'Sur mesure',
      desc: 'Tu choisis les packs toi-même',
      meta: 'Tous les réglages à la main',
      color: 0xFFD9CFC2,
      packs: [],
      apply: _custom,
    ),
  ];

  static GameMode byId(String id) =>
      all.firstWhere((m) => m.id == id, orElse: () => all.first);
}
