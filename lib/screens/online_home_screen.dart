import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'host_lobby_screen.dart';
import 'online_game_screen.dart';

/// Create an online game or join one with a code.
class OnlineHomeScreen extends StatefulWidget {
  const OnlineHomeScreen({super.key});

  @override
  State<OnlineHomeScreen> createState() => _OnlineHomeScreenState();
}

class _OnlineHomeScreenState extends State<OnlineHomeScreen> {
  late final TextEditingController _name;
  final _code = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_name.text.isEmpty) _name.text = AppScope.of(context).myName;
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  void _create(AppState state) {
    final error = state.hostOnline(_name.text);
    setState(() => _error = error);
    if (error != null) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HostLobbyScreen()),
    );
  }

  void _join(AppState state) {
    final error = state.joinOnline(_code.text, _name.text);
    setState(() => _error = error);
    if (error != null) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const OnlineGameScreen()),
    );
  }

  Future<void> _editServer(AppState state) async {
    final controller = TextEditingController(text: state.serverOverride);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Palette.surface,
        title: const Text('Adresse du serveur', style: TextStyles.section),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.url,
              style: TextStyles.body,
              decoration: InputDecoration(
                hintText: AppState.defaultServer.isEmpty ? 'chahut.mondomaine.fr' : AppState.defaultServer,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Laisse vide pour utiliser le serveur prévu dans l’app.',
              style: TextStyles.small,
            ),
          ],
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
    if (value != null) state.setServer(value);
  }

  InputDecoration _field(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: TextStyles.body.copyWith(color: Palette.inkSoft),
        filled: true,
        fillColor: Palette.paper,
        counterText: '',
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final endpoint = state.serverEndpoint;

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
                const Expanded(child: Text('Jouer en ligne', style: TextStyles.title)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Chacun sur son téléphone : votes, verdicts et réponses secrètes se font en privé.',
              style: TextStyles.body.copyWith(color: Palette.muted, fontSize: 15),
            ),
            const SizedBox(height: 18),
            const Text('Ton prénom', style: TextStyles.label),
            const SizedBox(height: 8),
            TextField(
              controller: _name,
              maxLength: 18,
              textCapitalization: TextCapitalization.words,
              style: TextStyles.body.copyWith(color: Palette.ink),
              decoration: _field('Prénom'),
            ),
            const SizedBox(height: 16),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Créer une partie', style: TextStyles.section.copyWith(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text(
                    'Tu choisis le mode et tu fais avancer les cartes. Les autres rejoignent avec un code.',
                    style: TextStyles.small,
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(label: 'Créer la partie', onPressed: () => _create(state)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Rejoindre une partie', style: TextStyles.section.copyWith(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text('Code de la partie', style: TextStyles.label),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _code,
                    maxLength: 4,
                    textAlign: TextAlign.center,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp('[a-zA-Z]')),
                      TextInputFormatter.withFunction(
                        (oldValue, newValue) => newValue.copyWith(text: newValue.text.toUpperCase()),
                      ),
                    ],
                    style: const TextStyle(
                      fontFamily: Fonts.display,
                      fontWeight: FontWeight.w700,
                      fontSize: 28,
                      letterSpacing: 10,
                      color: Palette.ink,
                    ),
                    decoration: _field('CODE'),
                    onSubmitted: (_) => _join(state),
                  ),
                  const SizedBox(height: 12),
                  GhostButton(label: 'Rejoindre', onPressed: () => _join(state)),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyles.label.copyWith(color: Palette.accent)),
            ],
            const SizedBox(height: 18),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _editServer(state),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: endpoint == null ? Palette.accent : Palette.online,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        endpoint == null
                            ? 'Aucun serveur configuré. Touche pour indiquer son adresse.'
                            : 'Serveur ${endpoint.host}',
                        style: TextStyles.small,
                      ),
                    ),
                    Text('Modifier', style: TextStyles.label.copyWith(color: Palette.accent, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
