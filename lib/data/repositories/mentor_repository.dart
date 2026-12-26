// lib/data/repositories/mentor_repository.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class MensagemMentor {
  final bool isUsuario;
  final String texto;
  final DateTime timestamp;

  const MensagemMentor({
    required this.isUsuario,
    required this.texto,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'isUsuario': isUsuario,
        'texto': texto,
        'timestamp': timestamp.toIso8601String(),
      };

  factory MensagemMentor.fromJson(Map<String, dynamic> json) {
    final ts = json['timestamp'] is String
        ? DateTime.tryParse(json['timestamp'] as String)
        : null;
    return MensagemMentor(
      isUsuario: json['isUsuario'] == true,
      texto: json['texto'] is String ? json['texto'] as String : '',
      timestamp: ts ?? DateTime.now(),
    );
  }
}

class MentorRepository {
  static const String chaveApiKey = 'mentor_gemini_api_key';
  static const String chaveMensagens = 'mentor_chat_historico';
  static const String chaveAtualizadoEm = 'mentor_chat_atualizado_em';
  static const String chaveMemorias = 'mentor_memorias_usuario';
  static const int limiteMemorias = 20;
  static const Duration validadeHistorico = Duration(hours: 24);

  static const String _envApiKey = String.fromEnvironment('GEMINI_API_KEY');

  SharedPreferences? _prefs;

  MentorRepository();

  MentorRepository.comPrefs(this._prefs);

  Future<SharedPreferences> _obterPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<String?> carregarApiKey() async {
    final prefs = await _obterPrefs();
    final salva = prefs.getString(chaveApiKey)?.trim();
    if (salva != null && salva.isNotEmpty) return salva;
    if (_envApiKey.trim().isNotEmpty) return _envApiKey.trim();
    return null;
  }

  Future<void> salvarApiKey(String apiKey) async {
    final prefs = await _obterPrefs();
    final limpa = apiKey.trim();
    if (limpa.isEmpty) {
      await prefs.remove(chaveApiKey);
    } else {
      await prefs.setString(chaveApiKey, limpa);
    }
  }

  Future<void> removerApiKey() async {
    final prefs = await _obterPrefs();
    await prefs.remove(chaveApiKey);
  }

  /// Carrega o histórico de conversa; apaga automaticamente se passou de 24 horas.
  Future<List<MensagemMentor>> carregarMensagens({DateTime? agora}) async {
    final prefs = await _obterPrefs();
    final atualizadoIso = prefs.getString(chaveAtualizadoEm);
    final brutos = prefs.getStringList(chaveMensagens);

    if (atualizadoIso == null || brutos == null || brutos.isEmpty) {
      return const [];
    }

    final atualizadoEm = DateTime.tryParse(atualizadoIso);
    final ref = agora ?? DateTime.now();
    if (atualizadoEm == null || ref.difference(atualizadoEm) >= validadeHistorico) {
      await limparMensagens();
      return const [];
    }

    final lista = <MensagemMentor>[];
    for (final item in brutos) {
      try {
        final decoded = jsonDecode(item);
        if (decoded is Map<String, dynamic>) {
          final msg = MensagemMentor.fromJson(decoded);
          if (msg.texto.isNotEmpty) lista.add(msg);
        }
      } catch (_) {}
    }
    return lista;
  }

  Future<void> salvarMensagens(
    List<MensagemMentor> mensagens, {
    DateTime? agora,
  }) async {
    final prefs = await _obterPrefs();
    if (mensagens.isEmpty) {
      await limparMensagens();
      return;
    }
    final serializadas = mensagens.map((m) => jsonEncode(m.toJson())).toList();
    await prefs.setStringList(chaveMensagens, serializadas);
    await prefs.setString(
      chaveAtualizadoEm,
      (agora ?? DateTime.now()).toIso8601String(),
    );
  }

  Future<void> limparMensagens() async {
    final prefs = await _obterPrefs();
    await prefs.remove(chaveMensagens);
    await prefs.remove(chaveAtualizadoEm);
  }

  /// Memórias persistentes de longo prazo (sobrevivem à limpeza de 24h do chat).
  Future<List<String>> carregarMemorias() async {
    final prefs = await _obterPrefs();
    final lista = prefs.getStringList(chaveMemorias) ?? const [];
    return lista.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  }

  Future<List<String>> adicionarMemorias(List<String> novas) async {
    final atuais = await carregarMemorias();
    final existentesLower = atuais.map((e) => e.toLowerCase()).toSet();
    final atualizadas = List<String>.from(atuais);

    for (final raw in novas) {
      final limpo = raw.trim();
      if (limpo.isEmpty) continue;
      if (existentesLower.contains(limpo.toLowerCase())) continue;
      existentesLower.add(limpo.toLowerCase());
      atualizadas.add(limpo);
    }

    // Mantém apenas as últimas [limiteMemorias] preferências
    final finais = atualizadas.length > limiteMemorias
        ? atualizadas.sublist(atualizadas.length - limiteMemorias)
        : atualizadas;

    final prefs = await _obterPrefs();
    await prefs.setStringList(chaveMemorias, finais);
    return finais;
  }

  Future<List<String>> removerMemoria(int indice) async {
    final atuais = await carregarMemorias();
    if (indice < 0 || indice >= atuais.length) return atuais;
    final atualizadas = List<String>.from(atuais)..removeAt(indice);
    final prefs = await _obterPrefs();
    await prefs.setStringList(chaveMemorias, atualizadas);
    return atualizadas;
  }

  Future<void> limparMemorias() async {
    final prefs = await _obterPrefs();
    await prefs.remove(chaveMemorias);
  }
}
