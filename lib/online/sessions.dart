import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../game/engine.dart';
import '../game/models.dart';
import 'connection.dart';
import 'table.dart';
import 'tally.dart';

/// What every phone in an online game can do. The host's phone runs the
/// game; the others mirror it and send their answers.
abstract class OnlineSession extends ChangeNotifier {
  TableState? get table;
  String get myName;
  bool get isHost;

  /// Shown when something is wrong (connection lost, host away…).
  String? get notice;

  /// Set when this phone can no longer play (room closed, kicked, refused).
  String? get fatal;

  /// The answer this phone gave to the current card, if any.
  String? get myAnswer;

  void answer(String value);
  void passBomb();
  Future<void> leave();
}

String randomId([int length = 16]) {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final r = Random.secure();
  return List.generate(length, (_) => chars[r.nextInt(chars.length)]).join();
}

class _Guest {
  final String clientId;
  String name;
  bool online;

  _Guest(this.clientId, this.name, this.online);
}

/// The phone that created the game.
class HostSession extends OnlineSession {
  final String hostName;
  final String clientId;
  late final Connection _conn;

  String code = '';
  String _token = '';
  String? _notice = 'Connexion au serveur…';
  String? _fatal;

  final List<_Guest> _guests = [];
  final List<String> _localPlayers = [];

  GameEngine? engine;
  String phase = TablePhase.lobby;
  int _seq = 0;
  final Map<String, String> _answers = {};
  bool _revealed = false;
  List<String> _result = const [];

  String? _bombHolder;
  bool _bombLit = false;
  bool _bombExploded = false;
  Timer? _fuse;

  HostSession({required Uri server, required this.hostName, required this.clientId}) {
    _conn = Connection(
      uri: server,
      hello: () => {
        't': 'host',
        'name': hostName,
        'clientId': clientId,
        if (code.isNotEmpty) 'code': code,
        if (_token.isNotEmpty) 'token': _token,
      },
      onMessage: _onMessage,
      onStatus: (up) {
        _notice = up ? null : 'Connexion perdue, on réessaie…';
        notifyListeners();
      },
    );
    _conn.open();
  }

  @override
  bool get isHost => true;

  @override
  String get myName => hostName;

  @override
  String? get notice => _notice;

  @override
  String? get fatal => _fatal;

  @override
  String? get myAnswer => _answers[hostName];

  bool get hasCode => code.isNotEmpty;

  /// Everyone in the game, host first.
  List<TablePlayer> get players => [
        TablePlayer(name: hostName, host: true),
        ..._guests.map((g) => TablePlayer(name: g.name, online: g.online)),
        ..._localPlayers.map((n) => TablePlayer(name: n, phone: false, online: false)),
      ];

  List<String> get playerNames => players.map((p) => p.name).toList();

  String? addLocalPlayer(String raw) {
    final name = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) return 'Écris un prénom.';
    if (name.length > 18) return '18 caractères maximum.';
    if (playerNames.any((p) => p.toLowerCase() == name.toLowerCase())) return '$name joue déjà.';
    _localPlayers.add(name);
    _broadcast();
    return null;
  }

  void removePlayer(String name) {
    if (_localPlayers.remove(name)) {
      _broadcast();
      return;
    }
    final guest = _guests.where((g) => g.name == name).toList();
    for (final g in guest) {
      _conn.send({'t': 'kick', 'clientId': g.clientId});
      _guests.remove(g);
    }
    _broadcast();
  }

  // ---------- server messages ----------

  void _onMessage(Map<String, dynamic> m) {
    switch (m['t']) {
      case 'hosted':
        code = m['code'] as String? ?? '';
        _token = m['token'] as String? ?? _token;
        _notice = null;
        _broadcast();
        break;
      case 'guest_join':
        _guestJoined(m['clientId'] as String? ?? '', m['name'] as String? ?? '?');
        break;
      case 'guest_left':
        final id = m['clientId'] as String? ?? '';
        if (m['gone'] == true && phase == TablePhase.lobby) {
          _guests.removeWhere((g) => g.clientId == id);
        } else {
          for (final g in _guests) {
            if (g.clientId == id) g.online = false;
          }
        }
        _broadcast();
        break;
      case 'from_guest':
        final data = m['data'];
        if (data is Map) _fromGuest(m['clientId'] as String? ?? '', Map<String, dynamic>.from(data));
        break;
      case 'error':
        if (m['code'] == 'no_room') {
          // Our room expired: start a fresh one.
          code = '';
          _token = '';
          _conn.send({'t': 'host', 'name': hostName, 'clientId': clientId});
        } else {
          _notice = m['message'] as String?;
          notifyListeners();
        }
        break;
    }
  }

  void _guestJoined(String clientId, String name) {
    final known = _guests.where((g) => g.clientId == clientId).toList();
    if (known.isNotEmpty) {
      known.first.online = true;
      known.first.name = name;
    } else if (phase == TablePhase.lobby) {
      _localPlayers.removeWhere((n) => n.toLowerCase() == name.toLowerCase());
      _guests.add(_Guest(clientId, name, true));
    } else {
      // Games in progress keep their players; latecomers watch.
      _guests.add(_Guest(clientId, name, true));
    }
    _broadcast();
  }

  void _fromGuest(String clientId, Map<String, dynamic> data) {
    final guest = _guests.where((g) => g.clientId == clientId).toList();
    if (guest.isEmpty) return;
    final name = guest.first.name;
    if ((data['seq'] as num?)?.toInt() != _seq) return;
    switch (data['a']) {
      case 'answer':
        final value = data['value'];
        if (value is String) _record(name, value);
        break;
      case 'pass':
        if (_bombHolder == name) _pass();
        break;
    }
  }

  // ---------- game ----------

  String? start({
    required List<Pack> packs,
    required GameSettings settings,
    required List<String> bombThemes,
  }) {
    final names = playerNames;
    if (names.length < 2) return 'Il faut au moins deux joueurs.';
    if (packs.isEmpty) return 'Choisis au moins un pack.';
    try {
      engine = GameEngine(
        packs: packs,
        players: names,
        settings: settings,
        bombThemes: bombThemes,
      );
    } on StateError {
      return 'Aucune carte à cette intensité : monte le curseur ou ajoute des packs.';
    }
    phase = TablePhase.play;
    _advance();
    return null;
  }

  /// In-game players are fixed at the start.
  List<String> get _gamePlayers => engine?.players ?? playerNames;

  bool _hasPhone(String name) {
    if (name == hostName) return true;
    return _guests.any((g) => g.name == name && g.online);
  }

  List<String> get _voters => _gamePlayers.where(_hasPhone).toList();

  String? get answerKind {
    final card = engine?.current;
    return card == null ? null : AnswerKind.of(card.type);
  }

  bool get needsReveal => answerKind != null && !_revealed;

  void _record(String name, String value) {
    final kind = answerKind;
    if (kind == null || _revealed) return;
    final allowed = answerOptions(kind, _gamePlayers).map((o) => o.value);
    if (!allowed.contains(value)) return;
    _answers[name] = value;
    final voters = _voters;
    if (voters.isNotEmpty && voters.every(_answers.containsKey)) {
      reveal();
    } else {
      _broadcast();
    }
  }

  @override
  void answer(String value) => _record(hostName, value);

  void reveal() {
    final g = engine;
    final card = g?.current;
    if (g == null || card == null || _revealed) return;
    final result = tally(card, _answers, g.words);
    result.penalties.forEach(g.addPenalty);
    _result = result.lines;
    _revealed = true;
    HapticFeedback.mediumImpact();
    _broadcast();
  }

  void nextCard() {
    if (phase != TablePhase.play) return;
    _advance();
  }

  void _advance() {
    final g = engine;
    if (g == null) return;
    _fuse?.cancel();
    _answers.clear();
    _revealed = false;
    _result = const [];
    _bombLit = false;
    _bombExploded = false;
    _bombHolder = null;
    _seq++;
    final card = g.next();
    if (card == null) {
      phase = TablePhase.over;
    } else if (card.isBomb) {
      final voters = _voters;
      _bombHolder = voters.contains(card.reader)
          ? card.reader
          : (voters.isNotEmpty ? voters.first : hostName);
    }
    _broadcast();
  }

  void lightBomb() {
    if (engine?.current?.isBomb != true || _bombLit) return;
    _bombLit = true;
    final ms = 10000 + Random().nextInt(30001);
    _fuse = Timer(Duration(milliseconds: ms), _explode);
    _broadcast();
  }

  void _explode() {
    if (!_bombLit || _bombExploded) return;
    _bombExploded = true;
    final holder = _bombHolder;
    if (holder != null) engine?.addPenalty(holder, 3);
    HapticFeedback.heavyImpact();
    _broadcast();
  }

  void _pass() {
    if (!_bombLit || _bombExploded) return;
    final voters = _voters;
    if (voters.isEmpty) return;
    final i = voters.indexOf(_bombHolder ?? '');
    _bombHolder = voters[(i + 1) % voters.length];
    _broadcast();
  }

  @override
  void passBomb() {
    if (_bombHolder == hostName) _pass();
  }

  void addPenalty(String player, int delta) {
    engine?.addPenalty(player, delta);
    _broadcast();
  }

  void playAgain({
    required List<Pack> packs,
    required GameSettings settings,
    required List<String> bombThemes,
  }) {
    start(packs: packs, settings: settings, bombThemes: bombThemes);
  }

  void backToLobby() {
    _fuse?.cancel();
    engine = null;
    phase = TablePhase.lobby;
    _seq++;
    _broadcast();
  }

  // ---------- sharing ----------

  @override
  TableState get table {
    final g = engine;
    return TableState(
      phase: phase,
      code: code,
      hostName: hostName,
      players: players,
      mode: g?.settings.mode ?? PenaltyMode.gorgees,
      seq: _seq,
      card: phase == TablePhase.play ? g?.current : null,
      drawn: g?.drawn ?? 0,
      limit: g?.limit ?? 0,
      rules: g == null
          ? const []
          : g.visibleRules.map((r) => TableRule(r.text, r.left < 0 ? 0 : r.left)).toList(),
      answered: _answers.keys.toList(),
      revealed: _revealed,
      result: _result,
      scores: g == null ? const {} : Map<String, int>.from(g.scores),
      bomb: BombState(holder: _bombHolder, lit: _bombLit, exploded: _bombExploded),
    );
  }

  void _broadcast() {
    if (code.isNotEmpty) _conn.send({'t': 'broadcast', 'data': table.toJson()});
    notifyListeners();
  }

  @override
  Future<void> leave() async {
    _fuse?.cancel();
    _conn.send({'t': 'close'});
    await Future<void>.delayed(const Duration(milliseconds: 150));
    await _conn.close();
  }

  @override
  void dispose() {
    _fuse?.cancel();
    _conn.close();
    super.dispose();
  }
}

/// A phone that joined someone else's game.
class GuestSession extends OnlineSession {
  final String code;
  final String name;
  final String clientId;
  late final Connection _conn;

  TableState? _table;
  String? _notice = 'Connexion au serveur…';
  String? _fatal;
  bool joined = false;
  final Map<int, String> _myAnswers = {};

  GuestSession({
    required Uri server,
    required this.code,
    required this.name,
    required this.clientId,
  }) {
    _conn = Connection(
      uri: server,
      hello: () => _fatal == null
          ? {'t': 'join', 'code': code, 'name': name, 'clientId': clientId}
          : null,
      onMessage: _onMessage,
      onStatus: (up) {
        if (_fatal != null) return;
        _notice = up ? null : 'Connexion perdue, on réessaie…';
        notifyListeners();
      },
    );
    _conn.open();
  }

  @override
  bool get isHost => false;

  @override
  String get myName => name;

  @override
  TableState? get table => _table;

  @override
  String? get notice => _notice;

  @override
  String? get fatal => _fatal;

  @override
  String? get myAnswer {
    final t = _table;
    return t == null ? null : _myAnswers[t.seq];
  }

  void _onMessage(Map<String, dynamic> m) {
    switch (m['t']) {
      case 'joined':
        joined = true;
        _notice = null;
        break;
      case 'from_host':
        final data = m['data'];
        if (data is Map) _table = TableState.fromJson(Map<String, dynamic>.from(data));
        break;
      case 'host_away':
        _notice = "L'hôte a perdu la connexion, on l'attend…";
        break;
      case 'host_back':
        _notice = null;
        break;
      case 'kicked':
        _stop("L'hôte t'a retiré de la partie.");
        break;
      case 'room_closed':
        _stop("L'hôte a terminé la partie.");
        break;
      case 'error':
        final errorCode = m['code'];
        final message = m['message'] as String? ?? 'Erreur inconnue.';
        const fatalCodes = ['no_room', 'name_taken', 'room_full', 'bad_request'];
        if (fatalCodes.contains(errorCode)) {
          _stop(message);
        } else {
          _notice = message;
        }
        break;
    }
    notifyListeners();
  }

  void _stop(String reason) {
    _fatal = reason;
    _notice = null;
    _conn.close();
  }

  void _send(Map<String, dynamic> data) {
    _conn.send({'t': 'to_host', 'data': data});
  }

  @override
  void answer(String value) {
    final t = _table;
    if (t == null || t.revealed) return;
    _myAnswers[t.seq] = value;
    _send({'a': 'answer', 'seq': t.seq, 'value': value});
    HapticFeedback.selectionClick();
    notifyListeners();
  }

  @override
  void passBomb() {
    final t = _table;
    if (t == null) return;
    _send({'a': 'pass', 'seq': t.seq});
    HapticFeedback.selectionClick();
  }

  @override
  Future<void> leave() async {
    _conn.send({'t': 'leave'});
    await Future<void>.delayed(const Duration(milliseconds: 150));
    await _conn.close();
  }

  @override
  void dispose() {
    _conn.close();
    super.dispose();
  }
}
