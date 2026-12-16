// lib/telas/tela_cronometro.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import '../core/theme/vanguard_theme.dart';
import '../core/utils/formatadores.dart';
import '../modelos/sessao_estudo.dart';
import '../presentation/widgets/campo_autocomplete.dart';
import '../servicos/cronometro_background_service.dart';
import '../state/estudos_controller.dart';

class TelaCronometro extends StatefulWidget {
  final VoidCallback aoEditarMeta;

  const TelaCronometro({super.key, required this.aoEditarMeta});

  @override
  State<TelaCronometro> createState() => _TelaCronometroState();
}

class _TelaCronometroState extends State<TelaCronometro>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  @override
  bool get wantKeepAlive => true;

  Timer? _timer;
  int _segundosAcumulados = 0;
  DateTime? _horaUltimoPlay;
  bool _estaRodando = false;
  bool _sessaoIniciada = false;

  /// Isola os ticks de 1 segundo para evitar reconstruir a tela inteira.
  final ValueNotifier<int> _segundosExibicao = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!kIsWeb) {
      FlutterForegroundTask.addTaskDataCallback(_aoReceberDadosNotificacao);
    }
    _restaurarCronometroSalvo();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (!kIsWeb) {
      FlutterForegroundTask.removeTaskDataCallback(_aoReceberDadosNotificacao);
    }
    _timer?.cancel();
    _segundosExibicao.dispose();
    super.dispose();
  }

  void _aoReceberDadosNotificacao(Object data) {
    if (data is! Map || !mounted) return;
    final acumulados = data['segundosAcumulados'];
    final rodando = data['estaRodando'];
    final playIso = data['horaUltimoPlay'];
    if (acumulados is! int || rodando is! bool) return;
    final horaPlay = playIso is String ? DateTime.tryParse(playIso) : null;

    _timer?.cancel();
    setState(() {
      _segundosAcumulados = acumulados;
      _estaRodando = rodando;
      _horaUltimoPlay = horaPlay;
      _sessaoIniciada = rodando || acumulados > 0;
    });
    if (rodando && horaPlay != null) {
      final delta = DateTime.now().difference(horaPlay).inSeconds;
      _segundosExibicao.value = acumulados + (delta > 0 ? delta : 0);
      _iniciarTickerUi();
    } else {
      _segundosExibicao.value = acumulados;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      estudosController.verificarViradaDeDia();
      if (_estaRodando && _horaUltimoPlay != null) {
        final delta = DateTime.now().difference(_horaUltimoPlay!).inSeconds;
        _segundosExibicao.value = _segundosAcumulados + (delta > 0 ? delta : 0);
      }
    }
  }

  Future<void> _restaurarCronometroSalvo() async {
    final estado = await CronometroBackgroundService.carregarEstado();
    if (estado == null || !mounted) return;

    final atuais = estado.calcularSegundosAtuais();
    _segundosExibicao.value = atuais;
    setState(() {
      _segundosAcumulados = estado.segundosAcumulados;
      _horaUltimoPlay = estado.horaUltimoPlay;
      _estaRodando = estado.estaRodando;
      _sessaoIniciada = estado.estaRodando || atuais > 0;
    });

    if (_estaRodando) {
      _iniciarTickerUi();
    }
  }

  void _iniciarTickerUi() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_estaRodando || _horaUltimoPlay == null) return;
      final delta = DateTime.now().difference(_horaUltimoPlay!).inSeconds;
      _segundosExibicao.value = _segundosAcumulados + (delta > 0 ? delta : 0);
    });
  }

  void _alternarCronometro() {
    if (_estaRodando) {
      _timer?.cancel();
      if (_horaUltimoPlay != null) {
        final delta = DateTime.now().difference(_horaUltimoPlay!).inSeconds;
        if (delta > 0) _segundosAcumulados += delta;
      }
      _segundosExibicao.value = _segundosAcumulados;
      setState(() {
        _horaUltimoPlay = null;
        _estaRodando = false;
      });
      CronometroBackgroundService.salvarEstado(
        segundosAcumulados: _segundosAcumulados,
        horaUltimoPlay: null,
        estaRodando: false,
      );
    } else {
      final agora = DateTime.now();
      setState(() {
        _estaRodando = true;
        _sessaoIniciada = true;
        _horaUltimoPlay = agora;
      });
      _iniciarTickerUi();
      CronometroBackgroundService.salvarEstado(
        segundosAcumulados: _segundosAcumulados,
        horaUltimoPlay: agora,
        estaRodando: true,
      );
    }
  }

  void _pausarSilenciosamente() {
    if (!_estaRodando) return;
    _timer?.cancel();
    if (_horaUltimoPlay != null) {
      final delta = DateTime.now().difference(_horaUltimoPlay!).inSeconds;
      if (delta > 0) _segundosAcumulados += delta;
    }
    _segundosExibicao.value = _segundosAcumulados;
    setState(() {
      _horaUltimoPlay = null;
      _estaRodando = false;
    });
    CronometroBackgroundService.salvarEstado(
      segundosAcumulados: _segundosAcumulados,
      horaUltimoPlay: null,
      estaRodando: false,
    );
  }

  void _resetarCronometro() {
    _timer?.cancel();
    _segundosExibicao.value = 0;
    setState(() {
      _segundosAcumulados = 0;
      _horaUltimoPlay = null;
      _estaRodando = false;
      _sessaoIniciada = false;
    });
    CronometroBackgroundService.limparEEncerrar();
  }

  void _confirmarDescarte() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Descartar sessão?',
          style: TextStyle(
            color: VanguardColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'O tempo cronometrado será zerado e não será salvo no seu histórico.',
          style: TextStyle(color: VanguardColors.textSecondary),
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
            onPressed: () {
              Navigator.pop(dialogContext);
              _resetarCronometro();
            },
            child: const Text(
              'Sim, descartar',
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

  void _abrirPainelSalvar() {
    _pausarSilenciosamente();
    final duracao = _segundosExibicao.value;
    if (duracao <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Aguarde pelo menos 1 segundo antes de salvar a sessão.',
            style: TextStyle(
              color: VanguardColors.onWarning,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: VanguardColors.warning,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: VanguardColors.surface1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _PainelSalvarSessaoCronometro(
        duracaoSegundos: duracao,
        aoSalvo: _resetarCronometro,
      ),
    );
  }

  Widget _construirHudMeta(int segundosCronometro) {
    return ListenableBuilder(
      listenable: estudosController,
      builder: (context, _) {
        final meta = estudosController.metaDiariaSegundos;
        final estudadoHoje = estudosController.segundosEstudadosNoDia();

        if (meta <= 0) {
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Center(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: widget.aoEditarMeta,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: VanguardTheme.cardDecoration(radius: 20),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.track_changes_rounded,
                        size: 16,
                        color: VanguardColors.primary,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Definir meta diária',
                        style: TextStyle(
                          color: VanguardColors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final tempoTotal = estudadoHoje + segundosCronometro;
        final progresso = (tempoTotal / meta).clamp(0.0, 1.0);
        final bateuMeta = tempoTotal >= meta;
        final excedente = bateuMeta ? tempoTotal - meta : 0;
        final progressoExtra =
            bateuMeta ? (excedente / meta).clamp(0.0, 1.0) : 0.0;

        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: widget.aoEditarMeta,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: VanguardTheme.cardDecoration(radius: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Hoje: ${Formatadores.duracaoCurta(tempoTotal)} / ${Formatadores.duracaoCurta(meta)}',
                        style: TextStyle(
                          color: bateuMeta
                              ? VanguardColors.success
                              : VanguardColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        bateuMeta
                            ? '+${Formatadores.duracaoCurta(excedente)}'
                            : '${(progresso * 100).toStringAsFixed(0)}%',
                        style: TextStyle(
                          color: bateuMeta
                              ? VanguardColors.success
                              : VanguardColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Stack(
                      children: [
                        Container(
                          height: 6,
                          color: VanguardColors.surface0,
                        ),
                        FractionallySizedBox(
                          widthFactor: progresso,
                          child: Container(
                            height: 6,
                            color: bateuMeta
                                ? VanguardColors.success
                                : VanguardColors.primary,
                          ),
                        ),
                        if (bateuMeta && progressoExtra > 0)
                          FractionallySizedBox(
                            widthFactor: progressoExtra,
                            child: Container(
                              height: 6,
                              color: VanguardColors.primary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final String textoStatus;
    final Color corStatus;
    final IconData iconeStatus;

    if (_estaRodando) {
      textoStatus = 'EM FOCO';
      corStatus = VanguardColors.primary;
      iconeStatus = Icons.bolt_rounded;
    } else if (_sessaoIniciada) {
      textoStatus = 'PAUSADO';
      corStatus = VanguardColors.warning;
      iconeStatus = Icons.pause_circle_outline_rounded;
    } else {
      textoStatus = 'PRONTO PARA INICIAR';
      corStatus = VanguardColors.textMuted;
      iconeStatus = Icons.timer_outlined;
    }

    return SafeArea(
      child: Column(
        children: [
          ValueListenableBuilder<int>(
            valueListenable: _segundosExibicao,
            builder: (_, segs, _) => _construirHudMeta(segs),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Pílula de status (PRONTO / EM FOCO / PAUSADO)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: corStatus.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: corStatus.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(iconeStatus, size: 15, color: corStatus),
                          const SizedBox(width: 6),
                          Text(
                            textoStatus,
                            style: TextStyle(
                              color: corStatus,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Relógio principal (toque como atalho + fonte w300 legível)
                    InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _alternarCronometro,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: ValueListenableBuilder<int>(
                          valueListenable: _segundosExibicao,
                          builder: (_, segs, _) {
                            return Text(
                              Formatadores.relogio(segs),
                              style: TextStyle(
                                fontSize: 64,
                                fontWeight: FontWeight.w300,
                                letterSpacing: 2.0,
                                color: _estaRodando
                                    ? VanguardColors.textPrimary
                                    : (_sessaoIniciada
                                        ? VanguardColors.warning
                                        : VanguardColors.textPrimary),
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Botão explícito Iniciar / Pausar / Retomar
                    SizedBox(
                      width: 220,
                      child: ElevatedButton.icon(
                        onPressed: _alternarCronometro,
                        icon: Icon(
                          _estaRodando
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 26,
                        ),
                        label: Text(
                          _estaRodando
                              ? 'Pausar'
                              : (_sessaoIniciada ? 'Retomar' : 'Iniciar Foco'),
                        ),
                        style: _estaRodando
                            ? VanguardTheme.secondaryButtonStyle()
                            : VanguardTheme.primaryButtonStyle(),
                      ),
                    ),

                    if (_sessaoIniciada) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        width: 220,
                        child: ElevatedButton.icon(
                          onPressed: _abrirPainelSalvar,
                          icon: const Icon(Icons.check_rounded, size: 22),
                          label: const Text('Finalizar e Salvar'),
                          style: VanguardTheme.primaryButtonStyle(
                            backgroundColor: VanguardColors.success,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _confirmarDescarte,
                        child: const Text(
                          'Descartar sessão',
                          style: TextStyle(
                            color: VanguardColors.danger,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PainelSalvarSessaoCronometro extends StatefulWidget {
  final int duracaoSegundos;
  final VoidCallback aoSalvo;

  const _PainelSalvarSessaoCronometro({
    required this.duracaoSegundos,
    required this.aoSalvo,
  });

  @override
  State<_PainelSalvarSessaoCronometro> createState() =>
      _PainelSalvarSessaoCronometroState();
}

class _PainelSalvarSessaoCronometroState
    extends State<_PainelSalvarSessaoCronometro> {
  final _formKey = GlobalKey<FormState>();
  final _materiaController = TextEditingController();
  final _assuntoController = TextEditingController();
  final _obsController = TextEditingController();
  final _totalQuestoesController = TextEditingController();
  final _acertosController = TextEditingController();
  String? _tipoSelecionado;

  @override
  void dispose() {
    _materiaController.dispose();
    _assuntoController.dispose();
    _obsController.dispose();
    _totalQuestoesController.dispose();
    _acertosController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    final exigeQ = SessaoEstudo.exigeQuestoes(_tipoSelecionado);
    final novaSessao = SessaoEstudo(
      materia: _materiaController.text,
      assunto: _assuntoController.text,
      tipoEstudo: _tipoSelecionado!,
      observacoes: _obsController.text,
      duracaoSegundos: widget.duracaoSegundos,
      data: DateTime.now(),
      totalQuestoes:
          exigeQ ? int.tryParse(_totalQuestoesController.text) : null,
      acertos: exigeQ ? int.tryParse(_acertosController.text) : null,
    );

    await estudosController.adicionarSessao(novaSessao);
    widget.aoSalvo();
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Sessão salva no histórico!',
          style: TextStyle(
            color: VanguardColors.onSuccess,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: VanguardColors.success,
      ),
    );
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Registrar Sessão',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: VanguardColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Duração: ${Formatadores.relogio(widget.duracaoSegundos)}',
                          style: const TextStyle(
                            color: VanguardColors.primary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: VanguardColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              CampoAutocomplete(
                controller: _materiaController,
                opcoes: estudosController.materiasUnicas,
                label: 'Matéria *',
                hint: 'Ex: Matemática',
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Obrigatório'
                    : null,
              ),
              const SizedBox(height: 16),

              CampoAutocomplete(
                controller: _assuntoController,
                opcoes: estudosController.assuntosUnicos,
                label: 'Assunto (Opcional)',
                hint: 'Ex: Geometria Analítica',
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _tipoSelecionado,
                dropdownColor: VanguardColors.surface2,
                validator: (value) =>
                    (value == null || value.isEmpty) ? 'Obrigatório' : null,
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
                onPressed: _salvar,
                style: VanguardTheme.primaryButtonStyle(),
                child: const Text('Salvar Registro'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
