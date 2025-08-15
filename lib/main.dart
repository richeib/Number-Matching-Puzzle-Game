import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:number_match_game/game/bloc/game_event.dart';
import 'game/bloc/game_bloc.dart';
import 'game/models/level_config.dart';
import 'game/ui/screens/game_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Number Match (BLoC)',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: BlocProvider(
        create: (_) =>
            GameBloc(initialLevel: LevelConfig.level1())..add(GameStarted()),
        child: const GamePage(),
      ),
    );
  }
}
