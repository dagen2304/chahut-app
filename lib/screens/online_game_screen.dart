import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../online/sessions.dart';
import '../online/table.dart';
import '../online/tally.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'game_screen.dart';
import 'host_lobby_screen.dart';

/// The online game, on the host's phone and on every guest's phone.
class OnlineGameScreen extends StatelessWidget {
  const OnlineGameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final session = state.online;
    if (session == null) {
      return _Message(
        title: 'Partie terminée',
        body: 'Cette partie en ligne est fermée.',
        onBack: () => Navigator.of(context).popUntil((r) => r.isFirst),
      );
    }
    return AnimatedBuilder(
      animation: session,
      builder: (context, _) => _OnlineBody(state: state, session: session),
    );
  }
}

int _colorOf(TableState table, String name) {
  final i = table.names.indexOf(name);
  final index = i >= 0 ? i : name.codeUnits.fold<int>(0, (a, b) => a + b);
  return AppState.avatarColors[index % AppState.avatarColors.length];
}

class _OnlineBody extends StatelessWidget {
  final AppState state;
  final OnlineSession session;

  const _OnlineBody({required this.state, required this.session});

  Future<void> _leave(BuildContext context) async {
    final ok = await confirmLeave(context, host: session.isHost);
    if (!ok || !context.mounted) return;
    final navigator = Navigator.of(context);
    await state.leaveOnline();
    navigator.popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final fatal = session.fatal;
    if (fatal != null) {
      return _Message(
        title: 'Fin de la partie',
        body: fatal,
        onBack: () {
          final navigator = Navigator.of(context);
          state.leaveOnline();
          navigator.popUntil((r) => r.isFirst);
        },
      );
    }

    final table = session.table;
    if (table == null || (!session.isHost && table.code.isEmpty)) {
      return _Message(
        title: 'Connexion…',
        body: session.notice ?? 'On rejoint la partie.',
        loading: true,
        onBack: () => _leave(context),
        backLabel: 'Annuler',
      );
    }

    Widget body;
    if (table.phase == TablePhase.play && table.card != null) {
      body = _PlayView(state: state, session: session, table: table);
    } else if (table.phase == TablePhase.over) {
      body = _OverView(state: state, session: session, table: table);
    } else {
      body = _WaitingView(session: session, table: table);
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(context);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Quitter la partie',
                      onPressed: () => _leave(context),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            table.phase == TablePhase.play
                                ? (table.limit > 0
                                    ? 'Carte ${table.drawn} sur ${table.limit}'
                                    : 'Carte ${table.drawn}')
                                : 'Salon',
                            style: TextStyles.label.copyWith(fontSize: 13),
                          ),
                          Text(
                            'Partie ${table.code} · ${table.players.length} joueurs',
                            style: TextStyles.small,
                          ),
                        ],
                      ),
                    ),
                    Avatar(name: session.myName, color: _colorOf(table, session.myName), size: 36),
                  ],
                ),
              ),
              if (session.notice != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: Palette.surfaceHigh,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(session.notice!, style: TextStyles.label.copyWith(fontSize: 13)),
                  ),
                ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- waiting

class _WaitingView extends StatelessWidget {
  final OnlineSession session;
  final TableState table;

  const _WaitingView({required this.session, required this.table});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        Text(
          session.isHost ? 'Retour au salon' : 'C’est presque parti',
          style: TextStyles.hero,
        ),
        const SizedBox(height: 8),
        Text(
          session.isHost
              ? 'Choisis de nouveaux packs pour relancer une partie.'
              : '${table.hostName} choisit les packs et lance la partie.',
          style: TextStyles.body,
        ),
        const SizedBox(height: 20),
        for (final p in table.players)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Avatar(name: p.name, color: _colorOf(table, p.name), size: 34),
                const SizedBox(width: 12),
                Expanded(child: Text(p.name, style: TextStyles.label.copyWith(fontSize: 15))),
                Text(p.host ? 'Hôte' : (p.phone ? '' : 'Sans téléphone'), style: TextStyles.small),
              ],
            ),
          ),
        if (session.isHost) ...[
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Ouvrir le salon',
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => const HostLobbyScreen()),
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------- playing

class _PlayView extends StatelessWidget {
  final AppState state;
  final OnlineSession session;
  final TableState table;

  const _PlayView({required this.state, required this.session, required this.table});

  @override
  Widget build(BuildContext context) {
    final card = table.card!;
    final host = session is HostSession ? session as HostSession : null;

    if (card.isBomb) {
      return _OnlineBomb(
        key: ValueKey('bomb-${table.seq}'),
        session: session,
        table: table,
      );
    }

    final pack = state.packById(card.packId);
    final color = card.isRuleEnd ? Palette.accent : Color(pack?.color ?? 0xFFE3C58F);
    final kind = AnswerKind.of(card.type);

    return Column(
      children: [
        for (final rule in table.rules)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                  Text('${rule.left} carte${rule.left > 1 ? 's' : ''}', style: TextStyles.small.copyWith(fontSize: 12)),
                ],
              ),
            ),
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0.2, 0.03), end: Offset.zero)
                      .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
                  child: child,
                ),
              ),
              child: GameCard(
                key: ValueKey('card-${table.seq}'),
                card: card,
                color: color,
                packName: card.isRuleEnd ? 'Règle terminée' : (pack?.name ?? ''),
                readerColor: _colorOf(table, card.reader),
              ),
            ),
          ),
        ),
        if (kind != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: _AnswerPanel(session: session, table: table, kind: kind),
          ),
        if (host != null) ...[
          const SizedBox(height: 10),
          _HostScores(host: host, table: table),
        ],
        BottomAction(
          child: host != null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PrimaryButton(
                      label: host.needsReveal
                          ? 'Révéler (${table.answered.length}/${table.voters.length})'
                          : 'Carte suivante',
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        host.needsReveal ? host.reveal() : host.nextCard();
                      },
                    ),
                    if (host.needsReveal)
                      TextButton(
                        onPressed: host.nextCard,
                        child: const Text('Passer sans révéler', style: TextStyles.label),
                      ),
                  ],
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    '${table.hostName} fait avancer les cartes.',
                    textAlign: TextAlign.center,
                    style: TextStyles.small,
                  ),
                ),
        ),
      ],
    );
  }
}

class _AnswerPanel extends StatelessWidget {
  final OnlineSession session;
  final TableState table;
  final String kind;

  const _AnswerPanel({required this.session, required this.table, required this.kind});

  @override
  Widget build(BuildContext context) {
    if (table.revealed) {
      return Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < table.result.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  table.result[i],
                  style: i == table.result.length - 1
                      ? TextStyles.label.copyWith(fontSize: 16, color: Palette.accent)
                      : TextStyles.body.copyWith(fontSize: 15),
                ),
              ),
          ],
        ),
      );
    }

    final canAnswer = table.voters.contains(session.myName);
    final mine = session.myAnswer;
    final options = answerOptions(kind, table.names);

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(AnswerKind.prompt(kind), style: TextStyles.label)),
              Text('${table.answered.length}/${table.voters.length}', style: TextStyles.small),
            ],
          ),
          const SizedBox(height: 10),
          if (!canAnswer)
            const Text('Tu regardes cette partie sans voter.', style: TextStyles.small)
          else if (kind == AnswerKind.player)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 132),
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: options
                      .map((o) => _Choice(
                            label: o.label,
                            selected: mine == o.value,
                            onTap: () => session.answer(o.value),
                          ))
                      .toList(),
                ),
              ),
            )
          else
            Row(
              children: [
                for (var i = 0; i < options.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: _Choice(
                      label: options[i].label,
                      selected: mine == options[i].value,
                      large: true,
                      onTap: () => session.answer(options[i].value),
                    ),
                  ),
                ],
              ],
            ),
          if (canAnswer && mine != null) ...[
            const SizedBox(height: 8),
            const Text('Réponse envoyée. Tu peux encore changer d’avis.', style: TextStyles.small),
          ],
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  final String label;
  final bool selected;
  final bool large;
  final VoidCallback onTap;

  const _Choice({required this.label, required this.selected, required this.onTap, this.large = false});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? Palette.accent : Palette.ground,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            height: large ? 52 : 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.label.copyWith(
                fontSize: large ? 16 : 14,
                color: selected ? Palette.ink : Palette.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Host only: tap a player to add a penalty, long-press to remove one.
class _HostScores extends StatelessWidget {
  final HostSession host;
  final TableState table;

  const _HostScores({required this.host, required this.table});

  @override
  Widget build(BuildContext context) {
    final players = host.engine?.players ?? table.names;
    return SizedBox(
      height: 46,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: players.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final p = players[i];
          final n = table.scores[p] ?? 0;
          return Semantics(
            button: true,
            label: '$p, $n ${table.words.unitPlural}. Toucher pour ajouter, appui long pour retirer.',
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(23),
              onTap: () {
                HapticFeedback.lightImpact();
                host.addPenalty(p, 1);
              },
              onLongPress: () => host.addPenalty(p, -1),
              child: Container(
                padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
                decoration: BoxDecoration(
                  color: Palette.surface,
                  borderRadius: BorderRadius.circular(23),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Avatar(name: p, color: _colorOf(table, p), size: 30),
                    const SizedBox(width: 8),
                    Text('$n', style: TextStyles.section.copyWith(color: n > 0 ? Palette.text : Palette.muted)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------- bomb

class _OnlineBomb extends StatefulWidget {
  final OnlineSession session;
  final TableState table;

  const _OnlineBomb({super.key, required this.session, required this.table});

  @override
  State<_OnlineBomb> createState() => _OnlineBombState();
}

class _OnlineBombState extends State<_OnlineBomb> with SingleTickerProviderStateMixin {
  late final AnimationController _spark;
  String? _lastHolder;

  @override
  void initState() {
    super.initState();
    _spark = AnimationController(vsync: this, duration: const Duration(milliseconds: 420))
      ..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _OnlineBomb oldWidget) {
    super.didUpdateWidget(oldWidget);
    final holder = widget.table.bomb.holder;
    if (holder == widget.session.myName && _lastHolder != holder && widget.table.bomb.lit) {
      HapticFeedback.heavyImpact();
    }
    _lastHolder = holder;
  }

  @override
  void dispose() {
    _spark.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final table = widget.table;
    final session = widget.session;
    final bomb = table.bomb;
    final card = table.card!;
    final words = table.words;
    final holder = bomb.holder ?? table.hostName;
    final mine = holder == session.myName;
    final host = session is HostSession ? session as HostSession : null;

    final String status;
    Widget? action;
    if (bomb.exploded) {
      status = 'Boum ! $holder ${words.third} ${words.qty(3)}.';
      if (host != null) {
        action = PrimaryButton(label: 'Carte suivante', onPressed: host.nextCard);
      }
    } else if (bomb.lit) {
      status = mine
          ? 'Tu as la bombe ! Réponds à voix haute, puis passe-la.'
          : '$holder a la bombe…';
      if (mine) {
        action = PrimaryButton(label: "J'ai répondu, je passe", height: 72, onPressed: session.passBomb);
      }
    } else {
      status = 'Chacun son tour, citez un mot du thème et passez la bombe d’un téléphone à l’autre. '
          'La mèche dure entre 10 et 40 secondes.';
      if (host != null) {
        action = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrimaryButton(label: 'Allumer la mèche', onPressed: host.lightBomb),
            TextButton(
              onPressed: host.nextCard,
              child: const Text('Passer le mini-jeu', style: TextStyles.label),
            ),
          ],
        );
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: Palette.surface, borderRadius: BorderRadius.circular(999)),
            child: Text('Mini-jeu · Bombe', style: TextStyles.label.copyWith(fontSize: 13)),
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: _spark,
              builder: (context, _) => CustomPaint(
                painter: BombPainter(
                  glow: bomb.lit && !bomb.exploded ? _spark.value : 0,
                  exploded: bomb.exploded,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          const Text('Thème', style: TextStyles.small),
          const SizedBox(height: 4),
          Text(card.bombTheme ?? '', style: TextStyles.hero.copyWith(fontSize: 30)),
          const SizedBox(height: 10),
          Text(
            status,
            style: mine && bomb.lit && !bomb.exploded
                ? TextStyles.label.copyWith(fontSize: 18, color: Palette.accent)
                : TextStyles.body,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Avatar(name: holder, color: _colorOf(table, holder), size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  bomb.exploded ? '$holder a perdu' : '$holder tient la bombe',
                  style: TextStyles.label.copyWith(fontSize: 15),
                ),
              ),
            ],
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: action ??
                  Text(
                    bomb.exploded ? '${table.hostName} passe à la suite.' : 'Attends ton tour…',
                    style: TextStyles.small,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- end

class _OverView extends StatelessWidget {
  final AppState state;
  final OnlineSession session;
  final TableState table;

  const _OverView({required this.state, required this.session, required this.table});

  @override
  Widget build(BuildContext context) {
    final words = table.words;
    final ranking = table.scores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final host = session is HostSession ? session as HostSession : null;
    final top = ranking.isEmpty ? null : ranking.first;
    final maxScore = (top == null || top.value == 0) ? 1 : top.value;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        const Text('Partie terminée', style: TextStyles.hero),
        const SizedBox(height: 16),
        if (top != null && top.value > 0)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Palette.paper, borderRadius: BorderRadius.circular(24)),
            child: Row(
              children: [
                Avatar(name: top.key, color: _colorOf(table, top.key), size: 64),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Le plus chahuté de la soirée',
                        style: TextStyles.label.copyWith(color: Palette.inkSoft, fontSize: 13),
                      ),
                      Text(top.key, style: TextStyles.title.copyWith(color: Palette.ink, fontSize: 24)),
                      Text(words.qty(top.value), style: TextStyles.label.copyWith(color: Palette.ink)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 18),
        for (final e in ranking)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 80,
                  child: Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyles.label),
                ),
                Expanded(
                  child: Container(
                    height: 20,
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(color: Palette.surface, borderRadius: BorderRadius.circular(6)),
                    child: FractionallySizedBox(
                      widthFactor: e.value == 0 ? 0.02 : e.value / maxScore,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Color(_colorOf(table, e.key)),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 36,
                  child: Text('${e.value}', textAlign: TextAlign.right, style: TextStyles.label),
                ),
              ],
            ),
          ),
        const SizedBox(height: 20),
        if (host != null) ...[
          PrimaryButton(
            label: 'Rejouer avec les mêmes',
            onPressed: () => host.playAgain(
              packs: state.activePacks,
              settings: state.settings,
              bombThemes: state.bombThemes,
            ),
          ),
          const SizedBox(height: 10),
          GhostButton(
            label: 'Changer les packs',
            onPressed: () {
              host.backToLobby();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(builder: (_) => const HostLobbyScreen()),
              );
            },
          ),
        ] else
          Text('${table.hostName} peut relancer une partie.', style: TextStyles.small),
      ],
    );
  }
}

// ---------------------------------------------------------------- misc

class _Message extends StatelessWidget {
  final String title;
  final String body;
  final VoidCallback onBack;
  final String backLabel;
  final bool loading;

  const _Message({
    required this.title,
    required this.body,
    required this.onBack,
    this.backLabel = "Retour à l'accueil",
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (loading) ...[
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(color: Palette.accent, strokeWidth: 3),
                ),
                const SizedBox(height: 20),
              ],
              Text(title, style: TextStyles.hero),
              const SizedBox(height: 10),
              Text(body, style: TextStyles.body),
              const SizedBox(height: 24),
              GhostButton(label: backLabel, onPressed: onBack),
            ],
          ),
        ),
      ),
    );
  }
}
