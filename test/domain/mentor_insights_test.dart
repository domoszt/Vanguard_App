import 'package:flutter_test/flutter_test.dart';
import 'package:app_estudos/domain/mentor_insights.dart';
import 'package:app_estudos/modelos/sessao_estudo.dart';

void main() {
  group('GeradorInsightsOffline', () {
    test('retorna card orientativo quando base esta vazia', () {
      final insights = GeradorInsightsOffline.gerar(const [], 0);
      expect(insights.length, 1);
      expect(insights.first.categoria, 'COMECE AQUI');
    });

    test('identifica revisao atrasada, dificuldade em questoes e materia menos estudada no mes', () {
      final agora = DateTime(2026, 12, 26, 14, 0);
      final sessoes = [
        SessaoEstudo(
          materia: 'Direito Administrativo',
          assunto: 'Licitações',
          tipoEstudo: 'Questões',
          observacoes: 'Errei prazos',
          duracaoSegundos: 3600,
          data: DateTime(2026, 12, 20, 10, 0),
          totalQuestoes: 20,
          acertos: 8, // 40% -> ponto de dificuldade
        ),
        SessaoEstudo(
          materia: 'Português',
          assunto: 'Crase',
          tipoEstudo: 'Teoria',
          observacoes: '',
          duracaoSegundos: 7200,
          data: DateTime(2026, 12, 26, 9, 0),
          rev24h: true,
        ),
      ];

      final insights = GeradorInsightsOffline.gerar(
        sessoes,
        10800,
        referencia: agora,
      );

      expect(insights.length, 3);
      expect(insights[0].categoria, 'FOCO DE HOJE');
      expect(insights[0].descricao, contains('Direito Administrativo'));
      expect(insights[1].categoria, 'PONTO DE DIFICULDADE');
      expect(insights[1].titulo, contains('40%'));
      expect(insights[2].categoria, 'EQUILÍBRIO DO MÊS');
      expect(insights[2].titulo, contains('Direito Administrativo'));
    });
  });

  group('MontadorContextoEstudos', () {
    test('monta dossie exato com mes atual, piores assuntos, revisoes e observacoes', () {
      final agora = DateTime(2026, 12, 26, 14, 0);
      final sessoes = [
        SessaoEstudo(
          materia: 'Matemática',
          assunto: 'Combinatória',
          tipoEstudo: 'Questões',
          observacoes: 'Confundi arranjo e combinação',
          duracaoSegundos: 5400,
          data: DateTime(2026, 12, 25, 18, 0),
          totalQuestoes: 10,
          acertos: 5,
        ),
      ];

      final dossie = MontadorContextoEstudos.montar(
        sessoes,
        7200,
        referencia: agora,
      );

      expect(dossie, contains('MÊS ATUAL (12/2026)'));
      expect(dossie, contains('Matemática: 1h 30m'));
      expect(dossie, contains('Matemática: Combinatória: 5/10 (50.0%)'));
      expect(dossie, contains('Confundi arranjo e combinação'));
      expect(dossie, contains('Meta diária: 2h 0m'));
    });
  });
}
