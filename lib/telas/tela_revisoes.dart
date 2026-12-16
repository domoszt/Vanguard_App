// lib/telas/tela_revisoes.dart
import 'package:flutter/material.dart';
import '../core/theme/vanguard_theme.dart';
import '../core/utils/formatadores.dart';
import '../domain/calculadores.dart';
import '../state/estudos_controller.dart';
import '../utilidades/gerador_cores.dart';

class TelaRevisoes extends StatefulWidget {
  const TelaRevisoes({super.key});

  @override
  State<TelaRevisoes> createState() => _TelaRevisoesState();
}

class _TelaRevisoesState extends State<TelaRevisoes>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Future<void> _concluirRevisao(ItemRevisao item) async {
    await estudosController.marcarRevisao(
      item.sessao.id,
      item.tipo,
      concluida: true,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${item.titulo} concluída!',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: VanguardColors.onSuccess,
          ),
        ),
        backgroundColor: VanguardColors.success,
        action: SnackBarAction(
          label: 'DESFAZER',
          textColor: VanguardColors.onSuccess,
          onPressed: () {
            estudosController.marcarRevisao(
              item.sessao.id,
              item.tipo,
              concluida: false,
            );
          },
        ),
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

        final resultado = RadarRevisoes.calcular(estudosController.sessoes);
        final pendentes = resultado.pendentes;
        final proximas = resultado.proximas;

        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              sliver: SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: VanguardTheme.cardDecoration(
                    color: pendentes.isEmpty
                        ? VanguardColors.success.withValues(alpha: 0.1)
                        : VanguardColors.warning.withValues(alpha: 0.1),
                    borderColor: pendentes.isEmpty
                        ? VanguardColors.success.withValues(alpha: 0.4)
                        : VanguardColors.warning.withValues(alpha: 0.4),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        pendentes.isEmpty
                            ? Icons.done_all_rounded
                            : Icons.notifications_active_rounded,
                        color: pendentes.isEmpty
                            ? VanguardColors.success
                            : VanguardColors.warning,
                        size: 32,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pendentes.isEmpty
                                  ? 'Tudo em dia!'
                                  : Formatadores.plural(
                                      pendentes.length,
                                      'Revisão Pendente',
                                      'Revisões Pendentes',
                                    ),
                              style: const TextStyle(
                                color: VanguardColors.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              pendentes.isEmpty
                                  ? 'Nenhuma revisão vencida no momento. Continue registrando suas sessões.'
                                  : 'Revise os conteúdos vencidos para fixar a memória de longo prazo.',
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
                ),
              ),
            ),

            if (pendentes.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList.builder(
                  itemCount: pendentes.length,
                  itemBuilder: (context, index) {
                    final item = pendentes[index];
                    final corMateria = GeradorCores.obterCor(
                      item.sessao.materia,
                    );
                    final textoAtraso = item.diasAtraso == 0
                        ? 'Para hoje'
                        : 'Atrasada há ${Formatadores.plural(item.diasAtraso, 'dia', 'dias')}';
                    final corAtraso = item.diasAtraso > 0
                        ? VanguardColors.danger
                        : VanguardColors.warning;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: VanguardTheme.cardDecoration(),
                      child: Row(
                        children: [
                          Container(
                            width: 4,
                            height: 54,
                            decoration: BoxDecoration(
                              color: corMateria,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    _badge(item.titulo, VanguardColors.primary),
                                    _badge(textoAtraso, corAtraso),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  item.sessao.materia,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: VanguardColors.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (item.sessao.assunto.isNotEmpty)
                                  Text(
                                    item.sessao.assunto,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: VanguardColors.textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Marcar como revisado',
                            onPressed: () => _concluirRevisao(item),
                            style: IconButton.styleFrom(
                              backgroundColor: VanguardColors.success,
                              foregroundColor: VanguardColors.onSuccess,
                              minimumSize: const Size(48, 48),
                            ),
                            icon: const Icon(Icons.check_rounded),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

            if (proximas.isNotEmpty) ...[
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(20, 12, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Próximas Revisões (7 dias)',
                    style: TextStyle(
                      color: VanguardColors.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverList.builder(
                  itemCount: proximas.length,
                  itemBuilder: (context, index) {
                    final prox = proximas[index];
                    final corMateria = GeradorCores.obterCor(
                      prox.sessao.materia,
                    );
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: VanguardTheme.cardDecoration(radius: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: corMateria,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  prox.sessao.materia,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: VanguardColors.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (prox.sessao.assunto.isNotEmpty)
                                  Text(
                                    prox.sessao.assunto,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: VanguardColors.textMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Em ${Formatadores.plural(prox.diasRestantes, 'dia', 'dias')}',
                            style: const TextStyle(
                              color: VanguardColors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _badge(String texto, Color cor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: cor,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
