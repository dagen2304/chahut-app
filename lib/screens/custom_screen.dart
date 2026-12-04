import 'package:flutter/material.dart';

import '../game/engine.dart';
import '../game/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/card_kind.dart';
import '../widgets/common.dart';

/// "Mes cartes": write your own cards, with a preview in the game colours.
class CustomScreen extends StatefulWidget {
  const CustomScreen({super.key});

  @override
  State<CustomScreen> createState() => _CustomScreenState();
}

class _CustomScreenState extends State<CustomScreen> {
  final _controller = TextEditingController();
  String _type = CardType.dare;
  CustomCard? _editing;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {
          if (_controller.text.trim().length >= 5) _error = null;
        }));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _insert(String token) {
    final value = _controller.value;
    final sel = value.selection;
    final start = sel.isValid ? sel.start : value.text.length;
    final end = sel.isValid ? sel.end : value.text.length;
    final text = value.text.replaceRange(start, end, token);
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: start + token.length),
    );
  }

  DrawnCard _preview(AppState state) {
    final names = state.players.length >= 2 ? state.players.take(3).toList() : const ['Larissa', 'Boris', 'Christelle'];
    var raw = _controller.text.trim();
    if (raw.isEmpty) raw = '{p1}, imite {p2} au réveil. Refus : {T} {2}.';
    String? footer;
    if (_type == CardType.neverHave) footer = "Ceux qui l'ont déjà fait {BP} {1}.";
    if (_type == CardType.vote) footer = 'Le plus désigné {B} {2}.';
    final words = PenaltyWords.of(state.settings.mode);
    return DrawnCard(
      type: _type,
      packId: AppState.customPackId,
      text: fillTemplate(raw, names, words),
      number: 0,
      reader: names.first,
      footer: footer == null ? null : fillTemplate(footer, names, words),
      ruleDuration: _type == CardType.rule ? 8 : null,
    );
  }

  void _save(AppState state) {
    final text = _controller.text.trim();
    if (text.length < 5) {
      setState(() => _error = 'Écris au moins quelques mots : ta carte est trop courte.');
      return;
    }
    final old = _editing;
    if (old != null) state.removeCustomCard(old);
    state.addCustomCard(CustomCard(type: _type, text: text));
    _controller.clear();
    setState(() {
      _editing = null;
      _error = null;
    });
    FocusScope.of(context).unfocus();
    showSnack(context, old != null ? 'Carte modifiée.' : 'Carte ajoutée au pack « Mes cartes ».');
  }

  void _edit(CustomCard card) {
    setState(() {
      _editing = card;
      _type = CardType.customChoices.contains(card.type) ? card.type : CardType.dare;
    });
    _controller.text = card.text;
    _controller.selection = TextSelection.collapsed(offset: card.text.length);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final cards = state.customCards;
    final preview = _preview(state);
    final previewKind = kindOf(_type);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Expanded(child: Text('Mes cartes', style: TextStyles.title)),
                  Text(
                    '${cards.length} carte${cards.length > 1 ? 's' : ''}',
                    style: TextStyles.label.copyWith(color: Palette.muted),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Type de carte', style: TextStyles.label),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in CardType.customChoices)
                    _TypeChip(
                      label: CardType.label(t).replaceFirst('Nouvelle règle', 'Règle'),
                      selected: t == _type,
                      onTap: () => setState(() => _type = t),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Texte', style: TextStyles.label),
              const SizedBox(height: 6),
              TextField(
                controller: _controller,
                minLines: 3,
                maxLines: 5,
                maxLength: 220,
                textCapitalization: TextCapitalization.sentences,
                style: TextStyles.body.copyWith(color: Palette.ink),
                decoration: InputDecoration(
                  hintText: '{p1}, imite {p2} au réveil. Refus : {T} {2}.',
                  hintStyle: TextStyles.body.copyWith(color: Palette.inkSoft),
                  filled: true,
                  fillColor: Palette.paper,
                  counterStyle: TextStyles.small,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              if (_error != null) ...[
                Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 18, color: Palette.accent),
                    const SizedBox(width: 6),
                    Expanded(child: Text(_error!, style: TextStyles.label.copyWith(color: Palette.accent))),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _TokenButton(label: '+ Joueur', onTap: () => _insert('{p1}')),
                  _TokenButton(label: '+ 2e joueur', onTap: () => _insert('{p2}')),
                  _TokenButton(label: '+ Pénalité', onTap: () => _insert('{T} {2}')),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Les boutons insèrent un prénom tiré au hasard ou une pénalité, '
                'qui devient « bois 2 gorgées », « fais 2 squats » ou « prends 2 points ».',
                style: TextStyles.small,
              ),
              const SizedBox(height: 16),
              Text('Aperçu en jeu', style: TextStyles.label.copyWith(color: Palette.muted)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                decoration: BoxDecoration(color: previewKind.color, borderRadius: BorderRadius.circular(18)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KindPill(kind: previewKind, text: pillText(preview, previewKind)),
                    const SizedBox(height: 10),
                    Text(
                      preview.text,
                      style: TextStyle(
                        fontFamily: Fonts.display,
                        fontWeight: FontWeight.w700,
                        fontSize: 19,
                        height: 1.2,
                        color: previewKind.ink,
                      ),
                    ),
                    if (preview.footer != null) ...[
                      const SizedBox(height: 8),
                      Text(preview.footer!, style: TextStyles.label.copyWith(color: previewKind.ink)),
                    ],
                  ],
                ),
              ),
              if (cards.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text('Déjà créées', style: TextStyles.section),
                const SizedBox(height: 8),
                for (final c in cards)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: _CardRow(
                      card: c,
                      editing: identical(c, _editing),
                      onEdit: () => _edit(c),
                      onDelete: () {
                        if (identical(c, _editing)) {
                          _controller.clear();
                          setState(() => _editing = null);
                        }
                        state.removeCustomCard(c);
                      },
                    ),
                  ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Row(
            children: [
              if (_editing != null) ...[
                SizedBox(
                  width: 120,
                  child: GhostButton(
                    label: 'Annuler',
                    height: 60,
                    onPressed: () {
                      _controller.clear();
                      setState(() => _editing = null);
                    },
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: PrimaryButton(
                  label: _editing != null ? 'Enregistrer' : 'Ajouter la carte',
                  onPressed: () => _save(state),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? Palette.paper : Colors.transparent,
        shape: StadiumBorder(side: BorderSide(color: selected ? Palette.paper : Palette.line, width: 2)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: TextStyles.label.copyWith(color: selected ? Palette.ink : Palette.text),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TokenButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _TokenButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Palette.sand,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              widthFactor: 1,
              child: Text(label, style: TextStyles.label.copyWith(color: Palette.ink)),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardRow extends StatelessWidget {
  final CustomCard card;
  final bool editing;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CardRow({required this.card, required this.editing, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final kind = kindOf(card.type);
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: editing ? Palette.accent : Colors.transparent, width: 2),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(color: kind.color, borderRadius: BorderRadius.circular(6)),
            child: Text(
              kind == CardKind.rule ? 'Règle' : CardType.label(card.type),
              style: TextStyles.label.copyWith(color: kind.ink, fontSize: 12),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              card.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.body.copyWith(fontSize: 14),
            ),
          ),
          SizedBox(
            width: 44,
            height: 44,
            child: IconButton(
              tooltip: 'Modifier la carte',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 20, color: Palette.text),
            ),
          ),
          SizedBox(
            width: 44,
            height: 44,
            child: IconButton(
              tooltip: 'Supprimer la carte',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Palette.muted),
            ),
          ),
        ],
      ),
    );
  }
}
