// lib/telas/tela_desempenho.dart
import 'dart:math';
import 'package:flutter/material.dart';
import '../core/theme/vanguard_theme.dart';
import '../core/utils/formatadores.dart';
import '../domain/calculadores.dart';
import '../state/estudos_controller.dart';
import '../utilidades/gerador_cores.dart';

class TelaDesempenho extends StatefulWidget {
  const TelaDesempenho({super.key});

  @override
  State<TelaDesempenho> createState() => _TelaDesempenhoState();
}

class _TelaDesempenhoState extends State<TelaDesempenho>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  PeriodoAnalise _periodo = PeriodoAnalise.seteDias;
  bool _verTempo = false; // false = Questões & Precisão, true = Tempo de Estudo
  bool _verGraficoLinhas = false;
  bool _verAssuntos = false;
  bool _ordemPioresPrimeiro = true;

  Color _corPrecisao(double perc) {
    if (perc < 50) return VanguardColors.danger;
    if (perc < 70) return VanguardColors.warning;
    return VanguardColors.success;
  }

  Widget _construirSeletorPeriodo() {
    const itens = [
      (PeriodoAnalise.seteDias, '7 dias'),
      (PeriodoAnalise.trintaDias, '30 dias'),
      (PeriodoAnalise.tudo, 'Tudo'),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: VanguardTheme.cardDecoration(radius: 12),
      child: Row(
        children: itens.map((entry) {
          final ativo = _periodo == entry.$1;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _periodo = entry.$1),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: ativo ? VanguardColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  entry.$2,
                  style: TextStyle(
                    color: ativo
                        ? VanguardColors.onPrimary
                        : VanguardColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _construirSeletorModo() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: VanguardTheme.cardDecoration(radius: 12),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _verTempo = false),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: !_verTempo ? VanguardColors.surface2 : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Questões & Precisão',
                  style: TextStyle(
                    color: !_verTempo
                        ? VanguardColors.textPrimary
                        : VanguardColors.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _verTempo = true),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _verTempo ? VanguardColors.surface2 : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  'Tempo de Estudo',
                  style: TextStyle(
                    color: _verTempo
                        ? VanguardColors.textPrimary
                        : VanguardColors.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirGraficoQuestoes(ResumoAnalitico resumo) {
    if (resumo.maiorVolumeDiario == 0) {
      return Container(
        height: 150,
        padding: const EdgeInsets.all(20),
        decoration: VanguardTheme.cardDecoration(),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.query_stats_rounded,
                color: VanguardColors.textMuted,
                size: 32,
              ),
              SizedBox(height: 8),
              Text(
                'Resolva questões para ver sua evolução dos últimos 7 dias.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: VanguardColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final hoje = Formatadores.zerarHorario(DateTime.now());
    if (_verGraficoLinhas) {
      return Container(
        height: 210,
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
        decoration: VanguardTheme.cardDecoration(),
        child: CustomPaint(
          painter: _GraficoLinhasPainter(
            dias: resumo.ultimos7Dias,
            questoesPorDia: resumo.questoesPorDia,
            acertosPorDia: resumo.acertosPorDia,
            maiorVolume: resumo.maiorVolumeDiario,
          ),
          child: const SizedBox.expand(),
        ),
      );
    }

    return Container(
      height: 195,
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 14),
      decoration: VanguardTheme.cardDecoration(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: resumo.ultimos7Dias.map((dia) {
          final total = resumo.questoesPorDia[dia] ?? 0;
          final acertos = resumo.acertosPorDia[dia] ?? 0;
          final alturaTotal = total > 0
              ? ((total / resumo.maiorVolumeDiario) * 100).clamp(10.0, 100.0)
              : 6.0;
          final alturaAcertos = total > 0
              ? ((acertos / resumo.maiorVolumeDiario) * 100).clamp(4.0, alturaTotal)
              : 0.0;
          final isHoje = dia.isAtSameMomentAs(hoje);

          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  total > 0 ? '$acertos/$total' : '',
                  style: const TextStyle(
                    color: VanguardColors.textMuted,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 6),
                Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Container(
                      width: 22,
                      height: alturaTotal,
                      decoration: BoxDecoration(
                        color: total > 0
                            ? VanguardColors.primary.withValues(alpha: 0.28)
                            : VanguardColors.surface2,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    if (alturaAcertos > 0)
                      Container(
                        width: 22,
                        height: alturaAcertos,
                        decoration: BoxDecoration(
                          color: VanguardColors.success,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  Formatadores.inicialDoDia(dia.weekday),
                  style: TextStyle(
                    color: isHoje
                        ? VanguardColors.primary
                        : VanguardColors.textMuted,
                    fontSize: 12,
                    fontWeight: isHoje ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _construirResumoQuestoes(ResumoAnalitico resumo) {
    final temQuestoes = resumo.totalQuestoes > 0;
    final corTaxa = temQuestoes
        ? _corPrecisao(resumo.percentualGeral)
        : VanguardColors.textMuted;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: VanguardTheme.cardDecoration(),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Questões',
                  style: TextStyle(
                    color: VanguardColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${resumo.totalQuestoes}',
                  style: const TextStyle(
                    color: VanguardColors.textPrimary,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Acertos',
                  style: TextStyle(
                    color: VanguardColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${resumo.totalAcertos}',
                  style: const TextStyle(
                    color: VanguardColors.success,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'Precisão',
                  style: TextStyle(
                    color: VanguardColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  temQuestoes
                      ? '${resumo.percentualGeral.toStringAsFixed(1)}%'
                      : '—',
                  style: TextStyle(
                    color: corTaxa,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirResumoTempo(ResumoAnalitico resumo) {
    final materias = resumo.materiasPorTempo;
    if (resumo.tempoTotalSegundos <= 0 || materias.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: VanguardTheme.cardDecoration(),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.pie_chart_outline_rounded,
                color: VanguardColors.textMuted,
                size: 36,
              ),
              SizedBox(height: 8),
              Text(
                'Sem horas cronometradas neste período.',
                style: TextStyle(
                  color: VanguardColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: VanguardTheme.cardDecoration(),
      child: Row(
        children: [
          SizedBox(
            width: 128,
            height: 128,
            child: CustomPaint(
              painter: _GraficoPizzaPainter(
                materias: materias,
                tempoTotal: resumo.tempoTotalSegundos,
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tempo Total',
                  style: TextStyle(
                    color: VanguardColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  Formatadores.duracaoCurta(resumo.tempoTotalSegundos),
                  style: const TextStyle(
                    color: VanguardColors.textPrimary,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  Formatadores.plural(
                    materias.length,
                    'matéria estudada',
                    'matérias estudadas',
                  ),
                  style: const TextStyle(
                    color: VanguardColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return ListenableBuilder(
      listenable: estudosController,
      builder: (context, _) {
        if (estudosController.carregando) {
          return const Center(
            child: CircularProgressIndicator(color: VanguardColors.primary),
          );
        }

        final resumo = CalculadorEstatisticas.calcular(
          estudosController.sessoes,
          _periodo,
        );

        final materiasQ = List<DesempenhoMateria>.from(
          resumo.materiasPorQuestoes,
        )..sort((a, b) => _ordemPioresPrimeiro
            ? a.percentualAcerto.compareTo(b.percentualAcerto)
            : b.percentualAcerto.compareTo(a.percentualAcerto));

        final assuntosQ = List<DesempenhoAssunto>.from(
          resumo.assuntosPorQuestoes,
        )..sort((a, b) => _ordemPioresPrimeiro
            ? a.percentualAcerto.compareTo(b.percentualAcerto)
            : b.percentualAcerto.compareTo(a.percentualAcerto));

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _construirSeletorPeriodo(),
                    const SizedBox(height: 10),
                    _construirSeletorModo(),
                    const SizedBox(height: 16),

                    if (_verTempo) ...[
                      _construirResumoTempo(resumo),
                      const SizedBox(height: 20),
                      const Text(
                        'Tempo por Matéria',
                        style: TextStyle(
                          color: VanguardColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ] else ...[
                      _construirResumoQuestoes(resumo),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Evolução (7 dias)',
                            style: TextStyle(
                              color: VanguardColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(value: false, label: Text('Barras')),
                              ButtonSegment(value: true, label: Text('Linhas')),
                            ],
                            selected: {_verGraficoLinhas},
                            onSelectionChanged: (s) =>
                                setState(() => _verGraficoLinhas = s.first),
                            style: ButtonStyle(
                              visualDensity: VisualDensity.compact,
                              backgroundColor: WidgetStateProperty.resolveWith(
                                (states) => states.contains(WidgetState.selected)
                                    ? VanguardColors.primary
                                    : VanguardColors.surface1,
                              ),
                              foregroundColor: WidgetStateProperty.resolveWith(
                                (states) => states.contains(WidgetState.selected)
                                    ? VanguardColors.onPrimary
                                    : VanguardColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _construirGraficoQuestoes(resumo),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration:
                                  VanguardTheme.cardDecoration(radius: 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () =>
                                          setState(() => _verAssuntos = false),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: !_verAssuntos
                                              ? VanguardColors.surface2
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          'Matérias',
                                          style: TextStyle(
                                            color: !_verAssuntos
                                                ? VanguardColors.textPrimary
                                                : VanguardColors.textMuted,
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () =>
                                          setState(() => _verAssuntos = true),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _verAssuntos
                                              ? VanguardColors.surface2
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          'Assuntos',
                                          style: TextStyle(
                                            color: _verAssuntos
                                                ? VanguardColors.textPrimary
                                                : VanguardColors.textMuted,
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: () => setState(
                              () =>
                                  _ordemPioresPrimeiro = !_ordemPioresPrimeiro,
                            ),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              foregroundColor: VanguardColors.primary,
                            ),
                            icon: const Icon(Icons.swap_vert_rounded, size: 18),
                            label: Text(
                              _ordemPioresPrimeiro ? 'Piores 1º' : 'Melhores 1º',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

            if (_verTempo)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                sliver: SliverList.builder(
                  itemCount: resumo.materiasPorTempo.length,
                  itemBuilder: (context, index) {
                    final item = resumo.materiasPorTempo[index];
                    final perc = resumo.tempoTotalSegundos > 0
                        ? (item.tempoSegundos / resumo.tempoTotalSegundos)
                        : 0.0;
                    final cor = GeradorCores.obterCor(item.materia);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: VanguardTheme.cardDecoration(radius: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: cor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  item.materia,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: VanguardColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Text(
                                '${Formatadores.duracaoCurta(item.tempoSegundos)} (${(perc * 100).toStringAsFixed(1)}%)',
                                style: const TextStyle(
                                  color: VanguardColors.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: perc.clamp(0.0, 1.0),
                              minHeight: 6,
                              backgroundColor: VanguardColors.surface0,
                              valueColor: AlwaysStoppedAnimation(cor),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              )
            else if (_verAssuntos ? assuntosQ.isEmpty : materiasQ.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: VanguardTheme.cardDecoration(),
                    child: const Center(
                      child: Text(
                        'Nenhum dado de questões neste período.',
                        style: TextStyle(
                          color: VanguardColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                sliver: SliverList.builder(
                  itemCount: _verAssuntos ? assuntosQ.length : materiasQ.length,
                  itemBuilder: (context, index) {
                    final String titulo;
                    final String materiaCor;
                    final int acertos;
                    final int total;
                    final double perc;

                    if (_verAssuntos) {
                      final a = assuntosQ[index];
                      titulo = a.titulo;
                      materiaCor = a.materiaBase;
                      acertos = a.totalAcertos;
                      total = a.totalQuestoes;
                      perc = a.percentualAcerto;
                    } else {
                      final m = materiasQ[index];
                      titulo = m.materia;
                      materiaCor = m.materia;
                      acertos = m.totalAcertos;
                      total = m.totalQuestoes;
                      perc = m.percentualAcerto;
                    }

                    final corBarra = _corPrecisao(perc);
                    final corMat = GeradorCores.obterCor(materiaCor);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: VanguardTheme.cardDecoration(radius: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: corMat,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  titulo,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: VanguardColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Text(
                                '$acertos/$total (${perc.toStringAsFixed(0)}%)',
                                style: TextStyle(
                                  color: corBarra,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (perc / 100).clamp(0.0, 1.0),
                              minHeight: 6,
                              backgroundColor: VanguardColors.surface0,
                              valueColor: AlwaysStoppedAnimation(corBarra),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _GraficoLinhasPainter extends CustomPainter {
  final List<DateTime> dias;
  final Map<DateTime, int> questoesPorDia;
  final Map<DateTime, int> acertosPorDia;
  final int maiorVolume;

  const _GraficoLinhasPainter({
    required this.dias,
    required this.questoesPorDia,
    required this.acertosPorDia,
    required this.maiorVolume,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (maiorVolume <= 0 || dias.length < 2) return;

    final alturaUtil = size.height - 26;
    final passoX = size.width / (dias.length - 1);

    final paintTotal = Paint()
      ..color = VanguardColors.primary
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final paintAcertos = Paint()
      ..color = VanguardColors.success
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final pathTotal = Path();
    final pathAcertos = Path();

    for (int i = 0; i < dias.length; i++) {
      final x = i * passoX;
      final t = questoesPorDia[dias[i]] ?? 0;
      final a = acertosPorDia[dias[i]] ?? 0;
      final yT = alturaUtil - ((t / maiorVolume) * alturaUtil);
      final yA = alturaUtil - ((a / maiorVolume) * alturaUtil);

      if (i == 0) {
        pathTotal.moveTo(x, yT);
        pathAcertos.moveTo(x, yA);
      } else {
        pathTotal.lineTo(x, yT);
        pathAcertos.lineTo(x, yA);
      }

      canvas.drawCircle(
        Offset(x, yT),
        3.5,
        Paint()..color = VanguardColors.primary,
      );
      canvas.drawCircle(
        Offset(x, yA),
        3.5,
        Paint()..color = VanguardColors.success,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: Formatadores.inicialDoDia(dias[i].weekday),
          style: const TextStyle(color: VanguardColors.textMuted, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, size.height - 16));
    }

    canvas.drawPath(pathTotal, paintTotal);
    canvas.drawPath(pathAcertos, paintAcertos);
  }

  @override
  bool shouldRepaint(covariant _GraficoLinhasPainter oldDelegate) {
    return oldDelegate.maiorVolume != maiorVolume ||
        oldDelegate.questoesPorDia != questoesPorDia ||
        oldDelegate.acertosPorDia != acertosPorDia;
  }
}

class _GraficoPizzaPainter extends CustomPainter {
  final List<DesempenhoMateria> materias;
  final int tempoTotal;

  const _GraficoPizzaPainter({
    required this.materias,
    required this.tempoTotal,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (tempoTotal <= 0 || materias.isEmpty) return;

    final centro = Offset(size.width / 2, size.height / 2);
    final raio = min(size.width, size.height) / 2;
    final retangulo = Rect.fromCircle(center: centro, radius: raio - 8);

    double anguloInicial = -pi / 2;
    for (final m in materias) {
      final varredura = (m.tempoSegundos / tempoTotal) * 2 * pi;
      final paint = Paint()
        ..color = GeradorCores.obterCor(m.materia)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18;
      canvas.drawArc(retangulo, anguloInicial, varredura, false, paint);
      anguloInicial += varredura;
    }
  }

  @override
  bool shouldRepaint(covariant _GraficoPizzaPainter oldDelegate) {
    return oldDelegate.tempoTotal != tempoTotal ||
        oldDelegate.materias.length != materias.length;
  }
}
