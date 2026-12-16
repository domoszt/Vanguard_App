// lib/state/estudos_controller.dart
import 'package:flutter/foundation.dart';
import '../core/utils/formatadores.dart';
import '../data/repositories/backup_service.dart';
import '../data/repositories/config_repository.dart';
import '../data/repositories/sessao_repository.dart';
import '../modelos/sessao_estudo.dart';

/// Single Source of Truth em memória para sessões e meta diária.
/// Elimina leituras/parses redundantes de SharedPreferences nas 4 abas.
class EstudosController extends ChangeNotifier {
  final SessaoRepository _sessaoRepository;
  final ConfigRepository _configRepository;

  List<SessaoEstudo> _sessoes = const [];
  int _metaDiariaSegundos = 0;
  bool _carregando = true;
  DateTime _ultimaDataCivil = Formatadores.zerarHorario(DateTime.now());

  EstudosController({
    SessaoRepository? sessaoRepository,
    ConfigRepository? configRepository,
  })  : _sessaoRepository =
            sessaoRepository ?? SharedPreferencesSessaoRepository(),
        _configRepository =
            configRepository ?? SharedPreferencesConfigRepository();

  List<SessaoEstudo> get sessoes => List.unmodifiable(_sessoes);
  int get metaDiariaSegundos => _metaDiariaSegundos;
  bool get carregando => _carregando;

  List<String> get materiasUnicas {
    final mapa = <String, String>{};
    for (final s in _sessoes) {
      final chave = Formatadores.normalizarChave(s.materia);
      if (chave.isNotEmpty) {
        mapa.putIfAbsent(chave, () => s.materia.trim());
      }
    }
    final lista = mapa.values.toList()..sort();
    return lista;
  }

  List<String> get assuntosUnicos {
    final mapa = <String, String>{};
    for (final s in _sessoes) {
      final chave = Formatadores.normalizarChave(s.assunto);
      if (chave.isNotEmpty) {
        mapa.putIfAbsent(chave, () => s.assunto.trim());
      }
    }
    final lista = mapa.values.toList()..sort();
    return lista;
  }

  int segundosEstudadosNoDia([DateTime? referencia]) {
    final alvo = Formatadores.zerarHorario(referencia ?? DateTime.now());
    int total = 0;
    for (final s in _sessoes) {
      if (Formatadores.zerarHorario(s.data).isAtSameMomentAs(alvo)) {
        total += s.duracaoSegundos;
      }
    }
    return total;
  }

  Future<void> inicializar() async {
    _carregando = true;
    notifyListeners();
    final carregadas = await _sessaoRepository.carregarTodas();
    final meta = await _configRepository.carregarMetaDiaria();
    _sessoes = carregadas;
    _metaDiariaSegundos = meta;
    _ultimaDataCivil = Formatadores.zerarHorario(DateTime.now());
    _carregando = false;
    notifyListeners();
  }

  /// Dispara atualização se o relógio virou meia-noite (23:59 -> 00:01).
  void verificarViradaDeDia([DateTime? referencia]) {
    final hoje = Formatadores.zerarHorario(referencia ?? DateTime.now());
    if (!hoje.isAtSameMomentAs(_ultimaDataCivil)) {
      _ultimaDataCivil = hoje;
      notifyListeners();
    }
  }

  Future<void> adicionarSessao(SessaoEstudo sessao) async {
    _sessoes = await _sessaoRepository.adicionar(sessao);
    notifyListeners();
  }

  Future<void> atualizarSessao(SessaoEstudo sessao) async {
    _sessoes = await _sessaoRepository.atualizar(sessao);
    notifyListeners();
  }

  Future<void> removerSessao(String id) async {
    _sessoes = await _sessaoRepository.removerPorId(id);
    notifyListeners();
  }

  Future<void> marcarRevisao(
    String sessaoId,
    int tipo, {
    required bool concluida,
  }) async {
    final indice = _sessoes.indexWhere((s) => s.id == sessaoId);
    if (indice == -1) return;
    final original = _sessoes[indice];
    final atualizada = original.copyWith(
      rev24h: tipo == 1 ? concluida : null,
      rev7d: tipo == 2 ? concluida : null,
      rev30d: tipo == 3 ? concluida : null,
    );
    _sessoes = await _sessaoRepository.atualizar(atualizada);
    notifyListeners();
  }

  Future<void> definirMetaDiaria(int segundos) async {
    final seguros = segundos < 0 ? 0 : segundos;
    await _configRepository.salvarMetaDiaria(seguros);
    _metaDiariaSegundos = seguros;
    notifyListeners();
  }

  String exportarBackupBase64() {
    return BackupService.exportarBase64(
      sessoes: _sessoes,
      metaDiariaSegundos: _metaDiariaSegundos,
    );
  }

  Future<void> restaurarBackup(BackupPayload payload) async {
    await _sessaoRepository.salvarTodas(payload.sessoes);
    _sessoes = List<SessaoEstudo>.from(payload.sessoes);
    if (payload.metaDiariaSegundos != null) {
      await _configRepository.salvarMetaDiaria(payload.metaDiariaSegundos!);
      _metaDiariaSegundos = payload.metaDiariaSegundos!;
    }
    notifyListeners();
  }

  Future<void> apagarTodosOsDados() async {
    await _sessaoRepository.limparTodas();
    await _configRepository.salvarMetaDiaria(0);
    _sessoes = const [];
    _metaDiariaSegundos = 0;
    notifyListeners();
  }
}

/// Instância global da aplicação (pode ser substituída em testes).
final EstudosController estudosController = EstudosController();
