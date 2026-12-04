import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../online/sessions.dart';
import '../online/table.dart';
import '../online/tally.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/card_kind.dart';
import '../widgets/common.dart';
import 'end_screen.dart';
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
    CardKind? kind;
    final card = table.card;
    if (table.phase == TablePhase.play && card != null) {
      kind = card.isBomb
          ? CardKind.game
          : kindOf(card.type, adultPack: state.packById(card.packId)?.adult ?? false);
      body = _PlayView(state: state, session: session, table: table, kind: kind);
    } else if (table.phase == TablePhase.over) {
      body = _OverView(state: state, session: session, table: table);
    } else {
      body = _WaitingView(session: session, table: table);
    }
    final ink = kind?.ink ?? Palette.text;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(context);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        color: kind?.color ?? Palette.ground,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Row(
                    children: [
                      if (kind != null)
                        SoftIconButton(
                          icon: Icons.close_rounded,
                          tooltip: 'Quitter la partie',
                          kind: kind,
                          onPressed: () => _leave(context),
                        )
                      else
                        CircleIconButton(
                          icon: Icons.close_rounded,
                          tooltip: 'Quitter la partie',
                          onPressed: () => _leave(context),
                        ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          table.phase == TablePhase.play
                              ? 'Partie ${table.code} · carte ${table.drawn}${table.limit > 0 ? ' sur ${table.limit}' : ''}'
                              : 'Partie ${table.code} · ${table.players.length} joueurs',
                          style: TextStyles.label.copyWith(color: ink),
                        ),
                      ),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: session.notice == null ? Palette.online : Palette.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(session.myName, style: TextStyles.label.copyWith(color: ink, fontSize: 13)),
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
                Avatar(name: p.name, size: 34),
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
  final CardKind kind;

  const _PlayView({required this.state, required this.session, required this.table, required this.kind});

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

    final answerKind = AnswerKind.of(card.type);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (table.rules.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: RuleChip(
              kind: kind,
              count: table.rules.length,
              text: table.rules.first.text,
              left: table.rules.first.left,
            ),
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            layoutBuilder: (current, previous) => Stack(
              fit: StackFit.expand,
              children: [...previous, if (current != null) current],
            ),
            transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
            child: CardFace(key: ValueKey('card-${table.seq}'), card: card, kind: kind),
          ),
        ),
        _BottomSheet(
          children: [
            if (answerKind != null) _AnswerPanel(session: session, table: table, kind: answerKind),
            if (host != null) ...[
              if (answerKind != null) const SizedBox(height: 14),
              _HostScores(host: host, table: table),
              const SizedBox(height: 10),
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
                Center(
                  child: TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                    onPressed: host.nextCard,
                    child: const Text('Passer sans révéler', style: TextStyles.label),
                  ),
                ),
            ] else ...[
              if (answerKind != null) const SizedBox(height: 10),
              Text(
                '${table.hostName} fait avancer les cartes.',
                textAlign: answerKind == null ? TextAlign.center : TextAlign.start,
                style: TextStyles.small,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Dark panel at the bottom of the screen, under the coloured card.
class _BottomSheet extends StatelessWidget {
  final List<Widget> children;

  const _BottomSheet({required this.children});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + bottom),
      decoration: const BoxDecoration(
        color: Palette.ground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Résultat', style: TextStyles.section.copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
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
      );
    }

    final canAnswer = table.voters.contains(session.myName);
    final mine = session.myAnswer;
    final options = answerOptions(kind, table.names);
    final n = table.answered.length;
    final total = table.voters.length;

    String? sent;
    if (mine != null) {
      final match = options.where((o) => o.value == mine);
      final label = match.isEmpty ? mine : match.first.label;
      sent = kind == AnswerKind.player
          ? 'Vote envoyé pour $label. Tu peux changer d’avis jusqu’au résultat.'
          : 'Réponse envoyée : $label. Tu peux changer d’avis jusqu’au résultat.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                AnswerKind.prompt(kind),
                style: TextStyles.section.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            Text('$n sur $total ${n > 1 ? 'ont' : 'a'} répondu', style: TextStyles.label.copyWith(color: Palette.muted)),
          ],
        ),
        const SizedBox(height: 12),
        if (!canAnswer)
          const Text('Tu regardes cette partie sans voter.', style: TextStyles.small)
        else if (kind == AnswerKind.player)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 180),
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 3.1,
              children: [
                for (final o in options)
                  _Choice(
                    label: o.label,
                    avatar: true,
                    selected: mine == o.value,
                    onTap: () => session.answer(o.value),
                  ),
              ],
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
                    onTap: () => session.answer(options[i].value),
                  ),
                ),
              ],
            ],
          ),
        if (canAnswer && sent != null) ...[
          const SizedBox(height: 10),
          Text(sent, style: TextStyles.small),
        ],
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  final String label;
  final bool selected;
  final bool avatar;
  final VoidCallback onTap;

  const _Choice({required this.label, required this.selected, required this.onTap, this.avatar = false});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? const Color(0x24FF5A36) : Palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? Palette.accent : const Color(0xFF3A3439), width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: avatar ? Alignment.centerLeft : Alignment.center,
            child: Row(
              mainAxisSize: avatar ? MainAxisSize.max : MainAxisSize.min,
              children: [
                if (avatar) ...[
                  Avatar(name: label, size: 28),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.label.copyWith(fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Host only: tap a player to add a gage, long-press to remove one.
class _HostScores extends StatelessWidget {
  final HostSession host;
  final TableState table;

  const _HostScores({required this.host, required this.table});

  @override
  Widget build(BuildContext context) {
    final players = host.engine?.players ?? table.names;
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: players.length,
        separatorBuilder: (context, index) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final p = players[i];
          final n = table.scores[p] ?? 0;
          return Semantics(
            button: true,
            label: '$p, $n ${table.words.unitPlural}. Toucher pour ajouter un gage, appui long pour en retirer un.',
            excludeSemantics: true,
            child: Material(
              color: Palette.surface,
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () {
                  HapticFeedback.lightImpact();
                  host.addPenalty(p, 1);
                },
                onLongPress: () => host.addPenalty(p, -1),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Avatar(name: p, size: 30),
                      const SizedBox(width: 8),
                      Text('$n', style: TextStyles.section.copyWith(color: n > 0 ? Palette.text : Palette.muted)),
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
    if (bomb.exploded) {
      status = 'Boum ! $holder tenait la bombe : $holder ${words.third} ${words.qty(3)}.';
    } else if (bomb.lit) {
      status = mine ? 'Tu as la bombe ! Réponds à voix haute, puis passe-la.' : '$holder a la bombe…';
    } else {
      status = 'Chacun son tour, citez un mot du thème et passez la bombe d’un téléphone à l’autre. '
          'La mèche dure entre 10 et 40 secondes.';
    }

    Widget bottom;
    if (bomb.exploded) {
      bottom = BottomAction(
        child: host != null
            ? PrimaryButton(label: 'Carte suivante', color: Palette.ink, onPressed: host.nextCard)
            : Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  '${table.hostName} passe à la suite.',
                  textAlign: TextAlign.center,
                  style: TextStyles.label.copyWith(color: Palette.ink),
                ),
              ),
      );
    } else if (bomb.lit) {
      bottom = BombZone(
        holder: holder,
        nextOne: null,
        title: mine ? 'J’ai répondu : touche n’importe où ici pour passer' : 'Attends ton tour…',
        hint: 'Si elle explose dans tes mains : ${words.qty(3)}.',
        onTap: mine ? session.passBomb : null,
      );
    } else {
      bottom = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (host != null)
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
              onPressed: host.nextCard,
              child: Text('Passer le mini-jeu', style: TextStyles.label.copyWith(color: Palette.ink)),
            ),
          BombZone(
            holder: holder,
            nextOne: null,
            title: host != null ? 'Touche ici pour allumer la mèche' : '${table.hostName} va allumer la mèche…',
            hint: 'Si elle explose dans tes mains : ${words.qty(3)}.',
            onTap: host?.lightBomb,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: KindPill(kind: CardKind.game, text: 'Mini-jeu · Bombe'),
          ),
        ),
        Expanded(
          child: AnimatedBuilder(
            animation: _spark,
            builder: (context, _) => CustomPaint(
              painter: BombPainter(glow: bomb.lit && !bomb.exploded ? _spark.value : 0, exploded: bomb.exploded),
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
              Text(card.bombTheme ?? '', style: TextStyles.hero.copyWith(color: Palette.ink, fontSize: 30)),
              const SizedBox(height: 10),
              Text(status, style: TextStyles.body.copyWith(color: Palette.ink, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        bottom,
      ],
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
    final total = ranking.fold<int>(0, (a, e) => a + e.value);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Text('${table.drawn} cartes · ${table.players.length} joueurs', style: TextStyles.label.copyWith(color: Palette.muted)),
        const SizedBox(height: 4),
        const Text('Partie terminée', style: TextStyles.hero),
        const SizedBox(height: 16),
        GagesHero(
          name: top != null && top.value > 0 ? top.key : null,
          detail: top != null && top.value > 0
              ? '${top.value} gage${top.value > 1 ? 's' : ''}, payés en ${words.unitPlural}'
              : 'Personne n’a compté de gage',
        ),
        const SizedBox(height: 20),
        if (total > 0) ...[
          const Text('Gages par joueur', style: TextStyles.section),
          const SizedBox(height: 10),
          GagesBars(ranking: ranking),
          const SizedBox(height: 20),
        ],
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
            label: 'Changer de mode',
            onPressed: () {
              host.backToLobby();
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(builder: (_) => const HostLobbyScreen()),
              );
            },
          ),
        ] else
          Text('${table.hostName} peut relancer une partie.', style: TextStyles.small),
        const SizedBox(height: 12),
        const Text(
          'Pensez à boire de l’eau et à rentrer en sécurité.',
          textAlign: TextAlign.center,
          style: TextStyles.small,
        ),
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
