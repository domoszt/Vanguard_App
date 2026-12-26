// lib/domain/mentor_insights.dart
import '../core/utils/formatadores.dart';
import '../modelos/sessao_estudo.dart';
import 'calculadores.dart';

enum NivelInsight { info, alerta, sucesso }

class InsightOffline {
  final String categoria;
  final String titulo;
  final String descricao;
  final NivelInsight nivel;

  const InsightOffline({
    required this.categoria,
    required this.titulo,
    required this.descricao,
    required this.nivel,
  });
}

class GeradorInsightsOffline {
  /// Gera até 3 cards de diagnóstico automático 100% offline com base nos dados reais.
  static List<InsightOffline> gerar(
    List<SessaoEstudo> sessoes,
    int metaDiariaSegundos, {
    DateTime? referencia,
  }) {
    final agora = referencia ?? DateTime.now();
    if (sessoes.isEmpty) {
      return const [
        InsightOffline(
          categoria: 'COMECE AQUI',
          titulo: 'Sem registros para analisar ainda',
          descricao:
              'Registre suas primeiras sessões no Foco ou pelo botão + para liberar diagnósticos automáticos e recomendações personalizadas.',
          nivel: NivelInsight.info,
        ),
      ];
    }

    final insights = <InsightOffline>[];
    final hoje = Formatadores.zerarHorario(agora);

    // 1. Prioridade de Hoje (Revisões atrasadas ou Meta Diária)
    final revisoes = RadarRevisoes.calcular(sessoes, referencia: agora);
    int tempoHoje = 0;
    for (final s in sessoes) {
      if (Formatadores.zerarHorario(s.data).isAtSameMomentAs(hoje)) {
        tempoHoje += s.duracaoSegundos;
      }
    }

    if (revisoes.pendentes.isNotEmpty) {
      final maisUrgente = revisoes.pendentes.first;
      final qtd = revisoes.pendentes.length;
      insights.add(InsightOffline(
        categoria: 'FOCO DE HOJE',
        titulo: Formatadores.plural(
          qtd,
          'revisão aguardando você',
          'revisões aguardando você',
        ),
        descricao:
            'Priorize "${maisUrgente.sessao.materia}"${maisUrgente.sessao.assunto.isNotEmpty ? ' (${maisUrgente.sessao.assunto})' : ''} — ${maisUrgente.titulo.toLowerCase()}${maisUrgente.diasAtraso > 0 ? ' atrasada há ${Formatadores.plural(maisUrgente.diasAtraso, 'dia', 'dias')}' : ' para hoje'}.',
        nivel: NivelInsight.alerta,
      ));
    } else if (metaDiariaSegundos > 0) {
      if (tempoHoje >= metaDiariaSegundos) {
        insights.add(InsightOffline(
          categoria: 'META DIÁRIA',
          titulo: 'Meta de hoje concluída!',
          descricao:
              'Você já acumulou ${Formatadores.duracaoCurta(tempoHoje)} hoje (meta: ${Formatadores.duracaoCurta(metaDiariaSegundos)}). Excelente ritmo.',
          nivel: NivelInsight.sucesso,
        ));
      } else {
        final faltam = metaDiariaSegundos - tempoHoje;
        insights.add(InsightOffline(
          categoria: 'FOCO DE HOJE',
          titulo: 'Faltam ${Formatadores.duracaoCurta(faltam)} para sua meta',
          descricao:
              'Hoje você estudou ${Formatadores.duracaoCurta(tempoHoje)} de ${Formatadores.duracaoCurta(metaDiariaSegundos)}. Suas revisões estão em dia.',
          nivel: NivelInsight.info,
        ));
      }
    }

    // 2. Ponto de Atenção em Questões (últimos 30 dias)
    final resumo30d = CalculadorEstatisticas.calcular(
      sessoes,
      PeriodoAnalise.trintaDias,
      referencia: agora,
    );
    if (resumo30d.materiasPorQuestoes.isNotEmpty) {
      final ordenadas = List<DesempenhoMateria>.from(
        resumo30d.materiasPorQuestoes,
      )..sort((a, b) => a.percentualAcerto.compareTo(b.percentualAcerto));
      final pior = ordenadas.first;
      if (pior.percentualAcerto < 70) {
        insights.add(InsightOffline(
          categoria: 'PONTO DE DIFICULDADE',
          titulo:
              '${pior.materia}: ${pior.percentualAcerto.toStringAsFixed(0)}% de acerto',
          descricao:
              'Nos últimos 30 dias foram ${pior.totalAcertos}/${pior.totalQuestoes} acertos. Vale revisar teoria e refazer questões dessa matéria.',
          nivel: NivelInsight.alerta,
        ));
      } else {
        insights.add(InsightOffline(
          categoria: 'DESEMPENHO EM QUESTÕES',
          titulo:
              'Precisão sólida: ${resumo30d.percentualGeral.toStringAsFixed(0)}% nos últimos 30d',
          descricao:
              '${resumo30d.totalAcertos}/${resumo30d.totalQuestoes} acertos no período. Menor índice atual: ${pior.materia} (${pior.percentualAcerto.toStringAsFixed(0)}%).',
          nivel: NivelInsight.sucesso,
        ));
      }
    }

    // 3. Matéria menos estudada no mês atual (quando há 2+ matérias)
    final sessoesMes = sessoes.where(
      (s) => s.data.year == agora.year && s.data.month == agora.month,
    ).toList();
    final resumoMes = CalculadorEstatisticas.calcular(
      sessoesMes,
      PeriodoAnalise.tudo,
      referencia: agora,
    );
    if (resumoMes.materiasPorTempo.length >= 2) {
      final mais = resumoMes.materiasPorTempo.first;
      final menos = resumoMes.materiasPorTempo.last;
      insights.add(InsightOffline(
        categoria: 'EQUILÍBRIO DO MÊS',
        titulo: 'Menos estudada: ${menos.materia}',
        descricao:
            'Neste mês você dedicou ${Formatadores.duracaoCurta(menos.tempoSegundos)} a ${menos.materia}, contra ${Formatadores.duracaoCurta(mais.tempoSegundos)} em ${mais.materia}.',
        nivel: NivelInsight.info,
      ));
    } else if (insights.length < 3) {
      final ofensiva = CalculadorOfensiva.calcular(sessoes, referencia: agora);
      insights.add(InsightOffline(
        categoria: 'CONSTÂNCIA',
        titulo: 'Ofensiva atual: ${Formatadores.plural(ofensiva, 'dia', 'dias')}',
        descricao: ofensiva > 0
            ? 'Mantenha o hábito diário registrando pelo menos uma sessão por dia.'
            : 'Inicie uma sessão hoje para reativar sua ofensiva de estudos.',
        nivel: ofensiva >= 3 ? NivelInsight.sucesso : NivelInsight.info,
      ));
    }

    return insights.take(3).toList();
  }

  /// Gera uma resposta direta 100% offline quando a base está vazia ou a IA na nuvem falha.
  static String gerarResumoFallbackOffline(
    List<SessaoEstudo> sessoes,
    int metaDiariaSegundos, {
    DateTime? referencia,
  }) {
    if (sessoes.isEmpty) {
      return 'Você ainda não tem sessões de estudo registradas no Vanguard.\n\n'
          'Registre sua primeira sessão na aba Foco ou pelo botão + no topo para que eu possa analisar suas horas, matérias, acertos e revisões!';
    }
    final insights = gerar(sessoes, metaDiariaSegundos, referencia: referencia);
    final buf = StringBuffer('Resumo rápido gerado offline pelos seus dados:\n');
    for (final item in insights) {
      buf.writeln('\n• ${item.categoria}: ${item.titulo}\n  ${item.descricao}');
    }
    return buf.toString().trim();
  }
}

class MontadorContextoEstudos {
  /// Constrói um dossiê textual compacto e exato (pré-calculado em Dart)
  /// para enviar como contexto à Gemini API sem desperdiçar tokens.
  static String montar(
    List<SessaoEstudo> sessoes,
    int metaDiariaSegundos, {
    DateTime? referencia,
  }) {
    final agora = referencia ?? DateTime.now();
    final hoje = Formatadores.zerarHorario(agora);
    final buf = StringBuffer();

    buf.writeln('=== DOSSIÊ DE ESTUDOS DO USUÁRIO (VANGUARD) ===');
    buf.writeln('Data atual: ${Formatadores.dataCurta(agora)}');
    buf.writeln('Total de sessões registradas: ${sessoes.length}');

    if (sessoes.isEmpty) {
      buf.writeln('Status: O usuário ainda não registrou nenhuma sessão.');
      return buf.toString();
    }

    int tempoHoje = 0;
    for (final s in sessoes) {
      if (Formatadores.zerarHorario(s.data).isAtSameMomentAs(hoje)) {
        tempoHoje += s.duracaoSegundos;
      }
    }
    final ofensiva = CalculadorOfensiva.calcular(sessoes, referencia: agora);
    buf.writeln('Ofensiva atual: $ofensiva dia(s) consecutivo(s)');
    buf.writeln(
      'Hoje (${Formatadores.dataCurta(hoje)}): ${Formatadores.duracaoCurta(tempoHoje)}'
      '${metaDiariaSegundos > 0 ? ' / Meta diária: ${Formatadores.duracaoCurta(metaDiariaSegundos)}' : ' (sem meta diária configurada)'}',
    );

    // Mês atual
    final sessoesMes = sessoes
        .where((s) => s.data.year == agora.year && s.data.month == agora.month)
        .toList();
    final resumoMes = CalculadorEstatisticas.calcular(
      sessoesMes,
      PeriodoAnalise.tudo,
      referencia: agora,
    );
    buf.writeln();
    buf.writeln(
      '--- MÊS ATUAL (${agora.month.toString().padLeft(2, '0')}/${agora.year}) ---',
    );
    buf.writeln(
      'Sessões: ${sessoesMes.length} | Tempo total: ${Formatadores.duracaoCurta(resumoMes.tempoTotalSegundos)} | Questões: ${resumoMes.totalAcertos}/${resumoMes.totalQuestoes} (${resumoMes.totalQuestoes > 0 ? '${resumoMes.percentualGeral.toStringAsFixed(1)}%' : 'sem questões'})',
    );
    if (resumoMes.materiasPorTempo.isNotEmpty) {
      buf.writeln('Matérias por tempo no mês:');
      for (final m in resumoMes.materiasPorTempo.take(12)) {
        buf.writeln(
          '  - ${m.materia}: ${Formatadores.duracaoCurta(m.tempoSegundos)}'
          '${m.totalQuestoes > 0 ? ' | ${m.totalAcertos}/${m.totalQuestoes} (${m.percentualAcerto.toStringAsFixed(1)}%)' : ''}',
        );
      }
    }

    // Últimos 7 dias e Últimos 30 dias e Geral
    final resumo7d = CalculadorEstatisticas.calcular(
      sessoes,
      PeriodoAnalise.seteDias,
      referencia: agora,
    );
    final resumo30d = CalculadorEstatisticas.calcular(
      sessoes,
      PeriodoAnalise.trintaDias,
      referencia: agora,
    );
    final resumoGeral = CalculadorEstatisticas.calcular(
      sessoes,
      PeriodoAnalise.tudo,
      referencia: agora,
    );

    buf.writeln();
    buf.writeln('--- RESUMOS POR PERÍODO ---');
    buf.writeln(
      'Últimos 7 dias: ${Formatadores.duracaoCurta(resumo7d.tempoTotalSegundos)} | Questões: ${resumo7d.totalAcertos}/${resumo7d.totalQuestoes} (${resumo7d.totalQuestoes > 0 ? '${resumo7d.percentualGeral.toStringAsFixed(1)}%' : 'sem questões'})',
    );
    buf.writeln(
      'Últimos 30 dias: ${Formatadores.duracaoCurta(resumo30d.tempoTotalSegundos)} | Questões: ${resumo30d.totalAcertos}/${resumo30d.totalQuestoes} (${resumo30d.totalQuestoes > 0 ? '${resumo30d.percentualGeral.toStringAsFixed(1)}%' : 'sem questões'})',
    );
    buf.writeln(
      'Geral (todo o histórico): ${Formatadores.duracaoCurta(resumoGeral.tempoTotalSegundos)} | Questões: ${resumoGeral.totalAcertos}/${resumoGeral.totalQuestoes} (${resumoGeral.totalQuestoes > 0 ? '${resumoGeral.percentualGeral.toStringAsFixed(1)}%' : 'sem questões'})',
    );

    // Piores matérias e assuntos em questões (Geral)
    if (resumoGeral.materiasPorQuestoes.isNotEmpty) {
      final pioresMat = List<DesempenhoMateria>.from(
        resumoGeral.materiasPorQuestoes,
      )..sort((a, b) => a.percentualAcerto.compareTo(b.percentualAcerto));
      buf.writeln();
      buf.writeln('--- DESEMPENHO EM QUESTÕES POR MATÉRIA (PIORES 1º) ---');
      for (final m in pioresMat.take(12)) {
        buf.writeln(
          '  - ${m.materia}: ${m.totalAcertos}/${m.totalQuestoes} (${m.percentualAcerto.toStringAsFixed(1)}%)',
        );
      }
    }

    if (resumoGeral.assuntosPorQuestoes.isNotEmpty) {
      final pioresAssuntos = List<DesempenhoAssunto>.from(
        resumoGeral.assuntosPorQuestoes,
      )..sort((a, b) => a.percentualAcerto.compareTo(b.percentualAcerto));
      buf.writeln();
      buf.writeln('--- PIORES ASSUNTOS EM QUESTÕES ---');
      for (final a in pioresAssuntos.take(10)) {
        buf.writeln(
          '  - ${a.titulo}: ${a.totalAcertos}/${a.totalQuestoes} (${a.percentualAcerto.toStringAsFixed(1)}%)',
        );
      }
    }

    // Distribuição por tipo de estudo
    final contagemTipos = <String, int>{};
    final tempoTipos = <String, int>{};
    for (final s in sessoes) {
      contagemTipos[s.tipoEstudo] = (contagemTipos[s.tipoEstudo] ?? 0) + 1;
      tempoTipos[s.tipoEstudo] = (tempoTipos[s.tipoEstudo] ?? 0) + s.duracaoSegundos;
    }
    buf.writeln();
    buf.writeln('--- DISTRIBUIÇÃO POR TIPO DE ESTUDO ---');
    for (final entry in contagemTipos.entries) {
      buf.writeln(
        '  - ${entry.key}: ${entry.value} sessão(ões), ${Formatadores.duracaoCurta(tempoTipos[entry.key] ?? 0)}',
      );
    }

    // Revisões
    final revisoes = RadarRevisoes.calcular(sessoes, referencia: agora);
    buf.writeln();
    buf.writeln(
      '--- REVISÕES (24h/7d/30d): ${revisoes.pendentes.length} pendente(s), ${revisoes.proximas.length} próxima(s) em 7d ---',
    );
    for (final r in revisoes.pendentes.take(10)) {
      buf.writeln(
        '  - [PENDENTE] ${r.sessao.materia}${r.sessao.assunto.isNotEmpty ? ' (${r.sessao.assunto})' : ''} | ${r.titulo} | atraso: ${r.diasAtraso}d',
      );
    }
    for (final p in revisoes.proximas.take(5)) {
      buf.writeln(
        '  - [PRÓXIMA] ${p.sessao.materia}${p.sessao.assunto.isNotEmpty ? ' (${p.sessao.assunto})' : ''} | ${p.titulo} em ${p.diasRestantes}d',
      );
    }

    // Últimas 15 sessões (com observações)
    final recentes = List<SessaoEstudo>.from(sessoes)
      ..sort((a, b) => b.data.compareTo(a.data));
    buf.writeln();
    buf.writeln('--- 15 SESSÕES MAIS RECENTES ---');
    for (final s in recentes.take(15)) {
      final q = (s.totalQuestoes != null && s.totalQuestoes! > 0)
          ? ' | ${s.acertos ?? 0}/${s.totalQuestoes} acertos'
          : '';
      final obs = s.observacoes.isNotEmpty ? ' | Obs: ${s.observacoes}' : '';
      buf.writeln(
        '  - ${Formatadores.dataCurta(s.data)} | ${s.materia}${s.assunto.isNotEmpty ? ' (${s.assunto})' : ''} | ${s.tipoEstudo} | ${Formatadores.duracaoCurta(s.duracaoSegundos)}$q$obs',
      );
    }

    return buf.toString();
  }
}
