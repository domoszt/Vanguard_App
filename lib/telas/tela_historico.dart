// lib/telas/tela_historico.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/vanguard_theme.dart';
import '../core/utils/formatadores.dart';
import '../domain/calculadores.dart';
import '../modelos/sessao_estudo.dart';
import '../presentation/widgets/campo_autocomplete.dart';
import '../state/estudos_controller.dart';
import '../utilidades/gerador_cores.dart';

class TelaHistorico extends StatefulWidget {
  final VoidCallback aoAdicionarManual;

  const TelaHistorico({super.key, required this.aoAdicionarManual});

  @override
  State<TelaHistorico> createState() => _TelaHistoricoState();
}

class _TelaHistoricoState extends State<TelaHistorico>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  // 0: 7 dias, 1: Mês, 2: Tudo
  int _filtroTempo = 0;
  DateTime _diaSelecionado = Formatadores.zerarHorario(DateTime.now());
  DateTime _mesExibido = DateTime(DateTime.now().year, DateTime.now().month);

  static const List<String> _nomesMeses = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  void _mostrarDetalhes(SessaoEstudo sessao) {
    final corMateria = GeradorCores.obterCor(sessao.materia);
    final temQuestoes = sessao.totalQuestoes != null &&
        sessao.acertos != null &&
        sessao.totalQuestoes! > 0;
    final percentual = temQuestoes
        ? ((sessao.acertos! / sessao.totalQuestoes!) * 100)
            .clamp(0.0, 100.0)
            .toStringAsFixed(1)
        : null;

    showModalBottomSheet(
      context: context,
      backgroundColor: VanguardColors.surface1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VanguardTheme.sheetDragHandle(),
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: corMateria,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    sessao.materia,
                    style: const TextStyle(
                      color: VanguardColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: VanguardColors.textSecondary,
                  ),
                ),
              ],
            ),
            if (sessao.assunto.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                sessao.assunto,
                style: const TextStyle(
                  color: VanguardColors.textSecondary,
                  fontSize: 15,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chipDetalhe(Icons.category_rounded, sessao.tipoEstudo),
                _chipDetalhe(
                  Icons.timer_outlined,
                  Formatadores.duracaoCurta(sessao.duracaoSegundos),
                ),
                _chipDetalhe(
                  Icons.calendar_today_rounded,
                  Formatadores.dataCurta(sessao.data),
                ),
                if (temQuestoes)
                  _chipDetalhe(
                    Icons.check_circle_outline_rounded,
                    '${sessao.acertos}/${sessao.totalQuestoes} ($percentual%)',
                  ),
              ],
            ),
            if (sessao.observacoes.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Observações',
                style: TextStyle(
                  color: VanguardColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: VanguardTheme.cardDecoration(
                  color: VanguardColors.surface0,
                  radius: 12,
                ),
                child: Text(
                  sessao.observacoes,
                  style: const TextStyle(
                    color: VanguardColors.textPrimary,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _chipDetalhe(IconData icon, String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: VanguardTheme.cardDecoration(
        color: VanguardColors.surface0,
        radius: 10,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: VanguardColors.primary),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(
              color: VanguardColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _confirmarExclusao(SessaoEstudo sessao) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Excluir sessão?',
          style: TextStyle(
            color: VanguardColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Deseja remover o registro de "${sessao.materia}"? Essa ação não pode ser desfeita.',
          style: const TextStyle(color: VanguardColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: VanguardColors.textPrimary),
            ),
          ),
          TextButton(
            onPressed: () async {
              await estudosController.removerSessao(sessao.id);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text(
              'Excluir',
              style: TextStyle(
                color: VanguardColors.danger,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _abrirEdicao(SessaoEstudo sessao) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: VanguardColors.surface1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _PainelEditarSessao(sessaoOriginal: sessao),
    );
  }

  Widget _construirSeletorPeriodo() {
    const labels = ['7 dias', 'Mês', 'Tudo'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: VanguardTheme.cardDecoration(radius: 12),
      child: Row(
        children: List.generate(labels.length, (i) {
          final ativo = _filtroTempo == i;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _filtroTempo = i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: ativo ? VanguardColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  labels[i],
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
        }),
      ),
    );
  }

  Widget _construirGraficoBarras(
    List<DateTime> ultimos7Dias,
    Map<DateTime, int> tempoPorDia,
    DateTime hoje,
  ) {
    int maiorTempo = 0;
    for (final d in ultimos7Dias) {
      final t = tempoPorDia[d] ?? 0;
      if (t > maiorTempo) maiorTempo = t;
    }

    if (maiorTempo == 0) {
      return Container(
        key: const ValueKey('barras_vazio'),
        height: 150,
        padding: const EdgeInsets.all(20),
        decoration: VanguardTheme.cardDecoration(),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.bar_chart_rounded,
                color: VanguardColors.textMuted,
                size: 32,
              ),
              SizedBox(height: 8),
              Text(
                'Sem horas registradas nos últimos 7 dias',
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
      key: const ValueKey('barras'),
      height: 190,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
      decoration: VanguardTheme.cardDecoration(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: ultimos7Dias.map((dia) {
          final tempo = tempoPorDia[dia] ?? 0;
          final altura = tempo > 0
              ? ((tempo / maiorTempo) * 96).clamp(8.0, 96.0)
              : 6.0;
          final isSelecionado = dia.isAtSameMomentAs(_diaSelecionado);
          final isHoje = dia.isAtSameMomentAs(hoje);

          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _diaSelecionado = dia),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      tempo > 0 ? Formatadores.duracaoCurta(tempo) : '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: VanguardColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 24,
                      height: altura,
                      decoration: BoxDecoration(
                        color: tempo > 0
                            ? VanguardColors.primary
                            : VanguardColors.surface2,
                        borderRadius: BorderRadius.circular(6),
                        border: isSelecionado
                            ? Border.all(
                                color: VanguardColors.textPrimary,
                                width: 1.8,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      Formatadores.inicialDoDia(dia.weekday),
                      style: TextStyle(
                        color: isSelecionado
                            ? VanguardColors.textPrimary
                            : (isHoje
                                ? VanguardColors.primary
                                : VanguardColors.textMuted),
                        fontSize: 12,
                        fontWeight: (isSelecionado || isHoje)
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _construirHeatmapMes(
    Map<DateTime, int> tempoPorDia,
    DateTime hoje,
  ) {
    final diasNoMes = DateUtils.getDaysInMonth(
      _mesExibido.year,
      _mesExibido.month,
    );
    final primeiroDia = DateTime(_mesExibido.year, _mesExibido.month, 1);
    final espacosVazios = primeiroDia.weekday - 1;

    int maiorNoMes = 0;
    for (int d = 1; d <= diasNoMes; d++) {
      final t = tempoPorDia[DateTime(_mesExibido.year, _mesExibido.month, d)] ??
          0;
      if (t > maiorNoMes) maiorNoMes = t;
    }

    final podeAvancar = _mesExibido.year < hoje.year ||
        (_mesExibido.year == hoje.year && _mesExibido.month < hoje.month);

    return Container(
      key: ValueKey('heatmap_${_mesExibido.year}_${_mesExibido.month}'),
      padding: const EdgeInsets.all(16),
      decoration: VanguardTheme.cardDecoration(),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'Mês anterior',
                onPressed: () {
                  setState(() {
                    _mesExibido =
                        DateTime(_mesExibido.year, _mesExibido.month - 1);
                  });
                },
                icon: const Icon(
                  Icons.chevron_left_rounded,
                  color: VanguardColors.textPrimary,
                ),
              ),
              Text(
                '${_nomesMeses[_mesExibido.month - 1]} ${_mesExibido.year}',
                style: const TextStyle(
                  color: VanguardColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                tooltip: 'Próximo mês',
                onPressed: podeAvancar
                    ? () {
                        setState(() {
                          _mesExibido =
                              DateTime(_mesExibido.year, _mesExibido.month + 1);
                        });
                      }
                    : null,
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: podeAvancar
                      ? VanguardColors.textPrimary
                      : VanguardColors.borderSubtle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: const ['S', 'T', 'Q', 'Q', 'S', 'S', 'D']
                .map((d) => Text(
                      d,
                      style: const TextStyle(
                        color: VanguardColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: espacosVazios + diasNoMes,
            itemBuilder: (context, index) {
              if (index < espacosVazios) return const SizedBox.shrink();
              final diaDoMes = index - espacosVazios + 1;
              final diaAtual =
                  DateTime(_mesExibido.year, _mesExibido.month, diaDoMes);
              final tempo = tempoPorDia[diaAtual] ?? 0;
              final isSelecionado = diaAtual.isAtSameMomentAs(_diaSelecionado);
              final isHoje = diaAtual.isAtSameMomentAs(hoje);

              Color corFundo = VanguardColors.surface0;
              if (tempo > 0 && maiorNoMes > 0) {
                final prop = tempo / maiorNoMes;
                if (prop <= 0.33) {
                  corFundo = VanguardColors.primary.withValues(alpha: 0.3);
                } else if (prop <= 0.66) {
                  corFundo = VanguardColors.primary.withValues(alpha: 0.65);
                } else {
                  corFundo = VanguardColors.primary;
                }
              }

              Border? borda;
              if (isSelecionado) {
                borda = Border.all(color: VanguardColors.textPrimary, width: 2);
              } else if (isHoje) {
                borda = Border.all(color: VanguardColors.primary, width: 1.5);
              }

              return InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => setState(() => _diaSelecionado = diaAtual),
                child: Container(
                  decoration: BoxDecoration(
                    color: corFundo,
                    borderRadius: BorderRadius.circular(6),
                    border: borda,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _construirResumoTudo(List<SessaoEstudo> todas) {
    int totalSegundos = 0;
    for (final s in todas) {
      totalSegundos += s.duracaoSegundos;
    }
    return Container(
      key: const ValueKey('resumo_tudo'),
      padding: const EdgeInsets.all(20),
      decoration: VanguardTheme.cardDecoration(),
      child: Column(
        children: [
          const Icon(
            Icons.military_tech_rounded,
            color: VanguardColors.success,
            size: 42,
          ),
          const SizedBox(height: 10),
          const Text(
            'Resumo Geral',
            style: TextStyle(
              color: VanguardColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tempo Total: ${Formatadores.duracaoCurta(totalSegundos)}',
            style: const TextStyle(
              color: VanguardColors.primary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            Formatadores.plural(
              todas.length,
              'sessão registrada',
              'sessões registradas',
            ),
            style: const TextStyle(
              color: VanguardColors.textSecondary,
              fontSize: 13,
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

        final todas = estudosController.sessoes;
        final hoje = Formatadores.zerarHorario(DateTime.now());
        final ofensiva = CalculadorOfensiva.calcular(todas, referencia: hoje);

        final ultimos7Dias = List<DateTime>.generate(
          7,
          (i) => Formatadores.subtrairDias(hoje, 6 - i),
        );

        final tempoPorDia = <DateTime, int>{};
        for (final s in todas) {
          final d = Formatadores.zerarHorario(s.data);
          tempoPorDia[d] = (tempoPorDia[d] ?? 0) + s.duracaoSegundos;
        }

        final sessoesFiltradas = (_filtroTempo == 2
                ? List<SessaoEstudo>.from(todas)
                : todas
                    .where((s) => Formatadores.zerarHorario(s.data)
                        .isAtSameMomentAs(_diaSelecionado))
                    .toList())
          ..sort((a, b) => b.data.compareTo(a.data));

        final tempoDoDia = tempoPorDia[_diaSelecionado] ?? 0;
        final tituloLista = _filtroTempo == 2
            ? 'Todas as Sessões'
            : (_diaSelecionado.isAtSameMomentAs(hoje)
                ? 'Sessões de Hoje${tempoDoDia > 0 ? ' • ${Formatadores.duracaoCurta(tempoDoDia)}' : ''}'
                : 'Sessões de ${Formatadores.dataCurta(_diaSelecionado)}${tempoDoDia > 0 ? ' • ${Formatadores.duracaoCurta(tempoDoDia)}' : ''}');

        final Widget graficoAtual = switch (_filtroTempo) {
          0 => _construirGraficoBarras(ultimos7Dias, tempoPorDia, hoje),
          1 => _construirHeatmapMes(tempoPorDia, hoje),
          _ => _construirResumoTudo(todas),
        };

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Card de Ofensiva
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      decoration: VanguardTheme.cardDecoration(
                        borderColor: ofensiva > 0
                            ? VanguardColors.warning.withValues(alpha: 0.45)
                            : VanguardColors.borderSubtle,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            color: ofensiva > 0
                                ? VanguardColors.warning
                                : VanguardColors.textMuted,
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Ofensiva: ${Formatadores.plural(ofensiva, 'dia', 'dias')}',
                              style: const TextStyle(
                                color: VanguardColors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Seletor segmentado (7 dias | Mês | Tudo)
                    _construirSeletorPeriodo(),
                    const SizedBox(height: 14),

                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      child: graficoAtual,
                    ),
                    const SizedBox(height: 22),

                    Text(
                      tituloLista,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: VanguardColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (sessoesFiltradas.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: VanguardTheme.cardDecoration(),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.history_toggle_off_rounded,
                          color: VanguardColors.textMuted,
                          size: 36,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Nenhum registro neste período.',
                          style: TextStyle(
                            color: VanguardColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: widget.aoAdicionarManual,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Adicionar sessão manual'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: VanguardColors.primary,
                            side: const BorderSide(
                              color: VanguardColors.primary,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                sliver: SliverList.builder(
                  itemCount: sessoesFiltradas.length,
                  itemBuilder: (context, index) {
                    final sessao = sessoesFiltradas[index];
                    final corMateria = GeradorCores.obterCor(sessao.materia);
                    final temQ = sessao.totalQuestoes != null &&
                        sessao.acertos != null &&
                        sessao.totalQuestoes! > 0;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: VanguardColors.surface1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(
                            color: VanguardColors.borderSubtle,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                        onTap: () => _mostrarDetalhes(sessao),
                        leading: Container(
                          width: 4,
                          height: 44,
                          decoration: BoxDecoration(
                            color: corMateria,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        title: Text(
                          sessao.materia,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: VanguardColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (sessao.assunto.isNotEmpty)
                              Text(
                                sessao.assunto,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: VanguardColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            const SizedBox(height: 2),
                            Text(
                              '${sessao.tipoEstudo} • ${Formatadores.duracaoCurta(sessao.duracaoSegundos)}'
                              '${temQ ? ' • ${sessao.acertos}/${sessao.totalQuestoes} acertos' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: VanguardColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        trailing: PopupMenuButton<String>(
                          icon: const Icon(
                            Icons.more_vert_rounded,
                            color: VanguardColors.textSecondary,
                          ),
                          color: VanguardColors.surface2,
                          onSelected: (acao) {
                            if (acao == 'detalhes') {
                              _mostrarDetalhes(sessao);
                            } else if (acao == 'editar') {
                              _abrirEdicao(sessao);
                            } else if (acao == 'excluir') {
                              _confirmarExclusao(sessao);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'detalhes',
                              child: Text('Ver detalhes'),
                            ),
                            PopupMenuItem(
                              value: 'editar',
                              child: Text('Editar sessão'),
                            ),
                            PopupMenuItem(
                              value: 'excluir',
                              child: Text(
                                'Excluir',
                                style: TextStyle(color: VanguardColors.danger),
                              ),
                            ),
                          ],
                        ),
                      ),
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

class _PainelEditarSessao extends StatefulWidget {
  final SessaoEstudo sessaoOriginal;

  const _PainelEditarSessao({required this.sessaoOriginal});

  @override
  State<_PainelEditarSessao> createState() => _PainelEditarSessaoState();
}

class _PainelEditarSessaoState extends State<_PainelEditarSessao> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _materiaController;
  late final TextEditingController _assuntoController;
  late final TextEditingController _obsController;
  late final TextEditingController _totalQuestoesController;
  late final TextEditingController _acertosController;
  late final TextEditingController _horasController;
  late final TextEditingController _minutosController;

  late DateTime _dataSelecionada;
  String? _tipoSelecionado;
  late final int _horasIniciais;
  late final int _minutosIniciais;

  @override
  void initState() {
    super.initState();
    final s = widget.sessaoOriginal;
    _dataSelecionada = s.data;
    _horasIniciais = s.duracaoSegundos ~/ 3600;
    _minutosIniciais = (s.duracaoSegundos % 3600) ~/ 60;

    _materiaController = TextEditingController(text: s.materia);
    _assuntoController = TextEditingController(text: s.assunto);
    _obsController = TextEditingController(text: s.observacoes);
    _totalQuestoesController = TextEditingController(
      text: s.totalQuestoes?.toString() ?? '',
    );
    _acertosController = TextEditingController(
      text: s.acertos?.toString() ?? '',
    );
    _horasController = TextEditingController(
      text: _horasIniciais > 0 ? _horasIniciais.toString() : '',
    );
    _minutosController = TextEditingController(
      text: _minutosIniciais > 0 ? _minutosIniciais.toString() : '',
    );
    _tipoSelecionado =
        SessaoEstudo.tiposValidos.contains(s.tipoEstudo) ? s.tipoEstudo : null;
  }

  @override
  void dispose() {
    _materiaController.dispose();
    _assuntoController.dispose();
    _obsController.dispose();
    _totalQuestoesController.dispose();
    _acertosController.dispose();
    _horasController.dispose();
    _minutosController.dispose();
    super.dispose();
  }

  Future<void> _salvarAlteracoes() async {
    if (!_formKey.currentState!.validate()) return;

    final h = int.tryParse(_horasController.text.trim()) ?? 0;
    final m = int.tryParse(_minutosController.text.trim()) ?? 0;
    final segundosRestantes = widget.sessaoOriginal.duracaoSegundos % 60;

    // Preserva segundos de sessões < 60s quando horas e minutos não foram alterados (BUG-08)
    final int novaDuracao;
    if (h == _horasIniciais && m == _minutosIniciais) {
      novaDuracao = widget.sessaoOriginal.duracaoSegundos;
    } else if (h == 0 && m == 0) {
      novaDuracao = 0;
    } else {
      novaDuracao = (h * 3600) + (m * 60) + segundosRestantes;
    }

    final exigeQ = SessaoEstudo.exigeQuestoes(_tipoSelecionado);

    final atualizada = widget.sessaoOriginal.copyWith(
      materia: _materiaController.text,
      assunto: _assuntoController.text,
      tipoEstudo: _tipoSelecionado!,
      observacoes: _obsController.text,
      duracaoSegundos: novaDuracao,
      data: _dataSelecionada,
      totalQuestoes:
          exigeQ ? int.tryParse(_totalQuestoesController.text) : null,
      limparTotalQuestoes: !exigeQ,
      acertos: exigeQ ? int.tryParse(_acertosController.text) : null,
      limparAcertos: !exigeQ,
    );

    await estudosController.atualizarSessao(atualizada);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final mostrarQuestoes = SessaoEstudo.exigeQuestoes(_tipoSelecionado);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 24,
        right: 24,
        top: 12,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VanguardTheme.sheetDragHandle(),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Editar Sessão',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: VanguardColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: VanguardColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.calendar_today_rounded,
                  color: VanguardColors.primary,
                ),
                title: const Text(
                  'Data da Sessão',
                  style: TextStyle(
                    color: VanguardColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                subtitle: Text(
                  Formatadores.dataCurta(_dataSelecionada),
                  style: const TextStyle(
                    color: VanguardColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                trailing: const Text(
                  'Alterar',
                  style: TextStyle(
                    color: VanguardColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () async {
                  final escolhida = await showDatePicker(
                    context: context,
                    initialDate: _dataSelecionada,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (escolhida != null) {
                    setState(() {
                      _dataSelecionada = DateTime(
                        escolhida.year,
                        escolhida.month,
                        escolhida.day,
                        _dataSelecionada.hour,
                        _dataSelecionada.minute,
                        _dataSelecionada.second,
                      );
                    });
                  }
                },
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _horasController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(2),
                      ],
                      validator: (_) {
                        final h = int.tryParse(_horasController.text) ?? 0;
                        if (h > 24) return 'Máx. 24h';
                        return null;
                      },
                      decoration: VanguardTheme.inputDecoration(label: 'Horas'),
                      style: const TextStyle(color: VanguardColors.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _minutosController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(2),
                      ],
                      validator: (_) {
                        final m = int.tryParse(_minutosController.text) ?? 0;
                        if (m > 59) return 'Máx. 59m';
                        return null;
                      },
                      decoration:
                          VanguardTheme.inputDecoration(label: 'Minutos'),
                      style: const TextStyle(color: VanguardColors.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              CampoAutocomplete(
                controller: _materiaController,
                opcoes: estudosController.materiasUnicas,
                label: 'Matéria *',
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Obrigatório' : null,
              ),
              const SizedBox(height: 16),

              CampoAutocomplete(
                controller: _assuntoController,
                opcoes: estudosController.assuntosUnicos,
                label: 'Assunto (Opcional)',
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _tipoSelecionado,
                dropdownColor: VanguardColors.surface2,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Obrigatório' : null,
                decoration:
                    VanguardTheme.inputDecoration(label: 'Tipo de estudo *'),
                items: SessaoEstudo.tiposValidos
                    .map((tipo) => DropdownMenuItem<String>(
                          value: tipo,
                          child: Text(
                            tipo,
                            style: const TextStyle(
                              color: VanguardColors.textPrimary,
                            ),
                          ),
                        ))
                    .toList(),
                onChanged: (novoValor) {
                  setState(() {
                    _tipoSelecionado = novoValor;
                    if (!SessaoEstudo.exigeQuestoes(novoValor)) {
                      _totalQuestoesController.clear();
                      _acertosController.clear();
                    }
                  });
                },
              ),

              if (mostrarQuestoes) ...[
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _totalQuestoesController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                        ],
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Obrigatório';
                          }
                          final val = int.tryParse(value);
                          if (val == null || val <= 0) return 'Deve ser > 0';
                          return null;
                        },
                        decoration: VanguardTheme.inputDecoration(
                          label: 'Total Questões *',
                        ),
                        style:
                            const TextStyle(color: VanguardColors.textPrimary),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _acertosController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                        ],
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Obrigatório';
                          }
                          final acertos = int.tryParse(value);
                          final total =
                              int.tryParse(_totalQuestoesController.text);
                          if (acertos == null || acertos < 0) return 'Inválido';
                          if (total != null && acertos > total) {
                            return 'Maior que total';
                          }
                          return null;
                        },
                        decoration:
                            VanguardTheme.inputDecoration(label: 'Acertos *'),
                        style:
                            const TextStyle(color: VanguardColors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 16),
              TextFormField(
                controller: _obsController,
                maxLines: 3,
                decoration: VanguardTheme.inputDecoration(
                  label: 'Observações (Opcional)',
                ),
                style: const TextStyle(color: VanguardColors.textPrimary),
              ),
              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: _salvarAlteracoes,
                style: VanguardTheme.primaryButtonStyle(),
                child: const Text('Salvar Alterações'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
