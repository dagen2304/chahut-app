import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../online/sessions.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'modes_screen.dart';
import 'online_game_screen.dart';

/// The host shows the code, picks the mode and launches the game.
class HostLobbyScreen extends StatefulWidget {
  const HostLobbyScreen({super.key});

  @override
  State<HostLobbyScreen> createState() => _HostLobbyScreenState();
}

class _HostLobbyScreenState extends State<HostLobbyScreen> {
  final _local = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _local.dispose();
    super.dispose();
  }

  Future<void> _leave(AppState state) async {
    final ok = await confirmLeave(context, host: true);
    if (!ok || !mounted) return;
    final navigator = Navigator.of(context);
    await state.leaveOnline();
    navigator.popUntil((r) => r.isFirst);
  }

  void _start(AppState state) {
    final error = state.startOnlineGame();
    if (error != null) {
      showSnack(context, error, error: true);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const OnlineGameScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final host = state.host;
    if (host == null) {
      return Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            child: const Text("Retour à l'accueil", style: TextStyles.label),
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: host,
      builder: (context, _) {
        final players = host.players;
        final canGo = host.hasCode && players.length >= 2;
        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Fermer le salon',
                      onPressed: () => _leave(state),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(child: Text('Le salon', style: TextStyles.title)),
                  ],
                ),
                const SizedBox(height: 16),
                _CodeCard(code: host.code, notice: host.notice),
                const SizedBox(height: 12),
                Material(
                  color: Palette.surface,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const ModePickerScreen()),
                    ),
                    child: SizedBox(
                      height: 52,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text('Mode : ${state.mode.name}', style: TextStyles.label.copyWith(fontSize: 15)),
                            ),
                            Text('Changer', style: TextStyles.label.copyWith(color: Palette.accent)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  '${players.length} joueur${players.length > 1 ? 's' : ''}',
                  style: TextStyles.section,
                ),
                const SizedBox(height: 8),
                for (final p in players)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.only(left: 10),
                      decoration: BoxDecoration(color: Palette.surface, borderRadius: BorderRadius.circular(14)),
                      child: Row(
                        children: [
                          Avatar(name: p.name, size: 32),
                          const SizedBox(width: 10),
                          Expanded(child: Text(p.name, style: TextStyles.label.copyWith(fontSize: 15))),
                          _Status(
                            label: p.host
                                ? 'Hôte'
                                : !p.phone
                                    ? 'Sans téléphone'
                                    : p.online
                                        ? 'Connecté'
                                        : 'En attente…',
                            color: p.host || (p.phone && p.online)
                                ? Palette.online
                                : !p.phone
                                    ? Palette.muted
                                    : Palette.accent,
                          ),
                          if (!p.host)
                            SizedBox(
                              width: 44,
                              height: 44,
                              child: IconButton(
                                tooltip: 'Retirer ${p.name}',
                                onPressed: () => host.removePlayer(p.name),
                                icon: const Icon(Icons.close_rounded, size: 18, color: Palette.muted),
                              ),
                            )
                          else
                            const SizedBox(width: 14),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                const Text('Quelqu’un joue sans téléphone ?', style: TextStyles.label),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _local,
                        textCapitalization: TextCapitalization.words,
                        style: TextStyles.body.copyWith(color: Palette.ink),
                        onSubmitted: (_) => _addLocal(host),
                        decoration: InputDecoration(
                          hintText: 'Prénom',
                          hintStyle: TextStyles.body.copyWith(color: Palette.inkSoft),
                          filled: true,
                          fillColor: Palette.paper,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                      label: 'Ajouter un joueur sans téléphone',
                      excludeSemantics: true,
                      child: Material(
                        color: Palette.surfaceHigh,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _addLocal(host),
                          child: const SizedBox(
                            width: 50,
                            height: 50,
                            child: Icon(Icons.add_rounded, color: Palette.text),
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
                const SizedBox(height: 8),
                const Text('Ces joueurs apparaissent dans les cartes mais ne votent pas.', style: TextStyles.small),
              ],
            ),
          ),
          bottomNavigationBar: BottomAction(
            child: PrimaryButton(
              label: canGo ? 'Lancer la partie · ${players.length} joueurs' : 'En attente des joueurs…',
              onPressed: canGo ? () => _start(state) : null,
            ),
          ),
        );
      },
    );
  }

  void _addLocal(HostSession host) {
    final error = host.addLocalPlayer(_local.text);
    setState(() => _error = error);
    if (error == null) _local.clear();
  }
}

class _Status extends StatelessWidget {
  final String label;
  final Color color;

  const _Status({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: TextStyles.label.copyWith(color: color, fontSize: 13)),
      ],
    );
  }
}

class _CodeCard extends StatelessWidget {
  final String code;
  final String? notice;

  const _CodeCard({required this.code, required this.notice});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 12),
      decoration: BoxDecoration(color: Palette.paper, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Code de la partie', style: TextStyles.label.copyWith(color: Palette.inkSoft, fontSize: 13)),
          Row(
            children: [
              Expanded(
                child: Text(
                  code.isEmpty ? '····' : code,
                  style: const TextStyle(
                    fontFamily: Fonts.display,
                    fontWeight: FontWeight.w800,
                    fontSize: 44,
                    letterSpacing: 8,
                    color: Palette.ink,
                  ),
                ),
              ),
              if (code.isNotEmpty)
                TextButton.icon(
                  style: TextButton.styleFrom(minimumSize: const Size(44, 44), foregroundColor: Palette.ink),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: code));
                    if (context.mounted) showSnack(context, 'Code $code copié.');
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: Text('Copier', style: TextStyles.label.copyWith(color: Palette.ink)),
                ),
            ],
          ),
          Text(
            notice ?? 'Les autres ouvrent Chahut, touchent « En ligne » puis « Rejoindre » et tapent ce code.',
            style: TextStyles.small.copyWith(color: Palette.inkSoft),
          ),
        ],
      ),
    );
  }
}

/// Asks before leaving an online game.
Future<bool> confirmLeave(BuildContext context, {required bool host}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Palette.surface,
      title: const Text('Quitter la partie ?', style: TextStyles.section),
      content: Text(
        host ? 'La partie se terminera pour tout le monde.' : 'Tu pourras la rejoindre à nouveau avec le code.',
        style: TextStyles.body,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Rester', style: TextStyles.label),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text('Quitter', style: TextStyles.label.copyWith(color: Palette.accent)),
        ),
      ],
    ),
  );
  return ok == true;
}
