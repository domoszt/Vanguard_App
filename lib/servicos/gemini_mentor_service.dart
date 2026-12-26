// lib/servicos/gemini_mentor_service.dart
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../data/repositories/mentor_repository.dart';

class GeminiMentorException implements Exception {
  final String mensagem;
  final bool permiteFallbackOffline;

  const GeminiMentorException(
    this.mensagem, {
    this.permiteFallbackOffline = true,
  });

  @override
  String toString() => mensagem;
}

class RespostaMentor {
  final String texto;
  final List<String> novasMemorias;

  const RespostaMentor({
    required this.texto,
    this.novasMemorias = const [],
  });
}

class GeminiMentorService {
  static const String modeloPadrao = 'gemini-flash-lite-latest';

  final http.Client _client;
  String? _modeloResolvido;

  GeminiMentorService({http.Client? client})
      : _client = client ?? http.Client();

  Future<RespostaMentor> perguntar({
    required String apiKey,
    required String dossieEstudos,
    required List<MensagemMentor> historico,
    required String perguntaAtual,
    List<String> memoriasUsuario = const [],
  }) async {
    final chaveLimpa = apiKey.trim();
    if (chaveLimpa.isEmpty) {
      throw const GeminiMentorException(
        'Configure sua chave gratuita da Gemini API no ícone de chave no topo da tela.',
        permiteFallbackOffline: false,
      );
    }

    final blocoMemorias = memoriasUsuario.isEmpty
        ? 'Nenhuma preferência salva ainda.'
        : memoriasUsuario.map((m) => '- $m').join('\n');

    final systemPrompt = '''
Você é o Mentor de Estudos do aplicativo Vanguard.
Sua ÚNICA função é analisar os dados reais de estudo do usuário fornecidos abaixo e responder em português do Brasil (PT-BR) com clareza, objetividade e recomendações práticas.

REGRAS OBRIGATÓRIAS:
1. Baseie-se EXCLUSIVAMENTE nos números e registros presentes no DOSSIÊ DE ESTUDOS abaixo. Nunca invente horas, matérias, assuntos ou taxas de acerto.
2. Se não houver dados suficientes para responder algo, diga isso claramente e sugira qual registro o usuário precisa fazer.
3. Se o usuário pedir algo fora da análise dos seus dados de estudo (ex.: resolver questões de prova, dar aula de matéria, escrever redação, conversar sobre assuntos aleatórios), recuse educadamente lembrando que você atua apenas analisando o desempenho e a rotina dele no Vanguard.
4. Respeite sempre as preferências e padrões salvos na MEMÓRIA DO ESTUDANTE abaixo.

APRENDIZADO CONTÍNUO (MEMÓRIA):
- Se, na mensagem atual, o usuário revelar uma preferência duradoura, objetivo de prova, rotina ou estilo de estudo que valha lembrar nas próximas conversas (ex.: "prefiro estudar teoria de manhã", "meu foco é Polícia Federal", "gosto de respostas bem curtas"), adicione ao FINAL da sua resposta, em linhas separadas, uma tag no formato exato:
[MEMORIA: frase curta e objetiva sobre a preferência]
- Só emita [MEMORIA: ...] quando houver uma preferência/padrão NOVO e relevante (não repita o que já está salvo e não crie memórias sobre perguntas comuns).

ESTILO VISUAL (OBRIGATÓRIO):
- Deixe a resposta extremamente visual, bonita e fácil de escanear no celular (evite blocos longos de texto corrido).
- Use títulos curtos com `### ` e emojis estratégicos (ex.: `### 🎯 Diagnóstico Rápido`, `### ⚠️ Pontos de Atenção`, `### 📊 Destaques`, `### 🚀 O que focar agora`).
- Use listas com `- ` e destaque matérias, tempos e percentuais em **negrito** (ex.: `- **Direito Administrativo:** 48% de acerto (precisa de reforço)`).
- Use emojis com bom gosto para dar clareza visual (🎯 📊 ⚠️ ✅ 🔥 📚 💡 🚀), sem exagerar em um mesmo parágrafo.
- Encerre sempre com uma recomendação prática e direta em 1 ou 2 itens.

=== MEMÓRIA DO ESTUDANTE (PREFERÊNCIAS E PADRÕES) ===
$blocoMemorias

$dossieEstudos
''';

    final recorteHistorico = historico.length > 8
        ? historico.sublist(historico.length - 8)
        : historico;

    final contents = <Map<String, dynamic>>[
      for (final msg in recorteHistorico)
        {
          'role': msg.isUsuario ? 'user' : 'model',
          'parts': [
            {'text': msg.texto}
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': perguntaAtual.trim()}
        ],
      },
    ];

    Map<String, dynamic> montarPayload({required bool desativarThinking}) => {
          'system_instruction': {
            'parts': [
              {'text': systemPrompt}
            ],
          },
          'contents': contents,
          'generationConfig': {
            'temperature': 0.35,
            'maxOutputTokens': 1200,
            if (desativarThinking) 'thinkingConfig': {'thinkingBudget': 0},
          },
        };

    final modeloInicial = _modeloResolvido ?? modeloPadrao;
    http.Response response = await _enviarComFallbackThinking(
      modelo: modeloInicial,
      apiKey: chaveLimpa,
      montarPayload: montarPayload,
    );

    // Auto-descoberta resiliente caso o alias/modelo retorne 404 na conta do usuário
    if (response.statusCode == 404) {
      final descoberto = await _descobrirModeloDisponivel(chaveLimpa);
      if (descoberto != null && descoberto != modeloInicial) {
        _modeloResolvido = descoberto;
        response = await _enviarComFallbackThinking(
          modelo: descoberto,
          apiKey: chaveLimpa,
          montarPayload: montarPayload,
        );
      }
    }

    if (response.statusCode == 401 ||
        response.statusCode == 403 ||
        (response.statusCode == 400 &&
            (response.body.toLowerCase().contains('api_key_invalid') ||
                response.body.toLowerCase().contains('api key not valid')))) {
      throw const GeminiMentorException(
        'Chave da Gemini API inválida ou sem permissão. Verifique sua chave nas configurações do Mentor.',
        permiteFallbackOffline: false,
      );
    }

    if (response.statusCode == 400) {
      final detalhe = _extrairMensagemErroApi(response.body);
      throw GeminiMentorException(
        'Requisição recusada pela Gemini API (HTTP 400)${detalhe != null ? ': $detalhe' : '.'}',
      );
    }

    if (response.statusCode == 429) {
      throw const GeminiMentorException(
        'Limite temporário de uso gratuito da Gemini API atingido. Aguarde alguns instantes e tente novamente.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw GeminiMentorException(
        'Erro ao consultar o Mentor (HTTP ${response.statusCode}). Tente novamente em instantes.',
      );
    }

    final textoBruto = _extrairTextoResposta(response.body);
    return _separarMemorias(textoBruto);
  }

  RespostaMentor _separarMemorias(String textoBruto) {
    final regex = RegExp(r'^\s*\[MEMORIA:\s*(.+?)\]\s*$', multiLine: true);
    final novas = <String>[];
    for (final m in regex.allMatches(textoBruto)) {
      final item = m.group(1)?.trim() ?? '';
      if (item.isNotEmpty) novas.add(item);
    }
    final limpo = textoBruto.replaceAll(regex, '').trim();
    return RespostaMentor(
      texto: limpo.isEmpty ? textoBruto.trim() : limpo,
      novasMemorias: novas,
    );
  }

  Future<http.Response> _enviarComFallbackThinking({
    required String modelo,
    required String apiKey,
    required Map<String, dynamic> Function({required bool desativarThinking})
        montarPayload,
  }) async {
    final resp = await _postGenerateContent(
      modelo: modelo,
      apiKey: apiKey,
      payload: montarPayload(desativarThinking: true),
    );
    final lowerBody = resp.body.toLowerCase();
    final erroChave = lowerBody.contains('api_key_invalid') ||
        lowerBody.contains('api key not valid');
    // Se retornou 400 por parâmetro não suportado (ex.: thinkingConfig), tenta sem ele
    if (resp.statusCode == 400 && !erroChave) {
      return _postGenerateContent(
        modelo: modelo,
        apiKey: apiKey,
        payload: montarPayload(desativarThinking: false),
      );
    }
    return resp;
  }

  String? _extrairMensagemErroApi(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final err = decoded['error'];
        if (err is Map<String, dynamic> && err['message'] is String) {
          return (err['message'] as String).trim();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<http.Response> _postGenerateContent({
    required String modelo,
    required String apiKey,
    required Map<String, dynamic> payload,
  }) async {
    final nomeLimpo = modelo.startsWith('models/')
        ? modelo.substring('models/'.length)
        : modelo;
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$nomeLimpo:generateContent?key=$apiKey',
    );
    try {
      return await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const GeminiMentorException(
        'A IA demorou demais para responder agora.',
      );
    } catch (_) {
      throw const GeminiMentorException(
        'Sem conexão com a internet no momento.',
      );
    }
  }

  Future<String?> _descobrirModeloDisponivel(String apiKey) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models?key=$apiKey',
    );
    try {
      final resp = await _client.get(uri).timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return null;
      final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
      final models = decoded['models'] as List<dynamic>? ?? const [];

      final candidatos = <String>[];
      for (final item in models) {
        if (item is! Map<String, dynamic>) continue;
        final name = item['name']?.toString() ?? '';
        final methods = (item['supportedGenerationMethods'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [];
        final lower = name.toLowerCase();
        if (!methods.contains('generateContent')) continue;
        if (!lower.contains('gemini')) continue;
        if (lower.contains('embedding') ||
            lower.contains('tts') ||
            lower.contains('image') ||
            lower.contains('robotics')) {
          continue;
        }
        candidatos.add(name);
      }

      if (candidatos.isEmpty) return null;

      // Prioriza modelos flash-lite (resposta em 1-3s), depois flash, depois outros
      final flashLite = candidatos.where(
        (m) => m.toLowerCase().contains('flash-lite'),
      );
      if (flashLite.isNotEmpty) return flashLite.last;

      final flash = candidatos.where(
        (m) => m.toLowerCase().contains('flash'),
      );
      if (flash.isNotEmpty) return flash.last;

      return candidatos.last;
    } catch (_) {
      return null;
    }
  }

  String _extrairTextoResposta(String body) {
    try {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final candidates = decoded['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        throw const GeminiMentorException(
          'O Mentor não conseguiu formular uma resposta agora. Tente reformular a pergunta.',
        );
      }
      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      final texto = parts
          ?.map((p) => (p as Map<String, dynamic>)['text']?.toString() ?? '')
          .join()
          .trim();

      if (texto == null || texto.isEmpty) {
        throw const GeminiMentorException(
          'Resposta vazia recebida da IA. Tente novamente.',
        );
      }
      return texto;
    } on GeminiMentorException {
      rethrow;
    } catch (_) {
      throw const GeminiMentorException(
        'Não foi possível ler a resposta da IA. Tente novamente.',
      );
    }
  }
}
