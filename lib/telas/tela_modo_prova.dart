// lib/telas/tela_modo_prova.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';
import '../core/theme/vanguard_theme.dart';
import '../core/utils/formatadores.dart';
import '../modelos/sessao_estudo.dart';
import '../presentation/widgets/campo_autocomplete.dart';
import '../servicos/cronometro_background_service.dart';
import '../state/estudos_controller.dart';

class TelaModoProva extends StatefulWidget {
  const TelaModoProva({super.key});

  @override
  State<TelaModoProva> createState() => _TelaModoProvaState();
}

class _TelaModoProvaState extends State<TelaModoProva>
    with WidgetsBindingObserver {
  int _horasSelecionadas = 4;
  int _minutosSelecionados = 30;

  bool _emProva = false;
  DateTime? _horaFimAlvo;
  int _tempoTotalSegundos = 0;
  Timer? _timer;

  final ValueNotifier<int> _tempoRestante = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restaurarProvaEmAndamento();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _tempoRestante.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _emProva && _horaFimAlvo != null) {
      final diff = _horaFimAlvo!.difference(DateTime.now()).inSeconds;
      if (diff <= 0) {
        _finalizarTempo(tempoEsgotado: true);
      } else {
        _tempoRestante.value = diff;
      }
    }
  }

  Future<void> _restaurarProvaEmAndamento() async {
    final salvo = await CronometroBackgroundService.carregarModoProva();
    if (salvo == null || !mounted) return;
    final diff = salvo.horaFimAlvo.difference(DateTime.now()).inSeconds;
    setState(() {
      _tempoTotalSegundos = salvo.tempoTotalSegundos;
      _horaFimAlvo = salvo.horaFimAlvo;
      _emProva = true;
    });
    if (diff <= 0) {
      _tempoRestante.value = 0;
      _finalizarTempo(tempoEsgotado: true);
    } else {
      _tempoRestante.value = diff;
      _iniciarTicker();
    }
  }

  void _iniciarTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_horaFimAlvo == null) return;
      final diff = _horaFimAlvo!.difference(DateTime.now()).inSeconds;
      if (diff <= 0) {
        _finalizarTempo(tempoEsgotado: true);
      } else {
        _tempoRestante.value = diff;
      }
    });
  }

  Future<void> _iniciarProva() async {
    final total = (_horasSelecionadas * 3600) + (_minutosSelecionados * 60);
    if (total <= 0) return;

    final fim = DateTime.now().add(Duration(seconds: total));
    _tempoRestante.value = total;
    setState(() {
      _tempoTotalSegundos = total;
      _horaFimAlvo = fim;
      _emProva = true;
    });
    await CronometroBackgroundService.salvarModoProva(
      horaFimAlvo: fim,
      tempoTotalSegundos: total,
    );
    _iniciarTicker();
  }

  Future<void> _finalizarTempo({required bool tempoEsgotado}) async {
    _timer?.cancel();
    final restante = tempoEsgotado ? 0 : _tempoRestante.value;
    _tempoRestante.value = restante;
    final tempoUsado = (_tempoTotalSegundos - restante).clamp(0, _tempoTotalSegundos);

    await CronometroBackgroundService.limparModoProva();

    if (tempoEsgotado && !kIsWeb) {
      try {
        final temVibrador = await Vibration.hasVibrator();
        if (temVibrador == true) {
          Vibration.vibrate(pattern: [0, 800, 400, 800, 400, 800]);
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() => _emProva = false);

    final salvoOuDescartado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: VanguardColors.surface1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _PainelPosProva(
        tempoUsadoSegundos: tempoUsado,
        tempoEsgotado: tempoEsgotado,
      ),
    );

    if (salvoOuDescartado == true && mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _confirmarEntregaAntecipada() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Entregar Prova?',
          style: TextStyle(
            color: VanguardColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'Tem certeza de que deseja finalizar o simulado agora? O tempo utilizado será registrado.',
          style: TextStyle(color: VanguardColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Continuar Prova',
              style: TextStyle(color: VanguardColors.textPrimary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Entregar Agora',
              style: TextStyle(
                color: VanguardColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      await _finalizarTempo(tempoEsgotado: false);
    }
  }

  Future<void> _confirmarSaidaDuranteProva() async {
    final sair = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Sair do Modo Prova?',
          style: TextStyle(
            color: VanguardColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'O simulado está em andamento. Se sair agora, a contagem será cancelada sem salvar.',
          style: TextStyle(color: VanguardColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Permanecer',
              style: TextStyle(color: VanguardColors.textPrimary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Cancelar Prova',
              style: TextStyle(
                color: VanguardColors.danger,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (sair == true) {
      _timer?.cancel();
      await CronometroBackgroundService.limparModoProva();
      if (mounted) Navigator.pop(context);
    }
  }

  Widget _presetChip(String label, int h, int m) {
    final ativo = _horasSelecionadas == h && _minutosSelecionados == m;
    return ChoiceChip(
      label: Text(label),
      selected: ativo,
      selectedColor: VanguardColors.primary,
      backgroundColor: VanguardColors.surface1,
      side: BorderSide(
        color: ativo ? VanguardColors.primary : VanguardColors.borderSubtle,
      ),
      labelStyle: TextStyle(
        color: ativo ? VanguardColors.onPrimary : VanguardColors.textSecondary,
        fontWeight: FontWeight.bold,
      ),
      onSelected: (_) {
        setState(() {
          _horasSelecionadas = h;
          _minutosSelecionados = m;
        });
      },
    );
  }

  Widget _seletorDeTempo(
    String label,
    int valorAtual,
    int max,
    ValueChanged<int> aoMudar,
  ) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: VanguardColors.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: VanguardTheme.cardDecoration(radius: 14),
          child: DropdownButton<int>(
            value: valorAtual,
            dropdownColor: VanguardColors.surface2,
            underline: const SizedBox.shrink(),
            style: const TextStyle(
              color: VanguardColors.textPrimary,
              fontSize: 30,
              fontWeight: FontWeight.w300,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            items: List.generate(
              max + 1,
              (i) => DropdownMenuItem<int>(
                value: i,
                child: Text(i.toString().padLeft(2, '0')),
              ),
            ),
            onChanged: (v) {
              if (v != null) aoMudar(v);
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_emProva,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _emProva) {
          _confirmarSaidaDuranteProva();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Modo Prova'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              if (_emProva) {
                _confirmarSaidaDuranteProva();
              } else {
                Navigator.pop(context);
              }
            },
          ),
        ),
        body: SafeArea(
          child: _emProva ? _construirTelaProvaAtiva() : _construirConfiguracao(),
        ),
      ),
    );
  }

  Widget _construirConfiguracao() {
    final podeIniciar = (_horasSelecionadas * 60 + _minutosSelecionados) > 0;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          const Icon(
            Icons.flag_rounded,
            color: VanguardColors.primary,
            size: 52,
          ),
          const SizedBox(height: 16),
          const Text(
            'Simulador Sem Pausas',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: VanguardColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Defina a duração oficial do seu simulado. A contagem continua precisa mesmo em segundo plano.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: VanguardColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _presetChip('2h', 2, 0),
              _presetChip('3h', 3, 0),
              _presetChip('4h30', 4, 30),
              _presetChip('5h', 5, 0),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _seletorDeTempo(
                'Horas',
                _horasSelecionadas,
                12,
                (v) => setState(() => _horasSelecionadas = v),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 22, 16, 0),
                child: Text(
                  ':',
                  style: TextStyle(
                    color: VanguardColors.textPrimary,
                    fontSize: 32,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ),
              _seletorDeTempo(
                'Minutos',
                _minutosSelecionados,
                59,
                (v) => setState(() => _minutosSelecionados = v),
              ),
            ],
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: podeIniciar ? _iniciarProva : null,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Iniciar Simulado'),
            style: VanguardTheme.primaryButtonStyle(),
          ),
        ],
      ),
    );
  }

  Widget _construirTelaProvaAtiva() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Center(
            child: ValueListenableBuilder<int>(
              valueListenable: _tempoRestante,
              builder: (_, restante, _) {
                final progresso = _tempoTotalSegundos > 0
                    ? (restante / _tempoTotalSegundos).clamp(0.0, 1.0)
                    : 0.0;
                final critico = restante <= 900 || progresso < 0.10;
                final corAnel =
                    critico ? VanguardColors.danger : VanguardColors.primary;

                return SizedBox(
                  width: 260,
                  height: 260,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 260,
                        height: 260,
                        child: CircularProgressIndicator(
                          value: progresso,
                          strokeWidth: 8,
                          backgroundColor: VanguardColors.surface1,
                          valueColor: AlwaysStoppedAnimation(corAnel),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            critico ? 'RETA FINAL' : 'EM PROVA',
                            style: TextStyle(
                              color: corAnel,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            Formatadores.relogio(restante),
                            style: const TextStyle(
                              color: VanguardColors.textPrimary,
                              fontSize: 42,
                              fontWeight: FontWeight.w300,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: _confirmarEntregaAntecipada,
            icon: const Icon(Icons.assignment_turned_in_rounded),
            label: const Text('Entregar Prova'),
            style: VanguardTheme.primaryButtonStyle(),
          ),
        ],
      ),
    );
  }
}

class _PainelPosProva extends StatefulWidget {
  final int tempoUsadoSegundos;
  final bool tempoEsgotado;

  const _PainelPosProva({
    required this.tempoUsadoSegundos,
    required this.tempoEsgotado,
  });

  @override
  State<_PainelPosProva> createState() => _PainelPosProvaState();
}

class _PainelPosProvaState extends State<_PainelPosProva> {
  final _formKey = GlobalKey<FormState>();
  final _materiaController = TextEditingController();
  final _assuntoController = TextEditingController();
  final _totalQuestoesController = TextEditingController();
  final _acertosController = TextEditingController();
  final _obsController = TextEditingController();

  @override
  void dispose() {
    _materiaController.dispose();
    _assuntoController.dispose();
    _totalQuestoesController.dispose();
    _acertosController.dispose();
    _obsController.dispose();
    super.dispose();
  }

  Future<void> _salvarResultado() async {
    if (!_formKey.currentState!.validate()) return;

    final totalQ = int.tryParse(_totalQuestoesController.text.trim());
    final acertosQ = int.tryParse(_acertosController.text.trim());

    final novaSessao = SessaoEstudo(
      materia: _materiaController.text,
      assunto: _assuntoController.text,
      tipoEstudo: 'Simulado',
      observacoes: _obsController.text,
      duracaoSegundos: widget.tempoUsadoSegundos,
      data: DateTime.now(),
      totalQuestoes: totalQ,
      acertos: totalQ != null ? acertosQ : null,
    );

    await estudosController.adicionarSessao(novaSessao);
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  Future<void> _confirmarDescarte() async {
    final descartar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Descartar Simulado?',
          style: TextStyle(
            color: VanguardColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'Tem certeza de que deseja descartar este simulado sem salvar no histórico?',
          style: TextStyle(color: VanguardColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Voltar',
              style: TextStyle(color: VanguardColors.textPrimary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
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
    if (descartar == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Padding(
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
                Text(
                  widget.tempoEsgotado
                      ? 'Tempo Esgotado!'
                      : 'Simulado Finalizado',
                  style: const TextStyle(
                    color: VanguardColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tempo utilizado: ${Formatadores.relogio(widget.tempoUsadoSegundos)}',
                  style: const TextStyle(
                    color: VanguardColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),

                CampoAutocomplete(
                  controller: _materiaController,
                  opcoes: estudosController.materiasUnicas,
                  label: 'Banca / Simulado *',
                  hint: 'Ex: ENEM, EsPCEx, Simulado Geral',
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Obrigatório' : null,
                ),
                const SizedBox(height: 14),

                CampoAutocomplete(
                  controller: _assuntoController,
                  opcoes: estudosController.assuntosUnicos,
                  label: 'Caderno / Área (Opcional)',
                  hint: 'Ex: Prova 2025 - Dia 1',
                ),
                const SizedBox(height: 14),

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
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            if (_acertosController.text.isNotEmpty) {
                              return 'Informe o total';
                            }
                            return null;
                          }
                          final val = int.tryParse(v);
                          if (val == null || val <= 0) return 'Deve ser > 0';
                          return null;
                        },
                        decoration: VanguardTheme.inputDecoration(
                          label: 'Questões (Opcional)',
                        ),
                        style:
                            const TextStyle(color: VanguardColors.textPrimary),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: TextFormField(
                        controller: _acertosController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                        ],
                        validator: (v) {
                          final total =
                              int.tryParse(_totalQuestoesController.text);
                          if (v == null || v.isEmpty) {
                            if (total != null && total > 0) {
                              return 'Informe acertos';
                            }
                            return null;
                          }
                          final ac = int.tryParse(v);
                          if (ac == null || ac < 0) return 'Inválido';
                          if (total != null && ac > total) {
                            return 'Maior que total';
                          }
                          return null;
                        },
                        decoration: VanguardTheme.inputDecoration(
                          label: 'Acertos (Opcional)',
                        ),
                        style:
                            const TextStyle(color: VanguardColors.textPrimary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _obsController,
                  maxLines: 3,
                  decoration: VanguardTheme.inputDecoration(
                    label: 'Observações (Opcional)',
                  ),
                  style: const TextStyle(color: VanguardColors.textPrimary),
                ),
                const SizedBox(height: 22),

                ElevatedButton(
                  onPressed: _salvarResultado,
                  style: VanguardTheme.primaryButtonStyle(
                    backgroundColor: VanguardColors.success,
                  ),
                  child: const Text('Salvar Resultado'),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _confirmarDescarte,
                  child: const Text(
                    'Descartar Registro',
                    style: TextStyle(
                      color: VanguardColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
