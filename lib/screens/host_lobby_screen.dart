import 'package:flutter/material.dart';

import '../online/sessions.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'packs_screen.dart';

/// The host waits for the others, shows the code, then picks the packs.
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
                      tooltip: 'Quitter',
                      onPressed: () => _leave(state),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(child: Text('Le salon', style: TextStyles.title)),
                  ],
                ),
                const SizedBox(height: 18),
                _CodeCard(code: host.code, notice: host.notice),
                const SizedBox(height: 20),
                Text(
                  '${players.length} joueur${players.length > 1 ? 's' : ''}',
                  style: TextStyles.section,
                ),
                const SizedBox(height: 10),
                for (final p in players)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
                      decoration: BoxDecoration(
                        color: Palette.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Avatar(
                            name: p.name,
                            color: AppState.avatarColors[players.indexOf(p) % AppState.avatarColors.length],
                            size: 36,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(p.name, style: TextStyles.label.copyWith(fontSize: 15)),
                          ),
                          Text(
                            p.host
                                ? 'Hôte'
                                : !p.phone
                                    ? 'Sans téléphone'
                                    : p.online
                                        ? 'Connecté'
                                        : 'Déconnecté',
                            style: TextStyles.small,
                          ),
                          if (!p.host)
                            IconButton(
                              tooltip: 'Retirer ${p.name}',
                              onPressed: () => host.removePlayer(p.name),
                              icon: const Icon(Icons.close_rounded, size: 18, color: Palette.muted),
                            )
                          else
                            const SizedBox(width: 12),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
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
                    Material(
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
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: TextStyles.label.copyWith(color: Palette.accent)),
                ],
                const SizedBox(height: 8),
                const Text(
                  'Ces joueurs apparaissent dans les cartes mais ne votent pas.',
                  style: TextStyles.small,
                ),
              ],
            ),
          ),
          bottomNavigationBar: BottomAction(
            child: PrimaryButton(
              label: canGo ? 'Choisir les packs' : 'En attente des joueurs…',
              onPressed: canGo
                  ? () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const PacksScreen(flow: true)),
                      )
                  : null,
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

class _CodeCard extends StatelessWidget {
  final String code;
  final String? notice;

  const _CodeCard({required this.code, required this.notice});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Palette.paper,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(color: Color(0x8C000000), blurRadius: 40, offset: Offset(0, 16)),
        ],
      ),
      child: Column(
        children: [
          Text(
            'Code de la partie',
            style: TextStyles.label.copyWith(color: Palette.inkSoft, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Text(
            code.isEmpty ? '····' : code,
            style: const TextStyle(
              fontFamily: Fonts.display,
              fontWeight: FontWeight.w800,
              fontSize: 56,
              letterSpacing: 14,
              color: Palette.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            notice ?? 'Les autres ouvrent Chahut, touchent « Jouer en ligne » puis « Rejoindre » et tapent ce code.',
            textAlign: TextAlign.center,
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
