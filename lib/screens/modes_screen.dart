import 'package:flutter/material.dart';

import '../game/models.dart';
import '../game/modes.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'game_screen.dart';
import 'packs_screen.dart';

/// Starts a game in [mode]: the 18+ check, then the packs for "Sur mesure",
/// or straight to the first card.
Future<void> launchMode(
  BuildContext context,
  GameMode mode, {
  required VoidCallback onNeedPlayers,
}) async {
  final state = AppScope.of(context);
  if (mode.adult && !state.adultConfirmed) {
    final ok = await confirmAdult(context);
    if (!ok || !context.mounted) return;
    state.confirmAdult();
  }
  if (!context.mounted) return;
  if (mode.custom) {
    state.chooseMode(mode);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PacksScreen(flow: true, onNeedPlayers: onNeedPlayers)),
    );
    return;
  }
  if (state.players.length < 2) {
    state.chooseMode(mode);
    showSnack(context, 'Ajoute au moins deux joueurs pour lancer « ${mode.name} ».', error: true);
    onNeedPlayers();
    return;
  }
  final error = state.startWithMode(mode);
  if (error != null) {
    showSnack(context, error, error: true);
    return;
  }
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const GameScreen()),
  );
}

/// One kind of evening, as a large tile.
class ModeTile extends StatelessWidget {
  final GameMode mode;
  final bool selected;
  final int playerCount;
  final VoidCallback onTap;

  const ModeTile({
    super.key,
    required this.mode,
    required this.selected,
    required this.playerCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final intensity = mode.apply(const GameSettings()).intensity;
    final mismatch = mode.players != null && mode.players != playerCount;
    final String? players = mode.players != null
        ? 'Joueurs : ${mode.players}${mismatch ? ' · vous êtes $playerCount' : ''}'
        : (mode.meta.startsWith('3 joueurs') ? '3 joueurs et plus' : null);

    return Semantics(
      button: true,
      selected: selected,
      label: '${mode.name}. ${mode.desc}.'
          '${mode.custom ? '' : ' ${IntensityTag.label(intensity)}.'}'
          '${players == null ? '' : ' $players.'}'
          '${mode.adult ? ' Réservé aux adultes.' : ''}',
      excludeSemantics: true,
      child: Material(
        color: Palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: selected ? Palette.accent : Colors.transparent, width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 108),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                mode.name,
                                style: TextStyles.section.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
                              ),
                            ),
                            if (mode.adult) ...[
                              const SizedBox(width: 8),
                              const Badge18(),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(mode.desc, style: TextStyles.small.copyWith(fontSize: 14)),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (!mode.custom) IntensityTag(level: intensity),
                            if (players != null)
                              Text(
                                players,
                                style: TextStyles.label.copyWith(
                                  fontSize: 13,
                                  color: mismatch ? Palette.accent : Palette.muted,
                                ),
                              ),
                            if (mode.custom)
                              Text(
                                'Tu choisis les packs',
                                style: TextStyles.label.copyWith(fontSize: 13, color: Palette.muted),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    selected ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                    color: selected ? Palette.accent : Palette.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The online host picks the mode of the next game.
class ModePickerScreen extends StatelessWidget {
  const ModePickerScreen({super.key});

  Future<void> _pick(BuildContext context, AppState state, GameMode mode) async {
    if (mode.adult && !state.adultConfirmed) {
      final ok = await confirmAdult(context);
      if (!ok || !context.mounted) return;
      state.confirmAdult();
    }
    state.chooseMode(mode);
    if (!context.mounted) return;
    if (mode.custom) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const PacksScreen(flow: true, pickOnly: true)),
      );
    }
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final count = state.host?.players.length ?? state.players.length;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(
              children: [
                CircleIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Retour',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: 12),
                const Expanded(child: Text('Choisis ta soirée', style: TextStyles.title)),
              ],
            ),
            const SizedBox(height: 16),
            for (final mode in GameMode.all)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ModeTile(
                  mode: mode,
                  selected: mode.id == state.modeId,
                  playerCount: count,
                  onTap: () => _pick(context, state, mode),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
