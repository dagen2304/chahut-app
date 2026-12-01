import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/engine.dart';
import '../game/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'end_screen.dart';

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

    final double? progress =
        game.limit > 0 ? (game.drawn / game.limit).clamp(0.0, 1.0).toDouble() : null;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.pause_rounded,
                    tooltip: 'Pause',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Carte ${game.drawn}',
                                style: TextStyles.label.copyWith(fontSize: 13),
                              ),
                            ),
                            Text(
                              game.limit > 0 ? 'sur ${game.limit}' : 'partie sans fin',
                              style: TextStyles.small,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: progress ?? 1,
                            minHeight: 6,
                            backgroundColor: Palette.line,
                            color: progress == null ? Palette.line : Palette.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (!card.isBomb)
              for (final rule in game.visibleRules)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: _RuleBanner(rule: rule),
                ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
                child: card.isBomb
                    ? BombPanel(
                        key: ValueKey('bomb-${game.drawn}-${card.bombTheme}'),
                        card: card,
                        game: game,
                        onDone: (loser) {
                          if (loser != null) state.addPenalty(loser, 3);
                          _next(context, state);
                        },
                      )
                    : GestureDetector(
                        onHorizontalDragEnd: (d) {
                          if ((d.primaryVelocity ?? 0) < -250) _next(context, state);
                        },
                        child: _CardStack(card: card, state: state),
                      ),
              ),
            ),
            if (!card.isBomb) ...[
              const SizedBox(height: 12),
              _PenaltyStrip(game: game, state: state),
              BottomAction(
                child: Row(
                  children: [
                    Tooltip(
                      message: 'Passer la carte',
                      child: Material(
                        color: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: const BorderSide(color: Palette.line, width: 2),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => _next(context, state),
                          child: const SizedBox(
                            width: 60,
                            height: 60,
                            child: Icon(Icons.close_rounded, color: Palette.text),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Carte suivante',
                        onPressed: () => _next(context, state),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RuleBanner extends StatelessWidget {
  final ActiveRule rule;

  const _RuleBanner({required this.rule});

  @override
  Widget build(BuildContext context) {
    final left = math.max(rule.left, 0);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x73FF5A36)),
      ),
      child: Row(
        children: [
          const Icon(Icons.gavel_rounded, size: 18, color: Palette.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              rule.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.label.copyWith(fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          Text('$left carte${left > 1 ? 's' : ''}', style: TextStyles.small.copyWith(fontSize: 12)),
        ],
      ),
    );
  }
}

/// The current card, with two fanned cards behind it.
class _CardStack extends StatelessWidget {
  final DrawnCard card;
  final AppState state;

  const _CardStack({required this.card, required this.state});

  @override
  Widget build(BuildContext context) {
    final game = state.game!;
    final pack = state.packById(card.packId) ?? game.packById(card.packId);
    final color = card.isRuleEnd ? Palette.accent : Color(pack?.color ?? 0xFFE3C58F);
    final others = game.packs.map((p) => Color(p.color)).toList();
    final back1 = others.isEmpty ? color : others[game.drawn % others.length];
    final back2 = others.isEmpty ? color : others[(game.drawn + 1) % others.length];

    Widget ghost(Color c, double deg, EdgeInsets inset) => Positioned.fill(
          child: Padding(
            padding: inset,
            child: Transform.rotate(
              angle: deg * math.pi / 180,
              child: Container(
                decoration: BoxDecoration(
                  color: c,
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
          ),
        );

    return Stack(
      children: [
        ghost(back1, -5, const EdgeInsets.fromLTRB(4, 10, 10, 0)),
        ghost(back2, 4, const EdgeInsets.fromLTRB(12, 4, 2, 4)),
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final slide = Tween<Offset>(
                begin: const Offset(0.25, 0.04),
                end: Offset.zero,
              ).animate(animation);
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: GameCard(
              key: ValueKey('${card.type}-${card.number}-${card.text.hashCode}'),
              card: card,
              color: color,
              packName: card.isRuleEnd ? 'Règle terminée' : (pack?.name ?? ''),
              readerColor: state.colorFor(card.reader),
            ),
          ),
        ),
      ],
    );
  }
}

class GameCard extends StatelessWidget {
  final DrawnCard card;
  final Color color;
  final String packName;
  final int readerColor;

  const GameCard({
    super.key,
    required this.card,
    required this.color,
    required this.packName,
    required this.readerColor,
  });

  double _fontSize() {
    final len = card.text.length + (card.optionA?.length ?? 0) + (card.optionB?.length ?? 0);
    if (len < 80) return 26;
    if (len < 130) return 23;
    if (len < 190) return 20;
    return 18;
  }

  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyles.cardText.copyWith(fontSize: _fontSize());
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Palette.paper,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(color: Color(0x8C000000), blurRadius: 50, offset: Offset(0, 20)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: color,
            padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    CardType.label(card.type),
                    style: TextStyles.section.copyWith(color: Palette.ink, fontSize: 14),
                  ),
                ),
                if (card.ruleDuration != null)
                  Text(
                    'pendant ${card.ruleDuration} cartes',
                    style: TextStyles.label.copyWith(color: Palette.ink, fontSize: 12),
                  )
                else if (!card.isRuleEnd) ...[
                  Avatar(name: card.reader, color: readerColor, size: 26),
                  const SizedBox(width: 6),
                  Text(
                    '${card.reader} lit',
                    style: TextStyles.label.copyWith(color: Palette.ink, fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(card.text, style: textStyle),
                  if (card.optionA != null && card.optionB != null) ...[
                    const SizedBox(height: 16),
                    _Option(letter: 'A', text: card.optionA!, color: Palette.optionA),
                    const SizedBox(height: 10),
                    _Option(letter: 'B', text: card.optionB!, color: Palette.optionB),
                  ],
                  if (card.seconds != null) ...[
                    const SizedBox(height: 18),
                    ChronoTimer(key: ValueKey('chrono-${card.number}'), seconds: card.seconds!),
                  ],
                ],
              ),
            ),
          ),
          if (card.footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                card.footer!,
                style: TextStyles.label.copyWith(color: Palette.inkSoft, fontSize: 14),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    packName,
                    style: TextStyles.label.copyWith(color: Palette.inkSoft, fontSize: 13),
                  ),
                ),
                if (card.number > 0)
                  Text(
                    'n° ${card.number}',
                    style: TextStyles.label.copyWith(color: Palette.inkSoft, fontSize: 13),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  final String letter;
  final String text;
  final Color color;

  const _Option({required this.letter, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Palette.ink, shape: BoxShape.circle),
            child: Text(
              letter,
              style: TextStyles.section.copyWith(color: Palette.paper, fontSize: 14),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyles.cardText.copyWith(fontSize: 17),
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
      child: GestureDetector(
        onTap: _running ? null : _start,
        child: Container(
          height: 56,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Palette.ink,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Stack(
            children: [
              FractionallySizedBox(
                widthFactor: fraction,
                child: Container(color: _done ? Palette.accent : const Color(0xFF3A3439)),
              ),
              Center(
                child: Text(
                  label,
                  style: TextStyles.button.copyWith(color: Palette.paper, fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Row of avatars: tap to add a penalty, long-press to remove one.
class _PenaltyStrip extends StatelessWidget {
  final GameEngine game;
  final AppState state;

  const _PenaltyStrip({required this.game, required this.state});

  @override
  Widget build(BuildContext context) {
    final unit = game.words.unitPlural;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Touchez un joueur pour compter ses $unit',
            style: TextStyles.small.copyWith(fontSize: 12),
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 52,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: game.players.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final p = game.players[i];
              final n = game.scores[p] ?? 0;
              return Semantics(
                button: true,
                label: '$p, $n $unit. Toucher pour ajouter, appui long pour retirer.',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(26),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    state.addPenalty(p, 1);
                  },
                  onLongPress: () => state.addPenalty(p, -1),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
                    decoration: BoxDecoration(
                      color: Palette.surface,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Avatar(name: p, color: state.colorFor(p), size: 34),
                        const SizedBox(width: 8),
                        Text(
                          '$n',
                          style: TextStyles.section.copyWith(
                            color: n > 0 ? Palette.text : Palette.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// "Bombe" mini-game: pass the phone before the hidden fuse runs out.
class BombPanel extends StatefulWidget {
  final DrawnCard card;
  final GameEngine game;

  /// Called with the player holding the bomb when it exploded,
  /// or null when the players skipped the mini-game.
  final ValueChanged<String?> onDone;

  const BombPanel({super.key, required this.card, required this.game, required this.onDone});

  @override
  State<BombPanel> createState() => _BombPanelState();
}

class _BombPanelState extends State<BombPanel> with SingleTickerProviderStateMixin {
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
    _spark = AnimationController(vsync: this, duration: const Duration(milliseconds: 420))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _spark.dispose();
    super.dispose();
  }

  String get _holder {
    final players = widget.game.players;
    return players[(_start + _passes) % players.length];
  }

  void _light() {
    HapticFeedback.mediumImpact();
    setState(() => _lit = true);
    _timer = Timer(Duration(milliseconds: _fuseMs), () {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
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
    final holder = _holder;
    final state = AppScope.of(context);

    final String title;
    final String body;
    final String action;
    final VoidCallback onAction;
    if (_exploded) {
      title = 'Boum !';
      body = '$holder tenait la bombe : $holder ${words.third} ${words.qty(3)}.';
      action = 'Noter et continuer';
      onAction = () => widget.onDone(holder);
    } else if (_lit) {
      title = widget.card.bombTheme ?? '';
      body = 'Réponds, puis passe le téléphone à ta gauche. Interdit de répéter une réponse.';
      action = "J'ai répondu, je passe";
      onAction = _pass;
    } else {
      title = widget.card.bombTheme ?? '';
      body = 'Chacun son tour, citez un mot du thème et passez le téléphone vers la gauche. '
          'La mèche dure entre 10 et 40 secondes, personne ne sait combien.';
      action = 'Allumer la mèche';
      onAction = _light;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Palette.surface,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text('Mini-jeu · Bombe', style: TextStyles.label.copyWith(fontSize: 13)),
        ),
        Expanded(
          child: AnimatedBuilder(
            animation: _spark,
            builder: (context, _) => CustomPaint(
              painter: _BombPainter(
                glow: _lit && !_exploded ? _spark.value : 0,
                exploded: _exploded,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        Text(_exploded ? 'Thème : ${widget.card.bombTheme}' : 'Thème', style: TextStyles.small),
        const SizedBox(height: 4),
        Text(title, style: TextStyles.hero.copyWith(fontSize: 30)),
        const SizedBox(height: 10),
        Text(body, style: TextStyles.body),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Palette.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Avatar(name: holder, color: state.colorFor(holder), size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _exploded ? '$holder a perdu' : '$holder tient la bombe',
                  style: TextStyles.label.copyWith(fontSize: 15),
                ),
              ),
              Text('Si elle explose : ${words.qty(3)}', style: TextStyles.small),
            ],
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Column(
              children: [
                PrimaryButton(label: action, height: 68, onPressed: onAction),
                if (!_lit)
                  TextButton(
                    onPressed: () => widget.onDone(null),
                    child: const Text('Passer le mini-jeu', style: TextStyles.label),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BombPainter extends CustomPainter {
  final double glow;
  final bool exploded;

  _BombPainter({required this.glow, required this.exploded});

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width, size.height) * 0.3;
    final c = Offset(size.width / 2, size.height * 0.58);

    if (exploded) {
      final burst = Paint()..color = Palette.accent;
      final path = Path();
      const spikes = 14;
      for (var i = 0; i < spikes * 2; i++) {
        final a = i * math.pi / spikes;
        final rr = i.isEven ? r * 1.6 : r * 0.9;
        final p = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, burst);
      canvas.drawCircle(c, r * 0.7, Paint()..color = Palette.champagne);
      return;
    }

    canvas.drawCircle(c, r * 1.55, Paint()..color = Palette.accent.withAlpha((40 + glow * 30).round()));
    canvas.drawCircle(c, r * 1.2, Paint()..color = Palette.accent.withAlpha((50 + glow * 40).round()));
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(0, r * 1.15), width: r * 2.1, height: r * 0.3),
      Paint()..color = const Color(0x80000000),
    );
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF2B262D));
    canvas.drawCircle(
      c + Offset(-r * 0.35, -r * 0.38),
      r * 0.22,
      Paint()..color = const Color(0x2EFFFFFF),
    );

    final cap = Rect.fromCenter(center: c + Offset(r * 0.55, -r * 0.88), width: r * 0.42, height: r * 0.32);
    canvas.save();
    canvas.translate(cap.center.dx, cap.center.dy);
    canvas.rotate(math.pi / 6);
    canvas.translate(-cap.center.dx, -cap.center.dy);
    canvas.drawRRect(RRect.fromRectAndRadius(cap, const Radius.circular(6)), Paint()..color = const Color(0xFF4A434C));
    canvas.restore();

    final start = c + Offset(r * 0.68, -r * 1.02);
    final end = c + Offset(r * 1.3, -r * 1.45);
    final fuse = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(start.dx + r * 0.2, end.dy - r * 0.3, end.dx, end.dy);
    canvas.drawPath(
      fuse,
      Paint()
        ..color = Palette.champagne
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    final sparkR = r * (0.14 + glow * 0.06);
    canvas.drawCircle(end, sparkR * 1.8, Paint()..color = Palette.accent.withAlpha(110));
    canvas.drawCircle(end, sparkR, Paint()..color = Palette.accent);
    canvas.drawCircle(end, sparkR * 0.45, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_BombPainter old) => old.glow != glow || old.exploded != exploded;
}
