import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_estudos/domain/calculadores.dart';
import 'package:app_estudos/modelos/sessao_estudo.dart';
import 'package:app_estudos/state/estudos_controller.dart';

void main() {
  group('CalculadorOfensiva', () {
    test('conta sessao "Sem tempo (So questoes)" (0s) na ofensiva', () {
      final hoje = DateTime(2026, 6, 10, 15, 0);
      final sessoes = [
        SessaoEstudo(
          materia: 'Português',
          assunto: 'Crase',
          tipoEstudo: 'Questões',
          observacoes: '',
          duracaoSegundos: 0,
          data: hoje,
          totalQuestoes: 20,
          acertos: 16,
        ),
        SessaoEstudo(
          materia: 'Matemática',
          assunto: '',
          tipoEstudo: 'Teoria',
          observacoes: '',
          duracaoSegundos: 1800,
          data: DateTime(2026, 6, 9, 10, 0),
        ),
      ];

      expect(CalculadorOfensiva.calcular(sessoes, referencia: hoje), 2);
    });

    test('mantem ofensiva se estudou ontem mas ainda nao hoje', () {
      final hoje = DateTime(2026, 6, 10, 8, 0);
      final sessoes = [
        SessaoEstudo(
          materia: 'A',
          assunto: '',
          tipoEstudo: 'Teoria',
          observacoes: '',
          duracaoSegundos: 1200,
          data: DateTime(2026, 6, 9),
        ),
        SessaoEstudo(
          materia: 'A',
          assunto: '',
          tipoEstudo: 'Teoria',
          observacoes: '',
          duracaoSegundos: 1200,
          data: DateTime(2026, 6, 8),
        ),
      ];

      expect(CalculadorOfensiva.calcular(sessoes, referencia: hoje), 2);
    });
  });

  group('RadarRevisoes', () {
    test('nao empilha 3 cards duplicados da mesma sessao antiga e lista proximas', () {
      final agora = DateTime(2026, 6, 20, 12, 0);
      final sessaoAntiga = SessaoEstudo(
        materia: 'Direito Penal',
        assunto: 'Crimes contra a vida',
        tipoEstudo: 'Teoria',
        observacoes: '',
        duracaoSegundos: 3600,
        data: DateTime(2026, 5, 1, 12, 0),
      );
      final sessaoRecente = SessaoEstudo(
        materia: 'Física',
        assunto: 'Óptica',
        tipoEstudo: 'Teoria',
        observacoes: '',
        duracaoSegundos: 1800,
        data: DateTime(2026, 6, 20, 8, 0),
      );

      final res = RadarRevisoes.calcular(
        [sessaoAntiga, sessaoRecente],
        referencia: agora,
      );

      // Apenas 1 card pendente para a sessao antiga (marco 24h primeiro), nao 3!
      expect(res.pendentes.length, 1);
      expect(res.pendentes.first.tipo, 1);
      expect(res.pendentes.first.sessao.id, sessaoAntiga.id);

      // Sessao recente aparece nas proximas revisoes
      expect(res.proximas.length, 1);
      expect(res.proximas.first.sessao.id, sessaoRecente.id);
    });
  });

  group('CalculadorEstatisticas', () {
    test('normaliza materias case-insensitive, trata 0s e materias com ":"', () {
      final hoje = DateTime(2026, 6, 15, 10, 0);
      final sessoes = [
        SessaoEstudo(
          materia: 'Direito: Penal',
          assunto: 'Dolo',
          tipoEstudo: 'Questões',
          observacoes: '',
          duracaoSegundos: 0,
          data: hoje,
          totalQuestoes: 10,
          acertos: 8,
        ),
        SessaoEstudo(
          materia: 'direito: penal ',
          assunto: 'dolo',
          tipoEstudo: 'Questões',
          observacoes: '',
          duracaoSegundos: 0,
          data: hoje,
          totalQuestoes: 10,
          acertos: 10,
        ),
      ];

      final res = CalculadorEstatisticas.calcular(
        sessoes,
        PeriodoAnalise.tudo,
        referencia: hoje,
      );

      expect(res.tempoTotalSegundos, 0);
      expect(res.totalQuestoes, 20);
      expect(res.totalAcertos, 18);
      expect(res.percentualGeral, 90.0);
      expect(res.materiasPorQuestoes.length, 1);
      expect(res.assuntosPorQuestoes.length, 1);
      expect(res.assuntosPorQuestoes.first.materiaBase, 'Direito: Penal');
    });
  });

  group('EstudosController (BUG-05: sincronizacao Revisoes <-> Historico)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('marcar revisao e editar outra sessao preserva a revisao concluida', () async {
      final controller = EstudosController();
      await controller.inicializar();

      final s1 = SessaoEstudo(
        materia: 'Matemática',
        assunto: 'Logaritmos',
        tipoEstudo: 'Teoria',
        observacoes: '',
        duracaoSegundos: 3600,
        data: DateTime(2026, 5, 1, 10, 0),
      );
      final s2 = SessaoEstudo(
        materia: 'Português',
        assunto: 'Sintaxe',
        tipoEstudo: 'Teoria',
        observacoes: '',
        duracaoSegundos: 1800,
        data: DateTime(2026, 5, 2, 10, 0),
      );

      await controller.adicionarSessao(s1);
      await controller.adicionarSessao(s2);

      await controller.marcarRevisao(s1.id, 1, concluida: true);
      await controller.atualizarSessao(s2.copyWith(assunto: 'Regência'));

      final s1Final = controller.sessoes.firstWhere((s) => s.id == s1.id);
      expect(s1Final.rev24h, isTrue);

      // Desfazer revisao
      await controller.marcarRevisao(s1.id, 1, concluida: false);
      expect(controller.sessoes.firstWhere((s) => s.id == s1.id).rev24h, isFalse);
    });
  });
}
