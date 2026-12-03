import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'start_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  runApp(const PacmanApp());
}

class PacmanApp extends StatelessWidget {
  const PacmanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pac-Vida',
      theme: ThemeData.dark(),
      home: const StartScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
