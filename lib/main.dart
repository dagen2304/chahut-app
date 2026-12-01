import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_shell.dart';
import 'state/app_state.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  final state = AppState();
  state.load();
  runApp(ChahutApp(state: state));
}

class ChahutApp extends StatelessWidget {
  final AppState state;

  const ChahutApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: 'Chahut',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const _Boot(),
      ),
    );
  }
}

/// Waits for the packs to load, then shows the app.
class _Boot extends StatelessWidget {
  const _Boot();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (!state.loaded) {
      return const Scaffold(
        body: Center(
          child: Text('Chahut.', style: TextStyles.hero),
        ),
      );
    }
    return const HomeShell();
  }
}
