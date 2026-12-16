// lib/servicos/cronometro_background_service.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EstadoCronometroSalvo {
  final int segundosAcumulados;
  final DateTime? horaUltimoPlay;
  final bool estaRodando;

  const EstadoCronometroSalvo({
    required this.segundosAcumulados,
    required this.horaUltimoPlay,
    required this.estaRodando,
  });

  int calcularSegundosAtuais() {
    if (!estaRodando || horaUltimoPlay == null) {
      return segundosAcumulados < 0 ? 0 : segundosAcumulados;
    }
    final delta = DateTime.now().difference(horaUltimoPlay!).inSeconds;
    final total = segundosAcumulados + (delta > 0 ? delta : 0);
    return total < 0 ? 0 : total;
  }
}

@pragma('vm:entry-point')
void iniciarCallbackCronometro() {
  FlutterForegroundTask.setTaskHandler(_CronometroTaskHandler());
}

class _CronometroTaskHandler extends TaskHandler {
  int _segundosAcumulados = 0;
  DateTime? _horaUltimoPlay;
  bool _estaRodando = false;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    await _carregarDoArmazenamento();
    _atualizarNotificacao();
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    if (_estaRodando) {
      _atualizarNotificacao();
    }
  }

  @override
  void onReceiveData(Object data) {
    if (data is Map) {
      final acumulados = data['segundosAcumulados'];
      final playIso = data['horaUltimoPlay'];
      final rodando = data['estaRodando'];

      if (acumulados is int) _segundosAcumulados = acumulados;
      if (rodando is bool) _estaRodando = rodando;
      _horaUltimoPlay = playIso is String ? DateTime.tryParse(playIso) : null;
      _atualizarNotificacao();
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}

  Future<void> _carregarDoArmazenamento() async {
    final acumulados =
        await FlutterForegroundTask.getData<int>(key: 'crono_acumulados');
    final playIso =
        await FlutterForegroundTask.getData<String>(key: 'crono_play_iso');
    final rodando =
        await FlutterForegroundTask.getData<bool>(key: 'crono_rodando');

    _segundosAcumulados = acumulados ?? 0;
    _estaRodando = rodando ?? false;
    _horaUltimoPlay = playIso != null ? DateTime.tryParse(playIso) : null;
  }

  void _atualizarNotificacao() {
    int total = _segundosAcumulados;
    if (_estaRodando && _horaUltimoPlay != null) {
      final delta = DateTime.now().difference(_horaUltimoPlay!).inSeconds;
      if (delta > 0) total += delta;
    }
    final textoTempo = CronometroBackgroundService.formatarTempo(total);
    final titulo = _estaRodando ? 'Vanguard • Em foco' : 'Vanguard • Pausado';

    FlutterForegroundTask.updateService(
      notificationTitle: titulo,
      notificationText: '$textoTempo  •  Toque para voltar ao app',
    );
  }
}

class CronometroBackgroundService {
  static const String _chaveAcumulados = 'cronometro_segundos_acumulados';
  static const String _chaveHoraPlay = 'cronometro_hora_ultimo_play';
  static const String _chaveRodando = 'cronometro_esta_rodando';
  static const int _serviceId = 256;

  static bool get _suportaForegroundService =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static String formatarTempo(int segundosTotais) {
    final seguros = segundosTotais < 0 ? 0 : segundosTotais;
    final horas = seguros ~/ 3600;
    final minutos = (seguros % 3600) ~/ 60;
    final segundos = seguros % 60;
    return '${horas.toString().padLeft(2, '0')}:'
        '${minutos.toString().padLeft(2, '0')}:'
        '${segundos.toString().padLeft(2, '0')}';
  }

  static void inicializar() {
    if (!_suportaForegroundService) return;

    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'vanguard_cronometro_channel',
        channelName: 'Cronômetro de Estudos',
        channelDescription:
            'Mantém o cronômetro do Vanguard ativo em segundo plano e na tela de bloqueio.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        visibility: NotificationVisibility.VISIBILITY_PUBLIC,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(1000),
        autoRunOnBoot: false,
        autoRunOnMyPackageReplaced: false,
        allowWakeLock: true,
        allowWifiLock: false,
      ),
    );
  }

  static Future<void> solicitarPermissaoNotificacao() async {
    if (!_suportaForegroundService) return;
    final permissao =
        await FlutterForegroundTask.checkNotificationPermission();
    if (permissao != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }
  }

  static Future<void> salvarEstado({
    required int segundosAcumulados,
    required DateTime? horaUltimoPlay,
    required bool estaRodando,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_chaveAcumulados, segundosAcumulados);
    await prefs.setBool(_chaveRodando, estaRodando);
    if (horaUltimoPlay != null) {
      await prefs.setString(_chaveHoraPlay, horaUltimoPlay.toIso8601String());
    } else {
      await prefs.remove(_chaveHoraPlay);
    }

    if (!_suportaForegroundService) return;

    await FlutterForegroundTask.saveData(
      key: 'crono_acumulados',
      value: segundosAcumulados,
    );
    await FlutterForegroundTask.saveData(
      key: 'crono_rodando',
      value: estaRodando,
    );
    if (horaUltimoPlay != null) {
      await FlutterForegroundTask.saveData(
        key: 'crono_play_iso',
        value: horaUltimoPlay.toIso8601String(),
      );
    } else {
      await FlutterForegroundTask.removeData(key: 'crono_play_iso');
    }

    final tempoAtual = formatarTempo(
      estaRodando && horaUltimoPlay != null
          ? segundosAcumulados +
              DateTime.now().difference(horaUltimoPlay).inSeconds.clamp(0, 1 << 30)
          : segundosAcumulados,
    );
    final titulo = estaRodando ? 'Vanguard • Em foco' : 'Vanguard • Pausado';
    final texto = '$tempoAtual  •  Toque para voltar ao app';

    final rodandoServico = await FlutterForegroundTask.isRunningService;
    if (rodandoServico) {
      FlutterForegroundTask.sendDataToTask({
        'segundosAcumulados': segundosAcumulados,
        'horaUltimoPlay': horaUltimoPlay?.toIso8601String(),
        'estaRodando': estaRodando,
      });
      await FlutterForegroundTask.updateService(
        notificationTitle: titulo,
        notificationText: texto,
      );
    } else if (estaRodando) {
      await solicitarPermissaoNotificacao();
      await FlutterForegroundTask.startService(
        serviceId: _serviceId,
        serviceTypes: [ForegroundServiceTypes.specialUse],
        notificationTitle: titulo,
        notificationText: texto,
        callback: iniciarCallbackCronometro,
      );
    }
  }

  static Future<EstadoCronometroSalvo?> carregarEstado() async {
    final prefs = await SharedPreferences.getInstance();
    final acumulados = prefs.getInt(_chaveAcumulados) ?? 0;
    final rodando = prefs.getBool(_chaveRodando) ?? false;
    final playIso = prefs.getString(_chaveHoraPlay);
    final horaPlay = playIso != null ? DateTime.tryParse(playIso) : null;

    if (!rodando && acumulados <= 0) return null;
    if (rodando && horaPlay == null) return null;

    return EstadoCronometroSalvo(
      segundosAcumulados: acumulados,
      horaUltimoPlay: horaPlay,
      estaRodando: rodando,
    );
  }

  static Future<void> limparEEncerrar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_chaveAcumulados);
    await prefs.remove(_chaveHoraPlay);
    await prefs.remove(_chaveRodando);

    if (!_suportaForegroundService) return;

    await FlutterForegroundTask.removeData(key: 'crono_acumulados');
    await FlutterForegroundTask.removeData(key: 'crono_play_iso');
    await FlutterForegroundTask.removeData(key: 'crono_rodando');

    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
    }
  }
}
