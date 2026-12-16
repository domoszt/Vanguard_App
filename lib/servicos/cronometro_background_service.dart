// lib/servicos/cronometro_background_service.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils/formatadores.dart';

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

class EstadoModoProvaSalvo {
  final DateTime horaFimAlvo;
  final int tempoTotalSegundos;

  const EstadoModoProvaSalvo({
    required this.horaFimAlvo,
    required this.tempoTotalSegundos,
  });
}

@pragma('vm:entry-point')
void iniciarCallbackCronometro() {
  FlutterForegroundTask.setTaskHandler(_CronometroTaskHandler());
}

class _CronometroTaskHandler extends TaskHandler {
  static const String _btnTogglePause = 'toggle_pause';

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
  Future<void> onNotificationButtonPressed(String id) async {
    if (id != _btnTogglePause) return;

    if (_estaRodando) {
      if (_horaUltimoPlay != null) {
        final delta = DateTime.now().difference(_horaUltimoPlay!).inSeconds;
        if (delta > 0) _segundosAcumulados += delta;
      }
      _horaUltimoPlay = null;
      _estaRodando = false;
    } else {
      _horaUltimoPlay = DateTime.now();
      _estaRodando = true;
    }

    await FlutterForegroundTask.saveData(
      key: 'crono_acumulados',
      value: _segundosAcumulados,
    );
    await FlutterForegroundTask.saveData(
      key: 'crono_rodando',
      value: _estaRodando,
    );
    if (_horaUltimoPlay != null) {
      await FlutterForegroundTask.saveData(
        key: 'crono_play_iso',
        value: _horaUltimoPlay!.toIso8601String(),
      );
    } else {
      await FlutterForegroundTask.removeData(key: 'crono_play_iso');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      CronometroBackgroundService.chaveAcumulados,
      _segundosAcumulados,
    );
    await prefs.setBool(
      CronometroBackgroundService.chaveRodando,
      _estaRodando,
    );
    if (_horaUltimoPlay != null) {
      await prefs.setString(
        CronometroBackgroundService.chaveHoraPlay,
        _horaUltimoPlay!.toIso8601String(),
      );
    } else {
      await prefs.remove(CronometroBackgroundService.chaveHoraPlay);
    }

    _atualizarNotificacao();

    FlutterForegroundTask.sendDataToMain({
      'segundosAcumulados': _segundosAcumulados,
      'horaUltimoPlay': _horaUltimoPlay?.toIso8601String(),
      'estaRodando': _estaRodando,
    });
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
    final textoTempo = Formatadores.relogio(total);
    final titulo = _estaRodando ? 'Vanguard • Em foco' : 'Vanguard • Pausado';
    final subtitulo = _estaRodando
        ? '⏱ $textoTempo  •  Sessão ativa'
        : '⏸ $textoTempo  •  Sessão pausada';

    FlutterForegroundTask.updateService(
      notificationTitle: titulo,
      notificationText: subtitulo,
      notificationIcon: NotificationIcon(
        metaDataName: 'com.vanguard.notification_icon',
        backgroundColor:
            _estaRodando ? const Color(0xFF4DA6FF) : const Color(0xFFFFB74D),
      ),
      notificationButtons: [
        NotificationButton(
          id: _btnTogglePause,
          text: _estaRodando ? 'Pausar' : 'Retomar',
          textColor:
              _estaRodando ? const Color(0xFFFFB74D) : const Color(0xFF81C784),
        ),
      ],
    );
  }
}

class CronometroBackgroundService {
  static const String chaveAcumulados = 'cronometro_segundos_acumulados';
  static const String chaveHoraPlay = 'cronometro_hora_ultimo_play';
  static const String chaveRodando = 'cronometro_esta_rodando';
  static const String _chaveProvaFim = 'modo_prova_hora_fim_alvo';
  static const String _chaveProvaTotal = 'modo_prova_tempo_total';
  static const int _serviceId = 256;

  static bool get _suportaForegroundService =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static String formatarTempo(int segundosTotais) =>
      Formatadores.relogio(segundosTotais);

  static void inicializar() {
    if (!_suportaForegroundService) return;
    try {
      FlutterForegroundTask.init(
        androidNotificationOptions: AndroidNotificationOptions(
          channelId: 'vanguard_cronometro_v2',
          channelName: 'Cronômetro de Estudos',
          channelDescription:
              'Exibe o cronômetro do Vanguard em destaque na barra e na tela de bloqueio.',
          channelImportance: NotificationChannelImportance.DEFAULT,
          priority: NotificationPriority.HIGH,
          visibility: NotificationVisibility.VISIBILITY_PUBLIC,
          enableVibration: false,
          playSound: false,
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
    } catch (_) {}
  }

  static Future<void> solicitarPermissaoNotificacao() async {
    if (!_suportaForegroundService) return;
    try {
      final permissao =
          await FlutterForegroundTask.checkNotificationPermission();
      if (permissao != NotificationPermission.granted) {
        await FlutterForegroundTask.requestNotificationPermission();
      }
    } catch (_) {}
  }

  static Future<void> salvarEstado({
    required int segundosAcumulados,
    required DateTime? horaUltimoPlay,
    required bool estaRodando,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(chaveAcumulados, segundosAcumulados);
    await prefs.setBool(chaveRodando, estaRodando);
    if (horaUltimoPlay != null) {
      await prefs.setString(chaveHoraPlay, horaUltimoPlay.toIso8601String());
    } else {
      await prefs.remove(chaveHoraPlay);
    }

    if (!_suportaForegroundService) return;

    try {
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

      final tempoAtual = Formatadores.relogio(
        estaRodando && horaUltimoPlay != null
            ? segundosAcumulados +
                DateTime.now()
                    .difference(horaUltimoPlay)
                    .inSeconds
                    .clamp(0, 1 << 30)
            : segundosAcumulados,
      );
      final titulo = estaRodando ? 'Vanguard • Em foco' : 'Vanguard • Pausado';
      final texto = estaRodando
          ? '⏱ $tempoAtual  •  Sessão ativa'
          : '⏸ $tempoAtual  •  Sessão pausada';
      final icone = NotificationIcon(
        metaDataName: 'com.vanguard.notification_icon',
        backgroundColor:
            estaRodando ? const Color(0xFF4DA6FF) : const Color(0xFFFFB74D),
      );
      final botoes = [
        NotificationButton(
          id: 'toggle_pause',
          text: estaRodando ? 'Pausar' : 'Retomar',
          textColor:
              estaRodando ? const Color(0xFFFFB74D) : const Color(0xFF81C784),
        ),
      ];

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
          notificationIcon: icone,
          notificationButtons: botoes,
        );
      } else if (estaRodando) {
        await solicitarPermissaoNotificacao();
        await FlutterForegroundTask.startService(
          serviceId: _serviceId,
          serviceTypes: [ForegroundServiceTypes.specialUse],
          notificationTitle: titulo,
          notificationText: texto,
          notificationIcon: icone,
          notificationButtons: botoes,
          callback: iniciarCallbackCronometro,
        );
      }
    } catch (_) {}
  }

  static Future<EstadoCronometroSalvo?> carregarEstado() async {
    final prefs = await SharedPreferences.getInstance();
    final acumulados = prefs.getInt(chaveAcumulados) ?? 0;
    final rodando = prefs.getBool(chaveRodando) ?? false;
    final playIso = prefs.getString(chaveHoraPlay);
    final horaPlay = playIso != null ? DateTime.tryParse(playIso) : null;

    if (!rodando && acumulados <= 0) return null;
    if (rodando && horaPlay == null) {
      if (acumulados > 0) {
        return EstadoCronometroSalvo(
          segundosAcumulados: acumulados,
          horaUltimoPlay: null,
          estaRodando: false,
        );
      }
      return null;
    }

    return EstadoCronometroSalvo(
      segundosAcumulados: acumulados,
      horaUltimoPlay: horaPlay,
      estaRodando: rodando,
    );
  }

  static Future<void> limparEEncerrar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(chaveAcumulados);
    await prefs.remove(chaveHoraPlay);
    await prefs.remove(chaveRodando);

    if (!_suportaForegroundService) return;

    try {
      await FlutterForegroundTask.removeData(key: 'crono_acumulados');
      await FlutterForegroundTask.removeData(key: 'crono_play_iso');
      await FlutterForegroundTask.removeData(key: 'crono_rodando');

      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.stopService();
      }
    } catch (_) {}
  }

  static Future<void> salvarModoProva({
    required DateTime horaFimAlvo,
    required int tempoTotalSegundos,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chaveProvaFim, horaFimAlvo.toIso8601String());
    await prefs.setInt(_chaveProvaTotal, tempoTotalSegundos);
  }

  static Future<EstadoModoProvaSalvo?> carregarModoProva() async {
    final prefs = await SharedPreferences.getInstance();
    final fimIso = prefs.getString(_chaveProvaFim);
    final total = prefs.getInt(_chaveProvaTotal) ?? 0;
    if (fimIso == null || total <= 0) return null;
    final fim = DateTime.tryParse(fimIso);
    if (fim == null) return null;
    return EstadoModoProvaSalvo(horaFimAlvo: fim, tempoTotalSegundos: total);
  }

  static Future<void> limparModoProva() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_chaveProvaFim);
    await prefs.remove(_chaveProvaTotal);
  }
}
