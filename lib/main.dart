// lib/main.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'core/theme/vanguard_theme.dart';
import 'servicos/cronometro_background_service.dart';
import 'state/estudos_controller.dart';
import 'telas/tela_base.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    FlutterForegroundTask.initCommunicationPort();
    CronometroBackgroundService.inicializar();
  }

  await estudosController.inicializar();

  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
  }
  runApp(const MeuApp());
}

class MeuApp extends StatelessWidget {
  const MeuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vanguard',
      theme: VanguardTheme.build(),
      home: const TelaBase(),
      debugShowCheckedModeBanner: false,
    );
  }
}
