import 'package:flutter/material.dart';

import 'screens/lobby_screen.dart';
import 'theme/app_theme.dart';

class GuessItApp extends StatelessWidget {
  const GuessItApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GuessIt — Mais perto sem estourar',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const LobbyScreen(),
    );
  }
}
