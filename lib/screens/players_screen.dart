import 'package:flutter/material.dart';

import '../game/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'packs_screen.dart';

/// Players and saved groups. Step 1 of the set-up when [flow] is true,
/// the "Groupes" tab otherwise.
class PlayersScreen extends StatefulWidget {
  final bool flow;

  const PlayersScreen({super.key, required this.flow});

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
        title: const Text('Enregistrer le groupe', style: TextStyles.section),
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
            child: Text(
              'Enregistrer',
              style: TextStyles.label.copyWith(color: Palette.accent),
            ),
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

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final canGo = state.players.length >= 2;

    final body = ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (widget.flow)
          const StepHeader(step: 1, total: 3, title: 'Qui joue ?')
        else
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Text('Groupes', style: TextStyles.title),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ajouter un joueur', style: TextStyles.label),
              const SizedBox(height: 8),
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
                        hintText: 'Prénom',
                        hintStyle: TextStyles.body.copyWith(color: Palette.inkSoft),
                        filled: true,
                        fillColor: Palette.paper,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: 'Ajouter le joueur',
                    child: Material(
                      color: Palette.accent,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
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
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${state.players.length} joueur${state.players.length > 1 ? 's' : ''}',
                  style: TextStyles.section,
                ),
              ),
              if (state.players.isNotEmpty)
                TextButton(
                  onPressed: () => _saveGroup(state),
                  child: Text(
                    'Enregistrer le groupe',
                    style: TextStyles.label.copyWith(color: Palette.accent),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: state.players.isEmpty
              ? const Panel(
                  child: Text(
                    'Ajoute les prénoms de tous les joueurs. Il en faut au moins deux.',
                    style: TextStyles.small,
                  ),
                )
              : GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.9,
                  children: state.players
                      .map((p) => _PlayerTile(
                            name: p,
                            color: state.colorFor(p),
                            onRemove: () => state.removePlayer(p),
                          ))
                      .toList(),
                ),
        ),
        if (state.groups.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 24, 20, 10),
            child: Text('Groupes enregistrés', style: TextStyles.section),
          ),
          ...state.groups.map((g) => Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: _GroupTile(
                  group: g,
                  onLoad: () {
                    state.loadGroup(g);
                    showSnack(context, '« ${g.name} » est prêt à jouer.');
                  },
                  onDelete: () => state.deleteGroup(g),
                ),
              )),
        ],
      ],
    );

    if (!widget.flow) return body;

    return Scaffold(
      body: SafeArea(child: body),
      bottomNavigationBar: BottomAction(
        child: PrimaryButton(
          label: canGo
              ? 'Choisir les packs'
              : 'Encore ${2 - state.players.length} joueur${state.players.isEmpty ? 's' : ''}',
          onPressed: canGo
              ? () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const PacksScreen(flow: true)),
                  )
              : null,
        ),
      ),
    );
  }
}

class _PlayerTile extends StatelessWidget {
  final String name;
  final int color;
  final VoidCallback onRemove;

  const _PlayerTile({required this.name, required this.color, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Avatar(name: name, color: color),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.label.copyWith(fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              tooltip: 'Retirer $name',
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded, size: 18, color: Palette.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  final PlayerGroup group;
  final VoidCallback onLoad;
  final VoidCallback onDelete;

  const _GroupTile({required this.group, required this.onLoad, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Palette.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onLoad,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(group.name, style: TextStyles.label.copyWith(fontSize: 15)),
                    Text(
                      group.players.join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.small,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Supprimer le groupe',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded, color: Palette.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
