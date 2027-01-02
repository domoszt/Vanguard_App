import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_estudos/data/repositories/mentor_repository.dart';
import 'package:app_estudos/servicos/gemini_mentor_service.dart';

void main() {
  group('MentorRepository', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('preserva historico dentro de 24h e apaga automaticamente apos 24h', () async {
      final repo = MentorRepository();
      final inicio = DateTime(2026, 12, 26, 10, 0);

      await repo.salvarMensagens(
        [
          MensagemMentor(
            isUsuario: true,
            texto: 'Onde estou com dificuldade?',
            timestamp: inicio,
          ),
          MensagemMentor(
            isUsuario: false,
            texto: 'Seu menor índice é em Direito Penal (45%).',
            timestamp: inicio,
          ),
        ],
        agora: inicio,
      );

      // 23h59 depois -> ainda preservado
      final dentro = await repo.carregarMensagens(
        agora: inicio.add(const Duration(hours: 23, minutes: 59)),
      );
      expect(dentro.length, 2);
      expect(dentro.first.texto, 'Onde estou com dificuldade?');

      // 24h00 depois -> expirado e apagado automaticamente
      final expirado = await repo.carregarMensagens(
        agora: inicio.add(const Duration(hours: 24)),
      );
      expect(expirado, isEmpty);
    });

    test('salva, carrega e remove chave da API localmente', () async {
      final repo = MentorRepository();
      expect(await repo.carregarApiKey(), isNull);

      await repo.salvarApiKey('  AIzaTeste123  ');
      expect(await repo.carregarApiKey(), 'AIzaTeste123');

      await repo.removerApiKey();
      expect(await repo.carregarApiKey(), isNull);
    });

    test('salva, deduplica e remove memorias persistentes de longo prazo', () async {
      final repo = MentorRepository();
      await repo.adicionarMemorias([
        'Prefere teoria de manhã',
        'prefere teoria de manhã',
        'Foco em concursos policiais',
      ]);
      var mems = await repo.carregarMemorias();
      expect(mems.length, 2);
      expect(mems.first, 'Prefere teoria de manhã');

      mems = await repo.removerMemoria(0);
      expect(mems, ['Foco em concursos policiais']);
    });
  });

  group('GeminiMentorService', () {
    test('retorna resposta parseada quando API responde 200', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.toString(), contains('gemini-flash-lite-latest:generateContent'));
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['system_instruction'], isNotNull);
        expect(body['tools'], isNull);
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Você estudou mais Matemática este mês (4h 30m).'}
                  ]
                }
              }
            ]
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = GeminiMentorService(client: mockClient);
      final resposta = await service.perguntar(
        apiKey: 'chave-valida',
        dossieEstudos: '=== DOSSIÊ ===\nMatemática: 4h 30m',
        historico: const [],
        perguntaAtual: 'O que eu mais estudei este mês?',
      );

      expect(resposta.texto, 'Você estudou mais Matemática este mês (4h 30m).');
      expect(resposta.novasMemorias, isEmpty);
    });

    test('extrai tags [MEMORIA: ...] sem exibir no texto visivel', () async {
      final mockClient = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text':
                          'Anotado! Vou priorizar questões à noite.\n[MEMORIA: Prefere fazer questões à noite]'
                    }
                  ]
                }
              }
            ]
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = GeminiMentorService(client: mockClient);
      final resposta = await service.perguntar(
        apiKey: 'chave-valida',
        dossieEstudos: 'dossie',
        historico: const [],
        perguntaAtual: 'Eu prefiro fazer questões à noite',
      );

      expect(resposta.texto, 'Anotado! Vou priorizar questões à noite.');
      expect(resposta.novasMemorias, ['Prefere fazer questões à noite']);
    });

    test('descobre modelo disponivel automaticamente quando o padrao retorna 404', () async {
      final mockClient = MockClient((request) async {
        final url = request.url.toString();
        if (url.contains('gemini-flash-lite-latest:generateContent') ||
            url.contains('gemini-flash-latest:generateContent')) {
          return http.Response('{"error":{"code":404}}', 404);
        }
        if (url.contains('/v1beta/models?key=')) {
          return http.Response(
            jsonEncode({
              'models': [
                {
                  'name': 'models/gemini-3.6-flash',
                  'supportedGenerationMethods': ['generateContent'],
                }
              ]
            }),
            200,
          );
        }
        if (url.contains('gemini-3.6-flash:generateContent')) {
          return http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {'text': 'Resposta via auto-descoberta!'}
                    ]
                  }
                }
              ]
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('{}', 500);
      });

      final service = GeminiMentorService(client: mockClient);
      final resposta = await service.perguntar(
        apiKey: 'chave-valida',
        dossieEstudos: 'dossie',
        historico: const [],
        perguntaAtual: 'oi',
      );
      expect(resposta.texto, 'Resposta via auto-descoberta!');
    });

    test('retorna erro amigavel para chave invalida (403) e limite (429)', () async {
      final mock403 = MockClient((_) async => http.Response('{}', 403));
      final service403 = GeminiMentorService(client: mock403);
      expect(
        () => service403.perguntar(
          apiKey: 'errada',
          dossieEstudos: 'dossie',
          historico: const [],
          perguntaAtual: 'oi',
        ),
        throwsA(isA<GeminiMentorException>()),
      );

      final mock429 = MockClient((_) async => http.Response('{}', 429));
      final service429 = GeminiMentorService(client: mock429);
      expect(
        () => service429.perguntar(
          apiKey: 'ok',
          dossieEstudos: 'dossie',
          historico: const [],
          perguntaAtual: 'oi',
        ),
        throwsA(isA<GeminiMentorException>()),
      );
    });
  });
}
