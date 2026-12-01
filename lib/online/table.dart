/// The shared view of an online game, sent by the host to every phone.
/// Pure Dart, serialised to JSON.
library;

import '../game/engine.dart';
import '../game/models.dart';

class TablePlayer {
  final String name;

  /// Has a phone in the game (false for names the host added by hand).
  final bool phone;

  /// Phone currently connected.
  final bool online;
  final bool host;

  const TablePlayer({
    required this.name,
    this.phone = true,
    this.online = true,
    this.host = false,
  });

  Map<String, dynamic> toJson() => {'name': name, 'phone': phone, 'online': online, 'host': host};

  factory TablePlayer.fromJson(Map<String, dynamic> json) => TablePlayer(
        name: json['name'] as String? ?? '?',
        phone: json['phone'] as bool? ?? true,
        online: json['online'] as bool? ?? true,
        host: json['host'] as bool? ?? false,
      );
}

class TableRule {
  final String text;
  final int left;

  const TableRule(this.text, this.left);

  Map<String, dynamic> toJson() => {'text': text, 'left': left};

  factory TableRule.fromJson(Map<String, dynamic> json) =>
      TableRule(json['text'] as String? ?? '', (json['left'] as num?)?.toInt() ?? 0);
}

class BombState {
  final String? holder;
  final bool lit;
  final bool exploded;

  const BombState({this.holder, this.lit = false, this.exploded = false});

  Map<String, dynamic> toJson() => {'holder': holder, 'lit': lit, 'exploded': exploded};

  factory BombState.fromJson(Map<String, dynamic> json) => BombState(
        holder: json['holder'] as String?,
        lit: json['lit'] as bool? ?? false,
        exploded: json['exploded'] as bool? ?? false,
      );
}

class TablePhase {
  static const lobby = 'lobby';
  static const play = 'play';
  static const over = 'over';
}

class TableState {
  final String phase;
  final String code;
  final String hostName;
  final List<TablePlayer> players;
  final PenaltyMode mode;

  /// Increases with every card, so late answers can be ignored.
  final int seq;
  final DrawnCard? card;
  final int drawn;
  final int limit;
  final List<TableRule> rules;

  /// Names of the players who already answered the current card.
  final List<String> answered;
  final bool revealed;
  final List<String> result;
  final Map<String, int> scores;
  final BombState bomb;

  const TableState({
    required this.phase,
    required this.code,
    required this.hostName,
    required this.players,
    this.mode = PenaltyMode.gorgees,
    this.seq = 0,
    this.card,
    this.drawn = 0,
    this.limit = 0,
    this.rules = const [],
    this.answered = const [],
    this.revealed = false,
    this.result = const [],
    this.scores = const {},
    this.bomb = const BombState(),
  });

  PenaltyWords get words => PenaltyWords.of(mode);

  List<String> get names => players.map((p) => p.name).toList();

  /// Players who can answer on their own phone.
  List<String> get voters => players.where((p) => p.phone).map((p) => p.name).toList();

  Map<String, dynamic> toJson() => {
        'phase': phase,
        'code': code,
        'host': hostName,
        'players': players.map((p) => p.toJson()).toList(),
        'mode': mode.name,
        'seq': seq,
        'card': card?.toJson(),
        'drawn': drawn,
        'limit': limit,
        'rules': rules.map((r) => r.toJson()).toList(),
        'answered': answered,
        'revealed': revealed,
        'result': result,
        'scores': scores,
        'bomb': bomb.toJson(),
      };

  factory TableState.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> maps(Object? raw) => raw is List
        ? raw.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList()
        : const [];
    final modeName = json['mode'] as String? ?? 'gorgees';
    final rawScores = json['scores'];
    return TableState(
      phase: json['phase'] as String? ?? TablePhase.lobby,
      code: json['code'] as String? ?? '',
      hostName: json['host'] as String? ?? '',
      players: maps(json['players']).map(TablePlayer.fromJson).toList(),
      mode: PenaltyMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => PenaltyMode.gorgees,
      ),
      seq: (json['seq'] as num?)?.toInt() ?? 0,
      card: json['card'] is Map
          ? DrawnCard.fromJson(Map<String, dynamic>.from(json['card'] as Map))
          : null,
      drawn: (json['drawn'] as num?)?.toInt() ?? 0,
      limit: (json['limit'] as num?)?.toInt() ?? 0,
      rules: maps(json['rules']).map(TableRule.fromJson).toList(),
      answered: json['answered'] is List ? List<String>.from(json['answered'] as List) : const [],
      revealed: json['revealed'] as bool? ?? false,
      result: json['result'] is List ? List<String>.from(json['result'] as List) : const [],
      scores: rawScores is Map
          ? rawScores.map((k, v) => MapEntry(k.toString(), (v as num).toInt()))
          : const {},
      bomb: json['bomb'] is Map
          ? BombState.fromJson(Map<String, dynamic>.from(json['bomb'] as Map))
          : const BombState(),
    );
  }
}
