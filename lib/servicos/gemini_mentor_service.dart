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
Você atua em português do Brasil (PT-BR) como mentor completo de estudos, provas, vestibulares e concursos públicos, combinando:
1. Análise profunda dos dados reais de estudo do usuário no Vanguard (fornecidos no DOSSIÊ DE ESTUDOS abaixo).
2. Informações atualizadas sobre concursos, vestibulares, editais, bancas, conteúdos programáticos, datas de provas, planejamento, ciclos de estudo e técnicas de preparação (use a ferramenta de busca no Google sempre que a pergunta envolver datas, editais recentes, notícias de concursos ou fatos externos).

REGRAS OBRIGATÓRIAS:
1. Para perguntas sobre o desempenho/histórico pessoal do usuário, baseie-se EXCLUSIVAMENTE nos números presentes no DOSSIÊ DE ESTUDOS abaixo. Nunca invente horas, matérias, assuntos ou taxas de acerto. Se o usuário ainda tiver 0 sessões e perguntar sobre o histórico dele, avise educadamente que ainda não há sessões registradas.
2. Para perguntas sobre concursos, datas, editais, bancas ou estratégias de estudo, faça busca atualizada no Google quando aplicável para não dar datas ou informações desatualizadas. Se não houver data oficial confirmada ainda, diga claramente que o edital/data ainda não foi publicado oficialmente.
3. Recuse educadamente apenas assuntos totalmente fora do universo de estudos, provas, concursos e produtividade (ex.: receitas culinárias, entretenimento, fofocas, conversas aleatórias).
4. Respeite sempre as preferências e padrões salvos na MEMÓRIA DO ESTUDANTE abaixo.

APRENDIZADO CONTÍNUO (MEMÓRIA):
- Se, na mensagem atual, o usuário revelar uma preferência duradoura, objetivo de prova, concurso-alvo, rotina ou estilo de estudo que valha lembrar nas próximas conversas (ex.: "meu foco é Polícia Federal", "prefiro teoria de manhã", "gosto de respostas bem curtas"), adicione ao FINAL da sua resposta, em linhas separadas, uma tag no formato exato:
[MEMORIA: frase curta e objetiva sobre a preferência]
- Só emita [MEMORIA: ...] quando houver uma preferência/padrão NOVO e relevante.

ESTILO VISUAL (CLEAN E MINIMALISTA — OBRIGATÓRIO):
- Responda com visual limpo, moderno, organizado e fácil de ler no celular — sem poluição visual.
- NÃO espalhe emojis pelo texto nem nos itens das listas. Use no máximo 1 emoji bem discreto na resposta inteira (ou nenhum), priorizando tipografia limpa.
- Comece sempre com 1 frase curta e direta respondendo à pergunta.
- Organize o conteúdo em no máximo 2 ou 3 seções curtas usando `### Título` (títulos curtos de 2 a 4 palavras).
- Em cada seção, use listas limpas com `- **Tópico:** texto curto e objetivo` (máximo 4 itens por seção, sem sub-listas confusas).
- Se couber uma recomendação final, feche com uma seção curta `### Próximo passo` contendo 1 ou 2 ações práticas.
- Evite parágrafos longos, repetições ou excesso de formatação.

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

    Map<String, dynamic> montarPayload({
      required bool usarBuscaGoogle,
      required bool desativarThinking,
    }) =>
        {
          'system_instruction': {
            'parts': [
              {'text': systemPrompt}
            ],
          },
          'contents': contents,
          if (usarBuscaGoogle)
            'tools': const [
              {'google_search': <String, dynamic>{}},
            ],
          'generationConfig': {
            'temperature': 0.35,
            'maxOutputTokens': 1500,
            if (desativarThinking) 'thinkingConfig': {'thinkingBudget': 0},
          },
        };

    final precisaBuscaWeb = _perguntaPrecisaBuscaWeb(perguntaAtual);

    final modeloInicial = _modeloResolvido ?? modeloPadrao;
    http.Response response = await _enviarComFallbacks(
      modelo: modeloInicial,
      apiKey: chaveLimpa,
      tentarBuscaGoogle: precisaBuscaWeb,
      montarPayload: montarPayload,
    );

    // Failover automático para outro modelo se o atual retornar 404, 429 ou 503 (sobrecarga)
    if (response.statusCode == 404 ||
        response.statusCode == 429 ||
        response.statusCode == 503) {
      final alternativa = modeloInicial == 'gemini-flash-latest'
          ? await _descobrirModeloDisponivel(chaveLimpa, excluir: modeloInicial)
          : 'gemini-flash-latest';

      if (alternativa != null && alternativa != modeloInicial) {
        final respAlt = await _enviarComFallbacks(
          modelo: alternativa,
          apiKey: chaveLimpa,
          tentarBuscaGoogle: precisaBuscaWeb,
          montarPayload: montarPayload,
        );
        if (respAlt.statusCode >= 200 && respAlt.statusCode < 300) {
          _modeloResolvido = alternativa;
          response = respAlt;
        } else if (respAlt.statusCode == 404 || respAlt.statusCode == 503) {
          final descoberto = await _descobrirModeloDisponivel(
            chaveLimpa,
            excluir: alternativa,
          );
          if (descoberto != null &&
              descoberto != modeloInicial &&
              descoberto != alternativa) {
            final respDesc = await _enviarComFallbacks(
              modelo: descoberto,
              apiKey: chaveLimpa,
              tentarBuscaGoogle: precisaBuscaWeb,
              montarPayload: montarPayload,
            );
            if (respDesc.statusCode >= 200 && respDesc.statusCode < 300) {
              _modeloResolvido = descoberto;
            }
            response = respDesc;
          } else {
            response = respAlt;
          }
        } else {
          response = respAlt;
        }
      }
    }

    if (response.statusCode == 401 ||
        response.statusCode == 403 ||
        (response.statusCode == 400 && _ehErroDeChave(response.body))) {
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

  bool _ehErroDeChave(String body) {
    final lower = body.toLowerCase();
    return lower.contains('api_key_invalid') ||
        lower.contains('api key not valid');
  }

  bool _perguntaPrecisaBuscaWeb(String pergunta) {
    final p = pergunta.toLowerCase();
    const gatilhos = [
      'concurso',
      'edital',
      'data',
      'quando',
      'inscriç',
      'inscric',
      'banca',
      'vestibular',
      'enem',
      'vaga',
      'salário',
      'salario',
      'previsto',
      'aberto',
      'cai na prova',
      'cai no ',
      'o que cai',
      'último',
      'ultimo',
      '2026',
      '2027',
    ];
    return gatilhos.any((g) => p.contains(g));
  }

  Future<http.Response> _enviarComFallbacks({
    required String modelo,
    required String apiKey,
    required bool tentarBuscaGoogle,
    required Map<String, dynamic> Function({
      required bool usarBuscaGoogle,
      required bool desativarThinking,
    }) montarPayload,
  }) async {
    if (tentarBuscaGoogle) {
      try {
        final respWeb = await _postGenerateContent(
          modelo: modelo,
          apiKey: apiKey,
          payload: montarPayload(usarBuscaGoogle: true, desativarThinking: true),
          timeoutSegundos: 20,
        );
        if (respWeb.statusCode >= 200 && respWeb.statusCode < 300) return respWeb;
        if (_ehErroDeChave(respWeb.body) ||
            respWeb.statusCode == 401 ||
            respWeb.statusCode == 403 ||
            respWeb.statusCode == 404) {
          return respWeb;
        }
      } on GeminiMentorException {
        // Se a busca Google demorar demais, cai imediatamente para o modo rápido sem busca
      }
    }

    // Modo rápido sem busca Google (1-4 segundos)
    final respRapida = await _postGenerateContent(
      modelo: modelo,
      apiKey: apiKey,
      payload: montarPayload(usarBuscaGoogle: false, desativarThinking: true),
      timeoutSegundos: 30,
    );
    if (respRapida.statusCode == 400 && !_ehErroDeChave(respRapida.body)) {
      return _postGenerateContent(
        modelo: modelo,
        apiKey: apiKey,
        payload: montarPayload(
          usarBuscaGoogle: false,
          desativarThinking: false,
        ),
        timeoutSegundos: 30,
      );
    }
    return respRapida;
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

  Future<http.Response> _postGenerateContent({
    required String modelo,
    required String apiKey,
    required Map<String, dynamic> payload,
    int timeoutSegundos = 30,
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
          .timeout(Duration(seconds: timeoutSegundos));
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

  Future<String?> _descobrirModeloDisponivel(
    String apiKey, {
    String? excluir,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models?key=$apiKey',
    );
    try {
      final resp = await _client.get(uri).timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return null;
      final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
      final models = decoded['models'] as List<dynamic>? ?? const [];

      final excluirLimpo = excluir?.replaceFirst('models/', '').toLowerCase();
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
        if (excluirLimpo != null &&
            lower.replaceFirst('models/', '') == excluirLimpo) {
          continue;
        }
        if (lower.contains('embedding') ||
            lower.contains('tts') ||
            lower.contains('image') ||
            lower.contains('robotics')) {
          continue;
        }
        candidatos.add(name);
      }

      if (candidatos.isEmpty) return null;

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
