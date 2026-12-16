// lib/domain/calculadores.dart
import '../core/utils/formatadores.dart';
import '../modelos/sessao_estudo.dart';

class CalculadorOfensiva {
  /// Calcula a ofensiva (dias consecutivos com pelo menos 1 sessão registrada,
  /// incluindo sessões "Sem tempo (Só questões)"). Seguro contra DST.
  static int calcular(List<SessaoEstudo> sessoes, {DateTime? referencia}) {
    if (sessoes.isEmpty) return 0;

    final diasAtivos = <DateTime>{};
    for (final s in sessoes) {
      diasAtivos.add(Formatadores.zerarHorario(s.data));
    }

    final hoje = Formatadores.zerarHorario(referencia ?? DateTime.now());
    final ontem = Formatadores.subtrairDias(hoje, 1);

    int offset;
    if (diasAtivos.contains(hoje)) {
      offset = 0;
    } else if (diasAtivos.contains(ontem)) {
      offset = 1;
    } else {
      return 0;
    }

    int ofensiva = 0;
    while (diasAtivos.contains(Formatadores.subtrairDias(hoje, offset))) {
      ofensiva++;
      offset++;
    }
    return ofensiva;
  }
}

class ItemRevisao {
  final SessaoEstudo sessao;
  final int tipo; // 1 = 24h, 2 = 7d, 3 = 30d
  final String titulo;
  final int diasAtraso;

  const ItemRevisao({
    required this.sessao,
    required this.tipo,
    required this.titulo,
    required this.diasAtraso,
  });
}

class ProximaRevisao {
  final SessaoEstudo sessao;
  final int tipo;
  final String titulo;
  final DateTime dataPrevista;
  final int diasRestantes;

  const ProximaRevisao({
    required this.sessao,
    required this.tipo,
    required this.titulo,
    required this.dataPrevista,
    required this.diasRestantes,
  });
}

class ResultadoRevisoes {
  final List<ItemRevisao> pendentes;
  final List<ProximaRevisao> proximas;

  const ResultadoRevisoes({
    required this.pendentes,
    required this.proximas,
  });
}

class RadarRevisoes {
  /// Evita empilhar 3 cards redundantes da mesma sessão:
  /// exibe o próximo marco vencido de cada sessão e lista as próximas revisões (até 7 dias).
  static ResultadoRevisoes calcular(
    List<SessaoEstudo> sessoes, {
    DateTime? referencia,
  }) {
    final agora = referencia ?? DateTime.now();
    final pendentes = <ItemRevisao>[];
    final proximas = <ProximaRevisao>[];

    for (final sessao in sessoes) {
      final diferenca = agora.difference(sessao.data);
      if (diferenca.isNegative) continue;

      if (!sessao.rev24h) {
        if (diferenca.inHours >= 24) {
          final atraso = ((diferenca.inHours - 24) ~/ 24);
          pendentes.add(ItemRevisao(
            sessao: sessao,
            tipo: 1,
            titulo: 'Revisão de 24h',
            diasAtraso: atraso < 0 ? 0 : atraso,
          ));
        } else {
          final prevista = sessao.data.add(const Duration(hours: 24));
          proximas.add(ProximaRevisao(
            sessao: sessao,
            tipo: 1,
            titulo: 'Revisão de 24h',
            dataPrevista: prevista,
            diasRestantes: 1,
          ));
        }
        continue;
      }

      if (!sessao.rev7d) {
        if (diferenca.inDays >= 7) {
          pendentes.add(ItemRevisao(
            sessao: sessao,
            tipo: 2,
            titulo: 'Revisão de 7 dias',
            diasAtraso: diferenca.inDays - 7,
          ));
        } else {
          final faltam = 7 - diferenca.inDays;
          proximas.add(ProximaRevisao(
            sessao: sessao,
            tipo: 2,
            titulo: 'Revisão de 7 dias',
            dataPrevista: sessao.data.add(const Duration(days: 7)),
            diasRestantes: faltam,
          ));
        }
        continue;
      }

      if (!sessao.rev30d) {
        if (diferenca.inDays >= 30) {
          pendentes.add(ItemRevisao(
            sessao: sessao,
            tipo: 3,
            titulo: 'Revisão de 30 dias',
            diasAtraso: diferenca.inDays - 30,
          ));
        } else {
          final faltam = 30 - diferenca.inDays;
          if (faltam <= 7) {
            proximas.add(ProximaRevisao(
              sessao: sessao,
              tipo: 3,
              titulo: 'Revisão de 30 dias',
              dataPrevista: sessao.data.add(const Duration(days: 30)),
              diasRestantes: faltam,
            ));
          }
        }
      }
    }

    pendentes.sort((a, b) => b.diasAtraso.compareTo(a.diasAtraso));
    proximas.sort((a, b) => a.dataPrevista.compareTo(b.dataPrevista));

    return ResultadoRevisoes(pendentes: pendentes, proximas: proximas);
  }
}

enum PeriodoAnalise { seteDias, trintaDias, tudo }

class DesempenhoMateria {
  final String materia;
  final int tempoSegundos;
  final int totalQuestoes;
  final int totalAcertos;

  const DesempenhoMateria({
    required this.materia,
    required this.tempoSegundos,
    required this.totalQuestoes,
    required this.totalAcertos,
  });

  double get percentualAcerto =>
      totalQuestoes > 0 ? (totalAcertos / totalQuestoes) * 100 : 0.0;
}

class DesempenhoAssunto {
  final String materiaBase;
  final String assunto;
  final int totalQuestoes;
  final int totalAcertos;

  const DesempenhoAssunto({
    required this.materiaBase,
    required this.assunto,
    required this.totalQuestoes,
    required this.totalAcertos,
  });

  String get titulo => '$materiaBase: $assunto';
  double get percentualAcerto =>
      totalQuestoes > 0 ? (totalAcertos / totalQuestoes) * 100 : 0.0;
}

class ResumoAnalitico {
  final int tempoTotalSegundos;
  final int totalQuestoes;
  final int totalAcertos;
  final List<DateTime> ultimos7Dias;
  final Map<DateTime, int> questoesPorDia;
  final Map<DateTime, int> acertosPorDia;
  final int maiorVolumeDiario;
  final List<DesempenhoMateria> materiasPorTempo;
  final List<DesempenhoMateria> materiasPorQuestoes;
  final List<DesempenhoAssunto> assuntosPorQuestoes;

  const ResumoAnalitico({
    required this.tempoTotalSegundos,
    required this.totalQuestoes,
    required this.totalAcertos,
    required this.ultimos7Dias,
    required this.questoesPorDia,
    required this.acertosPorDia,
    required this.maiorVolumeDiario,
    required this.materiasPorTempo,
    required this.materiasPorQuestoes,
    required this.assuntosPorQuestoes,
  });

  double get percentualGeral =>
      totalQuestoes > 0 ? (totalAcertos / totalQuestoes) * 100 : 0.0;
}

class CalculadorEstatisticas {
  static ResumoAnalitico calcular(
    List<SessaoEstudo> sessoes,
    PeriodoAnalise periodo, {
    DateTime? referencia,
  }) {
    final hoje = Formatadores.zerarHorario(referencia ?? DateTime.now());
    final DateTime? dataCorte = switch (periodo) {
      PeriodoAnalise.seteDias => Formatadores.subtrairDias(hoje, 6),
      PeriodoAnalise.trintaDias => Formatadores.subtrairDias(hoje, 29),
      PeriodoAnalise.tudo => null,
    };

    final ultimos7Dias = List<DateTime>.generate(
      7,
      (i) => Formatadores.subtrairDias(hoje, 6 - i),
    );
    final questoesPorDia = <DateTime, int>{
      for (final d in ultimos7Dias) d: 0,
    };
    final acertosPorDia = <DateTime, int>{
      for (final d in ultimos7Dias) d: 0,
    };

    int tempoTotal = 0;
    int totalQuestoes = 0;
    int totalAcertos = 0;

    final nomeExibicaoMateria = <String, String>{};
    final tempoPorMateria = <String, int>{};
    final questoesPorMateria = <String, int>{};
    final acertosPorMateria = <String, int>{};

    final nomeExibicaoAssunto = <String, String>{};
    final materiaDoAssunto = <String, String>{};
    final questoesPorAssunto = <String, int>{};
    final acertosPorAssunto = <String, int>{};

    for (final s in sessoes) {
      final diaSessao = Formatadores.zerarHorario(s.data);
      if (dataCorte != null && diaSessao.isBefore(dataCorte)) {
        continue;
      }

      tempoTotal += s.duracaoSegundos;

      final chaveMat = Formatadores.normalizarChave(s.materia);
      if (chaveMat.isNotEmpty) {
        nomeExibicaoMateria.putIfAbsent(chaveMat, () => s.materia.trim());
        tempoPorMateria[chaveMat] =
            (tempoPorMateria[chaveMat] ?? 0) + s.duracaoSegundos;
      }

      final tq = s.totalQuestoes;
      final ac = s.acertos;
      if (tq != null && ac != null && tq > 0 && ac >= 0) {
        final acertosSeguros = ac > tq ? tq : ac;
        totalQuestoes += tq;
        totalAcertos += acertosSeguros;

        if (questoesPorDia.containsKey(diaSessao)) {
          questoesPorDia[diaSessao] = (questoesPorDia[diaSessao] ?? 0) + tq;
          acertosPorDia[diaSessao] =
              (acertosPorDia[diaSessao] ?? 0) + acertosSeguros;
        }

        if (chaveMat.isNotEmpty) {
          questoesPorMateria[chaveMat] =
              (questoesPorMateria[chaveMat] ?? 0) + tq;
          acertosPorMateria[chaveMat] =
              (acertosPorMateria[chaveMat] ?? 0) + acertosSeguros;

          if (s.assunto.trim().isNotEmpty) {
            final chaveAssunto =
                '$chaveMat||${Formatadores.normalizarChave(s.assunto)}';
            nomeExibicaoAssunto.putIfAbsent(
                chaveAssunto, () => s.assunto.trim());
            materiaDoAssunto.putIfAbsent(
                chaveAssunto, () => nomeExibicaoMateria[chaveMat]!);
            questoesPorAssunto[chaveAssunto] =
                (questoesPorAssunto[chaveAssunto] ?? 0) + tq;
            acertosPorAssunto[chaveAssunto] =
                (acertosPorAssunto[chaveAssunto] ?? 0) + acertosSeguros;
          }
        }
      }
    }

    int maiorVolume = 0;
    for (final v in questoesPorDia.values) {
      if (v > maiorVolume) maiorVolume = v;
    }

    final todasChavesMat = <String>{
      ...tempoPorMateria.keys,
      ...questoesPorMateria.keys,
    };

    final listaMaterias = todasChavesMat
        .map((k) => DesempenhoMateria(
              materia: nomeExibicaoMateria[k] ?? k,
              tempoSegundos: tempoPorMateria[k] ?? 0,
              totalQuestoes: questoesPorMateria[k] ?? 0,
              totalAcertos: acertosPorMateria[k] ?? 0,
            ))
        .toList();

    final materiasPorTempo = listaMaterias
        .where((m) => m.tempoSegundos > 0)
        .toList()
      ..sort((a, b) => b.tempoSegundos.compareTo(a.tempoSegundos));

    final materiasPorQuestoes = listaMaterias
        .where((m) => m.totalQuestoes > 0)
        .toList();

    final assuntosPorQuestoes = questoesPorAssunto.keys
        .map((k) => DesempenhoAssunto(
              materiaBase: materiaDoAssunto[k] ?? '',
              assunto: nomeExibicaoAssunto[k] ?? '',
              totalQuestoes: questoesPorAssunto[k] ?? 0,
              totalAcertos: acertosPorAssunto[k] ?? 0,
            ))
        .toList();

    return ResumoAnalitico(
      tempoTotalSegundos: tempoTotal,
      totalQuestoes: totalQuestoes,
      totalAcertos: totalAcertos,
      ultimos7Dias: ultimos7Dias,
      questoesPorDia: questoesPorDia,
      acertosPorDia: acertosPorDia,
      maiorVolumeDiario: maiorVolume,
      materiasPorTempo: materiasPorTempo,
      materiasPorQuestoes: materiasPorQuestoes,
      assuntosPorQuestoes: assuntosPorQuestoes,
    );
  }
}
