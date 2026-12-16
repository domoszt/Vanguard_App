import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_estudos/modelos/sessao_estudo.dart';
import 'package:app_estudos/data/repositories/sessao_repository.dart';
import 'package:app_estudos/data/repositories/backup_service.dart';

void main() {
  group('SessaoEstudo', () {
    test('gera id unico e faz trim de materia, assunto e observacoes', () {
      final data = DateTime(2026, 5, 10);
      final s1 = SessaoEstudo(
        materia: '  Matemática  ',
        assunto: '  Álgebra ',
        tipoEstudo: 'Teoria',
        observacoes: '  notas  ',
        duracaoSegundos: -10,
        data: data,
      );
      final s2 = SessaoEstudo(
        materia: 'Português',
        assunto: '',
        tipoEstudo: 'Questões',
        observacoes: '',
        duracaoSegundos: 1200,
        data: data,
      );

      expect(s1.id, isNotEmpty);
      expect(s1.id, isNot(equals(s2.id)));
      expect(s1.materia, 'Matemática');
      expect(s1.assunto, 'Álgebra');
      expect(s1.observacoes, 'notas');
      expect(s1.duracaoSegundos, 0);
    });

    test('fromJson e defensivo para registros legados sem id e data invalida', () {
      final s = SessaoEstudo.fromJson({
        'materia': 'Física',
        'assunto': 'Cinemática',
        'tipoEstudo': 'Teoria',
        'duracaoSegundos': 1800,
        'data': 'data-invalida',
      });

      expect(s.id, isNotEmpty);
      expect(s.materia, 'Física');
      expect(s.duracaoSegundos, 1800);
      expect(s.rev24h, isFalse);
    });
  });

  group('SharedPreferencesSessaoRepository', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('BUG-01: duas sessoes manuais com mesma data 00:00:00 nao colidem', () async {
      final repo = SharedPreferencesSessaoRepository();
      final mesmaData = DateTime(2026, 5, 10, 0, 0, 0);

      final s1 = SessaoEstudo(
        materia: 'Matemática',
        assunto: 'Funções',
        tipoEstudo: 'Teoria',
        observacoes: '',
        duracaoSegundos: 3600,
        data: mesmaData,
      );
      final s2 = SessaoEstudo(
        materia: 'Português',
        assunto: 'Crase',
        tipoEstudo: 'Questões',
        observacoes: '',
        duracaoSegundos: 1800,
        data: mesmaData,
        totalQuestoes: 20,
        acertos: 18,
      );

      await repo.adicionar(s1);
      await repo.adicionar(s2);

      // Editar s2 nao afeta s1
      await repo.atualizar(s2.copyWith(assunto: 'Sintaxe'));
      var todas = await repo.carregarTodas();
      expect(todas.length, 2);
      expect(todas.firstWhere((s) => s.id == s1.id).assunto, 'Funções');
      expect(todas.firstWhere((s) => s.id == s2.id).assunto, 'Sintaxe');

      // Remover s2 mantem s1 intacta
      await repo.removerPorId(s2.id);
      todas = await repo.carregarTodas();
      expect(todas.length, 1);
      expect(todas.first.id, s1.id);
      expect(todas.first.materia, 'Matemática');
    });

    test('migra registros legados sem id e ignora itens corrompidos sem crashar', () async {
      final legadoSemId = jsonEncode({
        'materia': 'Direito Constitucional',
        'assunto': 'Art. 5º',
        'tipoEstudo': 'Teoria',
        'observacoes': '',
        'duracaoSegundos': 2400,
        'data': '2026-05-01T10:00:00.000',
      });

      SharedPreferences.setMockInitialValues({
        SharedPreferencesSessaoRepository.chaveSessoes: [
          legadoSemId,
          '{json_quebrado',
          '123',
        ],
      });

      final repo = SharedPreferencesSessaoRepository();
      final sessoes = await repo.carregarTodas();
      expect(sessoes.length, 1);
      expect(sessoes.first.materia, 'Direito Constitucional');
      expect(sessoes.first.id, isNotEmpty);

      // Segunda leitura deve manter exatamente o mesmo id migrado
      final sessoes2 = await repo.carregarTodas();
      expect(sessoes2.first.id, sessoes.first.id);
    });
  });

  group('BackupService', () {
    test('exportar e importar V2 preserva sessoes e metaDiariaSegundos', () {
      final sessao = SessaoEstudo(
        materia: 'História',
        assunto: 'Brasil Império',
        tipoEstudo: 'Teoria e Questões',
        observacoes: 'Resumo pronto',
        duracaoSegundos: 5400,
        data: DateTime(2026, 5, 12, 14, 30),
        totalQuestoes: 30,
        acertos: 27,
        rev24h: true,
      );

      final codigo = BackupService.exportarBase64(
        sessoes: [sessao],
        metaDiariaSegundos: 14400,
      );

      final payload = BackupService.decodificarEValidar(codigo);
      expect(payload.schemaVersion, 2);
      expect(payload.metaDiariaSegundos, 14400);
      expect(payload.sessoes.length, 1);
      expect(payload.sessoes.first.id, sessao.id);
      expect(payload.sessoes.first.materia, 'História');
      expect(payload.sessoes.first.rev24h, isTrue);
    });

    test('importa backup legado V1 (List<String> em Base64)', () {
      final itemV1 = jsonEncode({
        'materia': 'Geografia',
        'assunto': 'Clima',
        'tipoEstudo': 'Teoria',
        'observacoes': '',
        'duracaoSegundos': 1800,
        'data': '2026-04-01T08:00:00.000',
      });
      final base64V1 = base64Encode(utf8.encode(jsonEncode([itemV1])));

      final payload = BackupService.decodificarEValidar(base64V1);
      expect(payload.schemaVersion, 1);
      expect(payload.metaDiariaSegundos, isNull);
      expect(payload.sessoes.length, 1);
      expect(payload.sessoes.first.materia, 'Geografia');
    });

    test('BUG-02: rejeita payloads corrompidos ou arbitrarios sem aceitar lixo', () {
      // Base64 de [1, 2]
      expect(
        () => BackupService.decodificarEValidar('WzEsIDJd'),
        throwsFormatException,
      );
      // Base64 de ["texto"]
      expect(
        () => BackupService.decodificarEValidar('WyJ0ZXh0byJd'),
        throwsFormatException,
      );
      // Base64 invalido
      expect(
        () => BackupService.decodificarEValidar('@@@nao-eh-base64@@@'),
        throwsFormatException,
      );
      // Sessao com data invalida
      final invalido = base64Encode(utf8.encode(jsonEncode([
        jsonEncode({'materia': 'A', 'data': 'invalida'}),
      ])));
      expect(
        () => BackupService.decodificarEValidar(invalido),
        throwsFormatException,
      );
    });
  });
}
