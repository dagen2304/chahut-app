import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/engine.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/card_kind.dart';
import '../widgets/common.dart';
import 'end_screen.dart';
import 'settings_screen.dart';

/// One phone, passed around: the current card fills the screen.
class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  void _next(BuildContext context, AppState state) {
    HapticFeedback.selectionClick();
    state.nextCard();
    if (state.game?.over == true) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const EndScreen()),
      );
    }
  }

  void _pause(BuildContext context, AppState state) {
    final game = state.game;
    if (game == null) return;
    final where = game.limit > 0 ? 'carte ${game.drawn}/${game.limit}' : 'carte ${game.drawn}';
    showPauseSheet(
      context,
      subtitle: '${state.mode.name} · $where',
      onQuit: () {
        state.endGame();
        Navigator.of(context).popUntil((r) => r.isFirst);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final game = state.game;
    final card = game?.current;
    if (game == null || card == null) {
      return Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Aucune partie en cours', style: TextStyles.label),
          ),
        ),
      );
    }

    if (card.isBomb) {
      return BombScreen(
        key: ValueKey('bomb-${game.drawn}-${card.bombTheme}'),
        card: card,
        game: game,
        onPause: () => _pause(context, state),
        onDone: (loser) {
          if (loser != null) state.addPenalty(loser, 3);
          _next(context, state);
        },
      );
    }

    final pack = state.packById(card.packId) ?? game.packById(card.packId);
    final kind = kindOf(card.type, adultPack: pack?.adult ?? false);
    final double? progress = game.limit > 0 ? (game.drawn / game.limit).clamp(0.0, 1.0).toDouble() : null;
    final rules = game.visibleRules;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      color: kind.color,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: progress ?? 0,
                    minHeight: 4,
                    backgroundColor: kind.soft,
                    color: kind.ink,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Row(
                  children: [
                    SoftIconButton(
                      icon: Icons.pause_rounded,
                      tooltip: 'Pause et réglages',
                      kind: kind,
                      onPressed: () => _pause(context, state),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        card.number > 0
                            ? (game.limit > 0 ? 'Carte ${card.number} sur ${game.limit}' : 'Carte ${card.number}')
                            : 'Entre deux cartes',
                        style: TextStyles.label.copyWith(color: kind.ink),
                      ),
                    ),
                    if (!card.isRuleEnd) ...[
                      Avatar(name: card.reader, size: 30, color: kind.ink.toARGB32()),
                      const SizedBox(width: 8),
                      Text('${card.reader} lit', style: TextStyles.label.copyWith(color: kind.ink)),
                    ],
                  ],
                ),
              ),
              if (rules.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: RuleChip(
                    kind: kind,
                    count: rules.length,
                    text: rules.first.text,
                    left: math.max(rules.first.left, 0),
                  ),
                ),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _next(context, state),
                  onHorizontalDragEnd: (d) {
                    if ((d.primaryVelocity ?? 0) < -250) _next(context, state);
                  },
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    switchInCurve: Curves.easeOutCubic,
                    layoutBuilder: (current, previous) => Stack(
                      fit: StackFit.expand,
                      children: [...previous, if (current != null) current],
                    ),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(begin: const Offset(0.12, 0), end: Offset.zero).animate(animation),
                        child: child,
                      ),
                    ),
                    child: CardFace(
                      key: ValueKey('${card.type}-${card.number}-${card.text.hashCode}'),
                      card: card,
                      kind: kind,
                    ),
                  ),
                ),
              ),
              _PenaltyStrip(game: game, state: state, kind: kind),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _next(context, state),
                child: SizedBox(
                  height: 52,
                  child: Center(
                    child: Text(
                      'Touche l’écran pour continuer',
                      style: TextStyles.label.copyWith(color: kind.ink.withValues(alpha: 0.85)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 44 px round button on a coloured card.
class SoftIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final CardKind kind;
  final VoidCallback onPressed;

  const SoftIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.kind,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: kind.soft,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(width: 44, height: 44, child: Icon(icon, size: 20, color: kind.ink)),
        ),
      ),
    );
  }
}

/// "1 règle active : … · 3 cartes".
class RuleChip extends StatelessWidget {
  final CardKind kind;
  final int count;
  final String text;
  final int left;

  const RuleChip({super.key, required this.kind, required this.count, required this.text, required this.left});

  @override
  Widget build(BuildContext context) {
    final head = count == 1 ? '1 règle active' : '$count règles actives';
    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: kind.soft, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(Icons.schedule_rounded, size: 16, color: kind.ink),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$head : $text',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.label.copyWith(color: kind.ink, fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$left carte${left > 1 ? 's' : ''}',
            style: TextStyles.label.copyWith(color: kind.ink, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// What a card says: kind, text, options, chrono and footer.
class CardFace extends StatelessWidget {
  final DrawnCard card;
  final CardKind kind;

  const CardFace({super.key, required this.card, required this.kind});

  double _fontSize() {
    final len = card.text.length + (card.optionA?.length ?? 0) + (card.optionB?.length ?? 0);
    if (len < 80) return 30;
    if (len < 130) return 26;
    if (len < 190) return 23;
    return 20;
  }

  @override
  Widget build(BuildContext context) {
    final ink = kind.ink;
    final hasOptions = card.optionA != null && card.optionB != null;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: math.max(0.0, constraints.maxHeight - 32)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KindPill(kind: kind, text: pillText(card, kind)),
              const SizedBox(height: 16),
              Text(
                card.text,
                style: TextStyle(
                  fontFamily: Fonts.display,
                  fontWeight: FontWeight.w700,
                  fontSize: _fontSize(),
                  height: 1.16,
                  letterSpacing: -0.4,
                  color: ink,
                ),
              ),
              if (hasOptions) ...[
                const SizedBox(height: 18),
                Container(height: 1, color: kind.hairline),
                _OptionLine(letter: 'A', text: card.optionA!, kind: kind),
                _OptionLine(letter: 'B', text: card.optionB!, kind: kind),
              ],
              if (card.seconds != null) ...[
                const SizedBox(height: 20),
                ChronoTimer(key: ValueKey('chrono-${card.number}'), seconds: card.seconds!),
              ],
              if (card.footer != null) ...[
                const SizedBox(height: 18),
                Text(
                  card.footer!,
                  style: TextStyles.label.copyWith(color: ink.withValues(alpha: 0.9), fontSize: 16, height: 1.35),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionLine extends StatelessWidget {
  final String letter;
  final String text;
  final CardKind kind;

  const _OptionLine({required this.letter, required this.text, required this.kind});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: kind.hairline))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          SizedBox(
            width: 26,
            child: Text(
              letter,
              style: TextStyle(fontFamily: Fonts.display, fontWeight: FontWeight.w800, fontSize: 18, color: kind.ink),
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyles.label.copyWith(fontSize: 18, fontWeight: FontWeight.w600, height: 1.3, color: kind.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Countdown for "Chrono" cards.
class ChronoTimer extends StatefulWidget {
  final int seconds;

  const ChronoTimer({super.key, required this.seconds});

  @override
  State<ChronoTimer> createState() => _ChronoTimerState();
}

class _ChronoTimerState extends State<ChronoTimer> {
  Timer? _timer;
  int _tenths = 0;
  bool _running = false;

  int get _total => widget.seconds * 10;
  bool get _done => _tenths >= _total;

  void _start() {
    _timer?.cancel();
    setState(() {
      _tenths = 0;
      _running = true;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      setState(() => _tenths++);
      if (_tenths >= _total) {
        t.cancel();
        _running = false;
        HapticFeedback.heavyImpact();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = ((_total - _tenths) / 10).ceil();
    final double fraction = _total == 0 ? 0.0 : (_tenths / _total).clamp(0.0, 1.0).toDouble();
    final label = _done
        ? 'Temps écoulé !'
        : _running
            ? '$left s'
            : 'Lancer le chrono · ${widget.seconds} s';

    return Semantics(
      button: !_running,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _running ? null : _start,
        child: Container(
          height: 52,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: Palette.ink, borderRadius: BorderRadius.circular(26)),
          child: Stack(
            children: [
              FractionallySizedBox(
                widthFactor: fraction,
                child: Container(color: _done ? Palette.wine : const Color(0xFF3A3439)),
              ),
              Center(
                child: Text(label, style: TextStyles.button.copyWith(color: Palette.paper, fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gages counted per player: tap to add one, long-press to remove one.
class _PenaltyStrip extends StatelessWidget {
  final GameEngine game;
  final AppState state;
  final CardKind kind;

  const _PenaltyStrip({required this.game, required this.state, required this.kind});

  @override
  Widget build(BuildContext context) {
    final unit = game.words.unitPlural;
    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: game.players.length,
        separatorBuilder: (context, index) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final p = game.players[i];
          final n = game.scores[p] ?? 0;
          return Semantics(
            button: true,
            label: '$p, $n $unit. Toucher pour ajouter un gage, appui long pour en retirer un.',
            excludeSemantics: true,
            child: Material(
              color: kind.soft,
              borderRadius: BorderRadius.circular(24),
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () {
                  HapticFeedback.lightImpact();
                  state.addPenalty(p, 1);
                },
                onLongPress: () => state.addPenalty(p, -1),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Avatar(name: p, size: 32),
                      const SizedBox(width: 8),
                      Text('$n', style: TextStyles.section.copyWith(color: kind.ink, fontSize: 16)),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// "Bombe" mini-game: pass the phone before the hidden fuse runs out.
class BombScreen extends StatefulWidget {
  final DrawnCard card;
  final GameEngine game;
  final VoidCallback onPause;

  /// Called with the player holding the bomb when it exploded,
  /// or null when the players skipped the mini-game.
  final ValueChanged<String?> onDone;

  const BombScreen({
    super.key,
    required this.card,
    required this.game,
    required this.onPause,
    required this.onDone,
  });

  @override
  State<BombScreen> createState() => _BombScreenState();
}

class _BombScreenState extends State<BombScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _spark;
  late final int _fuseMs;
  Timer? _timer;
  int _passes = 0;
  bool _lit = false;
  bool _exploded = false;
  late final int _start;

  @override
  void initState() {
    super.initState();
    _fuseMs = 10000 + math.Random().nextInt(30001);
    final i = widget.game.players.indexOf(widget.card.reader);
    _start = i < 0 ? 0 : i;
    _spark = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _spark.dispose();
    super.dispose();
  }

  String _playerAt(int offset) {
    final players = widget.game.players;
    return players[(_start + offset) % players.length];
  }

  void _light() {
    HapticFeedback.mediumImpact();
    _spark.repeat(reverse: true);
    setState(() => _lit = true);
    _timer = Timer(Duration(milliseconds: _fuseMs), () {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      _spark.stop();
      setState(() => _exploded = true);
    });
  }

  void _pass() {
    HapticFeedback.selectionClick();
    setState(() => _passes++);
  }

  @override
  Widget build(BuildContext context) {
    final words = widget.game.words;
    final holder = _playerAt(_passes);
    final nextOne = _playerAt(_passes + 1);
    final theme = widget.card.bombTheme ?? '';

    final String status;
    if (_exploded) {
      status = 'Boum ! $holder tenait la bombe : $holder ${words.third} ${words.qty(3)}.';
    } else if (_lit) {
      status = 'Réponds à voix haute, puis passe le téléphone à $nextOne. Interdit de répéter une réponse.';
    } else {
      status = 'Chacun son tour, citez un mot du thème et passez le téléphone. '
          'La mèche dure entre 10 et 40 secondes, personne ne sait combien.';
    }

    return Scaffold(
      backgroundColor: Palette.cardGame,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(
                children: [
                  const KindPill(kind: CardKind.game, text: 'Mini-jeu · Bombe'),
                  const Spacer(),
                  SoftIconButton(
                    icon: Icons.pause_rounded,
                    tooltip: 'Pause et réglages',
                    kind: CardKind.game,
                    onPressed: widget.onPause,
                  ),
                ],
              ),
            ),
            Expanded(
              child: AnimatedBuilder(
                animation: _spark,
                builder: (context, _) => CustomPaint(
                  painter: BombPainter(glow: _lit && !_exploded ? _spark.value : 0, exploded: _exploded),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Thème', style: TextStyles.label.copyWith(color: Palette.ink.withValues(alpha: 0.85))),
                  const SizedBox(height: 2),
                  Text(theme, style: TextStyles.hero.copyWith(color: Palette.ink, fontSize: 30)),
                  const SizedBox(height: 10),
                  Text(status, style: TextStyles.body.copyWith(color: Palette.ink, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            if (_exploded)
              BottomAction(
                child: PrimaryButton(
                  label: 'Carte suivante',
                  color: Palette.ink,
                  onPressed: () => widget.onDone(holder),
                ),
              )
            else ...[
              if (!_lit)
                Center(
                  child: TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                    onPressed: () => widget.onDone(null),
                    child: Text('Passer le mini-jeu', style: TextStyles.label.copyWith(color: Palette.ink)),
                  ),
                ),
              BombZone(
                holder: holder,
                nextOne: nextOne,
                title: _lit ? 'J’ai répondu : touche n’importe où ici pour passer' : 'Touche ici pour allumer la mèche',
                hint: 'Si elle explose dans tes mains : ${words.qty(3)}.',
                onTap: _lit ? _pass : _light,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Large dark zone at the bottom of the bomb screen: easy to hit while passing the phone.
class BombZone extends StatelessWidget {
  final String holder;
  final String? nextOne;
  final String title;
  final String hint;
  final VoidCallback? onTap;

  const BombZone({
    super.key,
    required this.holder,
    required this.nextOne,
    required this.title,
    required this.hint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Semantics(
      button: onTap != null,
      label: '$holder tient la bombe. $title',
      excludeSemantics: true,
      child: Material(
        color: Palette.ink,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: InkWell(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 200),
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 22, 24, 24 + bottom),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Avatar(name: holder, size: 36),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$holder tient la bombe',
                          style: TextStyles.label.copyWith(color: Palette.paper, fontSize: 15),
                        ),
                      ),
                      if (nextOne != null)
                        Text('Ensuite : $nextOne', style: TextStyles.label.copyWith(color: Palette.muted)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    style: TextStyles.title.copyWith(color: Palette.paper, fontSize: 24, height: 1.15),
                  ),
                  const SizedBox(height: 8),
                  Text(hint, style: TextStyles.small),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Flat bomb: ink body, fuse and a yellow spark; an ink burst once exploded.
class BombPainter extends CustomPainter {
  final double glow;
  final bool exploded;

  BombPainter({required this.glow, required this.exploded});

  static const _spark = Color(0xFFFFD27A);

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width, size.height) * 0.3;
    final c = Offset(size.width / 2 - r * 0.1, size.height * 0.56);
    final ink = Paint()..color = Palette.ink;

    if (exploded) {
      final path = Path();
      const spikes = 12;
      for (var i = 0; i < spikes * 2; i++) {
        final a = i * math.pi / spikes - math.pi / 2;
        final rr = i.isEven ? r * 1.55 : r * 0.85;
        final p = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, ink);
      canvas.drawCircle(c, r * 0.55, Paint()..color = _spark);
      return;
    }

    canvas.drawCircle(c, r, ink);

    final cap = Rect.fromCenter(center: c + Offset(r * 0.62, -r * 0.86), width: r * 0.46, height: r * 0.34);
    canvas.save();
    canvas.translate(cap.center.dx, cap.center.dy);
    canvas.rotate(math.pi / 6);
    canvas.translate(-cap.center.dx, -cap.center.dy);
    canvas.drawRRect(RRect.fromRectAndRadius(cap, const Radius.circular(6)), ink);
    canvas.restore();

    final start = c + Offset(r * 0.78, -r * 1.02);
    final end = c + Offset(r * 1.45, -r * 1.25);
    final fuse = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(start.dx + r * 0.25, end.dy - r * 0.45, end.dx, end.dy);
    final stroke = Paint()
      ..color = Palette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(4.0, r * 0.08)
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(fuse, stroke);

    final sparkR = r * (0.15 + glow * 0.05);
    canvas.drawCircle(end, sparkR, Paint()..color = _spark);
    final rays = Paint()
      ..color = Palette.ink
      ..strokeWidth = math.max(3.0, r * 0.055)
      ..strokeCap = StrokeCap.round;
    for (final a in const [-90.0, -40.0, -140.0, 0.0]) {
      final rad = a * math.pi / 180;
      final dir = Offset(math.cos(rad), math.sin(rad));
      canvas.drawLine(end + dir * (sparkR * 1.5), end + dir * (sparkR * (2.2 + glow * 0.4)), rays);
    }
  }

  @override
  bool shouldRepaint(BombPainter old) => old.glow != glow || old.exploded != exploded;
}
