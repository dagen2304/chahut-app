import 'package:flutter/material.dart';

import '../game/engine.dart';
import '../game/models.dart';
import '../game/modes.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'game_screen.dart';

/// Pack selection for the "Sur mesure" mode. The "Packs" tab when [flow]
/// is false, a pushed page otherwise.
class PacksScreen extends StatelessWidget {
  final bool flow;

  /// Online host: only choose the packs, then go back.
  final bool pickOnly;
  final VoidCallback? onNeedPlayers;

  const PacksScreen({super.key, required this.flow, this.pickOnly = false, this.onNeedPlayers});

  Future<void> _toggle(BuildContext context, AppState state, Pack pack) async {
    if (state.togglePack(pack)) return;
    final ok = await confirmAdult(context);
    if (ok) {
      state.confirmAdult();
      state.togglePack(pack);
    }
  }

  void _play(BuildContext context, AppState state) {
    state.chooseMode(GameMode.byId('surmesure'));
    if (pickOnly) {
      Navigator.of(context).pop();
      return;
    }
    if (state.players.length < 2) {
      showSnack(context, 'Ajoute au moins deux joueurs pour lancer la partie.', error: true);
      onNeedPlayers?.call();
      return;
    }
    final error = state.startGame();
    if (error != null) {
      showSnack(context, error, error: true);
      return;
    }
    final route = MaterialPageRoute<void>(builder: (_) => const GameScreen());
    if (flow) {
      Navigator.of(context).pushReplacement(route);
    } else {
      Navigator.of(context).push(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final active = state.activePacks;
    final mine = state.customPack;
    final words = PenaltyWords.of(state.settings.mode);
    final sampleNames = state.players.length >= 3 ? state.players.take(3).toList() : const ['Larissa', 'Junior', 'Christelle'];

    String sample(Pack pack) {
      if (pack.cards.isEmpty) return '';
      final c = pack.cards.firstWhere((c) => c.level == 1, orElse: () => pack.cards.first);
      return fillTemplate(c.text, sampleNames, words);
    }

    int level(Pack pack) =>
        pack.cards.fold<int>(1, (m, c) => c.level > m ? c.level : m).clamp(1, 3).toInt();

    final list = ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      children: [
        Row(
          children: [
            if (flow) ...[
              CircleIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Retour',
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: 12),
            ],
            const Expanded(child: Text('Packs', style: TextStyles.title)),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                '${active.length} pack${active.length > 1 ? 's' : ''} · ${state.selectedCardCount} cartes',
                style: TextStyles.label.copyWith(color: Palette.muted),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
              onPressed: state.selectAllPacks,
              child: Text(
                state.allPacksSelected ? 'Tout décocher' : 'Tout cocher (sauf 18+)',
                style: TextStyles.label.copyWith(color: Palette.accent),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final pack in state.packs)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _PackTile(
              pack: pack,
              selected: state.isSelected(pack.id),
              meta: '${IntensityTag.label(level(pack))} · ${pack.cards.where(state.settings.allows).length} cartes',
              sample: sample(pack),
              onTap: () => _toggle(context, state, pack),
            ),
          ),
        if (mine != null)
          _PackTile(
            pack: mine,
            selected: state.settings.custom,
            meta: '${mine.cards.length} carte${mine.cards.length > 1 ? 's' : ''} écrites par vous',
            sample: sample(mine),
            onTap: () => state.updateSettings(state.settings.copyWith(custom: !state.settings.custom)),
          ),
        const SizedBox(height: 6),
        Text(
          'Le nombre de cartes suit l’intensité (${IntensityTag.label(state.settings.intensity)}), '
          'modifiable dans les réglages.',
          style: TextStyles.small,
        ),
      ],
    );

    final cta = Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: PrimaryButton(
        label: pickOnly
            ? 'Valider · ${active.length} pack${active.length > 1 ? 's' : ''}'
            : 'Jouer en sur mesure · ${active.length} pack${active.length > 1 ? 's' : ''}',
        onPressed: active.isEmpty ? null : () => _play(context, state),
      ),
    );

    if (!flow) {
      return Column(children: [Expanded(child: list), cta]);
    }
    return Scaffold(
      body: SafeArea(child: list),
      bottomNavigationBar: SafeArea(top: false, child: cta),
    );
  }
}

class _PackTile extends StatelessWidget {
  final Pack pack;
  final bool selected;
  final String meta;
  final String sample;
  final VoidCallback onTap;

  const _PackTile({
    required this.pack,
    required this.selected,
    required this.meta,
    required this.sample,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${pack.name}${pack.adult ? ', réservé aux adultes' : ''}, $meta',
      excludeSemantics: true,
      child: Material(
        color: Palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: selected ? Palette.accent : const Color(0xFF3A3439), width: 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 84),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            if (pack.adult) ...[
                              const Badge18(),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Text(
                                pack.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyles.section.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(meta, style: TextStyles.small),
                        if (sample.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            '« $sample »',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.small.copyWith(color: Palette.text, fontStyle: FontStyle.italic),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: selected ? Palette.accent : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(color: selected ? Palette.accent : Palette.line, width: 2),
                    ),
                    child: selected ? const Icon(Icons.check_rounded, size: 18, color: Palette.ink) : null,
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
