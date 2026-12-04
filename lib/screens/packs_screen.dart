import 'package:flutter/material.dart';

import '../game/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'settings_screen.dart';

/// Pack selection. Step 2 of the set-up when [flow] is true,
/// the "Packs" tab otherwise.
class PacksScreen extends StatelessWidget {
  final bool flow;

  const PacksScreen({super.key, required this.flow});

  Future<void> _toggle(BuildContext context, AppState state, Pack pack) async {
    if (state.togglePack(pack)) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Palette.surface,
        title: const Text('Pack réservé aux adultes', style: TextStyles.section),
        content: const Text(
          'Le pack Piment contient des questions osées sur la séduction et la vie amoureuse. '
          'Tous les joueurs ont-ils 18 ans ou plus ?',
          style: TextStyles.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Non', style: TextStyles.label),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Oui, tous majeurs',
              style: TextStyles.label.copyWith(color: Palette.accent),
            ),
          ),
        ],
      ),
    );
    if (ok == true) {
      state.confirmAdult();
      state.togglePack(pack);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final selectedCount = state.packs.where((p) => state.isSelected(p.id)).length;
    final mine = state.customPack;

    final tiles = <Widget>[
      for (final pack in state.packs)
        _PackTile(
          pack: pack,
          selected: state.isSelected(pack.id),
          count: pack.cards.where(state.settings.allows).length,
          onTap: () => _toggle(context, state, pack),
        ),
      if (mine != null)
        _PackTile(
          pack: mine,
          selected: state.settings.custom,
          count: mine.cards.length,
          onTap: () => state.updateSettings(
            state.settings.copyWith(custom: !state.settings.custom),
          ),
        ),
    ];

    final body = ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (flow)
          const StepHeader(step: 2, total: 3, title: 'Les packs')
        else
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Text('Packs', style: TextStyles.title),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '$selectedCount pack${selectedCount > 1 ? 's' : ''} · ${state.selectedCardCount} cartes',
                  style: TextStyles.label.copyWith(fontSize: 15),
                ),
              ),
              TextButton(
                onPressed: state.selectAllPacks,
                child: Text(
                  'Tout cocher',
                  style: TextStyles.label.copyWith(color: Palette.accent),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 108,
            ),
            children: tiles,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: Text(
            'Le nombre de cartes dépend de l\'intensité choisie à l\'étape suivante '
            '(${GameSettings.intensityLabel(state.settings.intensity)} pour l\'instant).',
            style: TextStyles.small,
          ),
        ),
      ],
    );

    if (!flow) return body;

    return Scaffold(
      body: SafeArea(child: body),
      bottomNavigationBar: BottomAction(
        child: PrimaryButton(
          label: 'Régler la partie',
          onPressed: state.activePacks.isEmpty
              ? null
              : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
                  ),
        ),
      ),
    );
  }
}

class _PackTile extends StatelessWidget {
  final Pack pack;
  final bool selected;
  final int count;
  final VoidCallback onTap;

  const _PackTile({
    required this.pack,
    required this.selected,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = Color(pack.color);
    return Semantics(
      button: true,
      selected: selected,
      label: '${pack.name}, ${pack.desc}, $count cartes',
      excludeSemantics: true,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 160),
        opacity: selected ? 1 : 0.78,
        child: Material(
          color: Palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: selected ? Palette.accent : const Color(0x0FFFFFFF),
              width: 2,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.only(right: 28),
                        child: Text(
                          pack.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles.section,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${pack.desc} · $count',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles.small.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                  if (selected)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(color: Palette.accent, shape: BoxShape.circle),
                        child: const Icon(Icons.check_rounded, size: 16, color: Palette.ink),
                      ),
                    )
                  else if (pack.adult)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0x66F2EDE7)),
                        ),
                        child: const Text(
                          '18+',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Palette.text,
                          ),
                        ),
                      ),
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
