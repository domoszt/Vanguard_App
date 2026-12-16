// lib/data/repositories/sessao_repository.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../modelos/sessao_estudo.dart';

abstract class SessaoRepository {
  Future<List<SessaoEstudo>> carregarTodas();
  Future<void> salvarTodas(List<SessaoEstudo> sessoes);
  Future<List<SessaoEstudo>> adicionar(SessaoEstudo sessao);
  Future<List<SessaoEstudo>> atualizar(SessaoEstudo sessao);
  Future<List<SessaoEstudo>> removerPorId(String id);
  Future<void> limparTodas();
}

class SharedPreferencesSessaoRepository implements SessaoRepository {
  static const String chaveSessoes = 'sessoes_estudo';

  SharedPreferences? _prefs;

  SharedPreferencesSessaoRepository();

  SharedPreferencesSessaoRepository.comPrefs(this._prefs);

  Future<SharedPreferences> _obterPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  @override
  Future<List<SessaoEstudo>> carregarTodas() async {
    final prefs = await _obterPrefs();
    final brutos = prefs.getStringList(chaveSessoes) ?? const [];
    final resultado = <SessaoEstudo>[];
    bool precisouMigrar = false;

    for (final item in brutos) {
      try {
        final decoded = jsonDecode(item);
        if (decoded is Map<String, dynamic>) {
          if (decoded['id'] == null ||
              (decoded['id'] is String && (decoded['id'] as String).isEmpty)) {
            precisouMigrar = true;
          }
          resultado.add(SessaoEstudo.fromJson(decoded));
        } else {
          precisouMigrar = true;
        }
      } catch (_) {
        // Ignora registro corrompido sem derrubar o app
        precisouMigrar = true;
      }
    }

    if (precisouMigrar) {
      await salvarTodas(resultado);
    }
    return resultado;
  }

  @override
  Future<void> salvarTodas(List<SessaoEstudo> sessoes) async {
    final prefs = await _obterPrefs();
    final serializadas = sessoes.map((s) => jsonEncode(s.toJson())).toList();
    await prefs.setStringList(chaveSessoes, serializadas);
  }

  @override
  Future<List<SessaoEstudo>> adicionar(SessaoEstudo sessao) async {
    final atuais = await carregarTodas();
    final atualizadas = [...atuais, sessao];
    await salvarTodas(atualizadas);
    return atualizadas;
  }

  @override
  Future<List<SessaoEstudo>> atualizar(SessaoEstudo sessao) async {
    final atuais = await carregarTodas();
    final indice = atuais.indexWhere((s) => s.id == sessao.id);
    if (indice == -1) return atuais;
    final atualizadas = [...atuais];
    atualizadas[indice] = sessao;
    await salvarTodas(atualizadas);
    return atualizadas;
  }

  @override
  Future<List<SessaoEstudo>> removerPorId(String id) async {
    final atuais = await carregarTodas();
    final atualizadas = atuais.where((s) => s.id != id).toList();
    await salvarTodas(atualizadas);
    return atualizadas;
  }

  @override
  Future<void> limparTodas() async {
    final prefs = await _obterPrefs();
    await prefs.remove(chaveSessoes);
  }
}
