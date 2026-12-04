import 'package:flutter/material.dart';

import '../game/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'modes_screen.dart';

/// "Joueurs" tab: who plays, in which order, and saved groups.
class PlayersScreen extends StatefulWidget {
  final VoidCallback onNeedPlayers;

  const PlayersScreen({super.key, required this.onNeedPlayers});

  @override
  State<PlayersScreen> createState() => _PlayersScreenState();
}

class _PlayersScreenState extends State<PlayersScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add(AppState state) {
    final error = state.addPlayer(_controller.text);
    setState(() => _error = error);
    if (error == null) {
      _controller.clear();
      _focus.requestFocus();
    }
  }

  Future<void> _saveGroup(AppState state) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Palette.surface,
        title: const Text('Enregistrer ce groupe', style: TextStyles.section),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 30,
          style: TextStyles.body,
          decoration: const InputDecoration(hintText: 'Ex. : Les colocs'),
          onSubmitted: (v) => Navigator.of(context).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler', style: TextStyles.label),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text('Enregistrer', style: TextStyles.label.copyWith(color: Palette.accent)),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name != null && name.trim().isNotEmpty) {
      state.saveGroup(name);
      if (mounted) showSnack(context, 'Groupe « ${name.trim()} » enregistré.');
    }
  }

  Future<void> _deleteGroup(AppState state, PlayerGroup group) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Palette.surface,
        title: Text('Supprimer « ${group.name} » ?', style: TextStyles.section),
        content: Text(group.players.join(', '), style: TextStyles.body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Garder', style: TextStyles.label),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Supprimer', style: TextStyles.label.copyWith(color: Palette.accent)),
          ),
        ],
      ),
    );
    if (ok == true) state.deleteGroup(group);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final players = state.players;
    final n = players.length;
    final mode = state.mode;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            children: [
              const Text('Joueurs', style: TextStyles.title),
              const SizedBox(height: 4),
              const Text(
                'Ordre de passage : maintiens la poignée pour déplacer un joueur.',
                style: TextStyles.small,
              ),
              const SizedBox(height: 14),
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: n,
                onReorder: state.movePlayer,
                itemBuilder: (context, i) {
                  final p = players[i];
                  return Padding(
                    key: ValueKey('player-$p'),
                    padding: const EdgeInsets.only(bottom: 6),
                    child: _PlayerRow(
                      index: i,
                      name: p,
                      onRemove: () => state.removePlayer(p),
                    ),
                  );
                },
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focus,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _add(state),
                      style: TextStyles.body.copyWith(color: Palette.ink),
                      decoration: InputDecoration(
                        hintText: 'Ajouter un joueur',
                        hintStyle: TextStyles.body.copyWith(color: Palette.inkSoft),
                        filled: true,
                        fillColor: Palette.paper,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: 'Ajouter le joueur',
                    excludeSemantics: true,
                    child: Material(
                      color: Palette.accent,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _add(state),
                        child: const SizedBox(
                          width: 52,
                          height: 52,
                          child: Icon(Icons.add_rounded, color: Palette.ink, size: 26),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyles.label.copyWith(color: Palette.accent)),
              ],
              const SizedBox(height: 22),
              Row(
                children: [
                  const Expanded(child: Text('Groupes enregistrés', style: TextStyles.section)),
                  if (n > 0)
                    TextButton(
                      style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                      onPressed: () => _saveGroup(state),
                      child: Text(
                        'Enregistrer ce groupe',
                        style: TextStyles.label.copyWith(color: Palette.accent),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              if (state.groups.isEmpty)
                const Text(
                  'Enregistre ta bande habituelle pour la retrouver en un geste.',
                  style: TextStyles.small,
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final g in state.groups)
                      Semantics(
                        button: true,
                        label: '${g.name}, ${g.players.length} joueurs. Appui long pour supprimer.',
                        excludeSemantics: true,
                        child: Material(
                          color: Palette.surface,
                          borderRadius: BorderRadius.circular(22),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(22),
                            onTap: () {
                              state.loadGroup(g);
                              showSnack(context, '« ${g.name} » est prêt à jouer.');
                            },
                            onLongPress: () => _deleteGroup(state, g),
                            child: SizedBox(
                              height: 44,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(g.name, style: TextStyles.label),
                                    Text(' · ${g.players.length}', style: TextStyles.label.copyWith(color: Palette.muted)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: PrimaryButton(
            label: n >= 2
                ? 'Lancer « ${mode.name} » · $n joueurs'
                : 'Encore ${2 - n} joueur${n == 1 ? '' : 's'}',
            onPressed: n >= 2 ? () => launchMode(context, mode, onNeedPlayers: widget.onNeedPlayers) : null,
          ),
        ),
      ],
    );
  }
}

class _PlayerRow extends StatelessWidget {
  final int index;
  final String name;
  final VoidCallback onRemove;

  const _PlayerRow({required this.index, required this.name, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: index,
            child: Semantics(
              label: 'Déplacer $name',
              child: const SizedBox(
                width: 44,
                height: 56,
                child: Icon(Icons.drag_indicator_rounded, color: Palette.muted),
              ),
            ),
          ),
          SizedBox(
            width: 22,
            child: Text('${index + 1}', style: TextStyles.label.copyWith(color: Palette.muted)),
          ),
          Avatar(name: name, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.label.copyWith(fontSize: 16),
            ),
          ),
          SizedBox(
            width: 44,
            height: 44,
            child: IconButton(
              tooltip: 'Retirer $name',
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded, size: 20, color: Palette.muted),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }
}
