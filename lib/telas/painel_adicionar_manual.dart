// lib/telas/painel_adicionar_manual.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/vanguard_theme.dart';
import '../core/utils/formatadores.dart';
import '../modelos/sessao_estudo.dart';
import '../presentation/widgets/campo_autocomplete.dart';
import '../state/estudos_controller.dart';

class PainelAdicionarManual extends StatefulWidget {
  const PainelAdicionarManual({super.key});

  @override
  State<PainelAdicionarManual> createState() => _PainelAdicionarManualState();
}

class _PainelAdicionarManualState extends State<PainelAdicionarManual> {
  final _formKey = GlobalKey<FormState>();

  DateTime _dataSelecionada = DateTime.now();
  String _modoTempo = 'Duração Total';

  final TextEditingController _horasController = TextEditingController();
  final TextEditingController _minutosController = TextEditingController();
  TimeOfDay? _horaInicio;
  TimeOfDay? _horaFim;

  final TextEditingController _materiaController = TextEditingController();
  final TextEditingController _assuntoController = TextEditingController();
  final TextEditingController _obsController = TextEditingController();
  final TextEditingController _totalQuestoesController =
      TextEditingController();
  final TextEditingController _acertosController = TextEditingController();

  String? _tipoSelecionado;
  String? _erroInline;
  bool _tentouEnviar = false;

  @override
  void dispose() {
    _horasController.dispose();
    _minutosController.dispose();
    _materiaController.dispose();
    _assuntoController.dispose();
    _obsController.dispose();
    _totalQuestoesController.dispose();
    _acertosController.dispose();
    super.dispose();
  }

  Future<void> _salvarSessaoManual() async {
    setState(() {
      _tentouEnviar = true;
      _erroInline = null;
    });

    if (!_formKey.currentState!.validate()) return;

    int duracaoTotalSegundos = 0;

    if (_modoTempo == 'Início e Fim') {
      if (_horaInicio == null || _horaFim == null) {
        setState(() {
          _erroInline = 'Selecione os horários de início e fim.';
        });
        return;
      }
      final inicioMin = _horaInicio!.hour * 60 + _horaInicio!.minute;
      int fimMin = _horaFim!.hour * 60 + _horaFim!.minute;
      if (fimMin < inicioMin) {
        fimMin += 24 * 60; // Virada de meia-noite
      }
      duracaoTotalSegundos = (fimMin - inicioMin) * 60;
    } else if (_modoTempo == 'Duração Total') {
      final h = int.tryParse(_horasController.text) ?? 0;
      final m = int.tryParse(_minutosController.text) ?? 0;
      duracaoTotalSegundos = (h * 3600) + (m * 60);
    }

    if (_modoTempo != 'Sem tempo (Só questões)' && duracaoTotalSegundos <= 0) {
      setState(() {
        _erroInline = 'A duração do estudo precisa ser maior que zero.';
      });
      return;
    }

    final exigirQuestoes = SessaoEstudo.exigeQuestoes(_tipoSelecionado);

    final novaSessao = SessaoEstudo(
      materia: _materiaController.text,
      assunto: _assuntoController.text,
      tipoEstudo: _tipoSelecionado!,
      observacoes: _obsController.text,
      duracaoSegundos: duracaoTotalSegundos,
      data: _dataSelecionada,
      totalQuestoes: exigirQuestoes
          ? int.tryParse(_totalQuestoesController.text)
          : null,
      acertos:
          exigirQuestoes ? int.tryParse(_acertosController.text) : null,
    );

    await estudosController.adicionarSessao(novaSessao);

    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Sessão manual registrada com sucesso!',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: VanguardColors.onSuccess,
          ),
        ),
        backgroundColor: VanguardColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mostrarCamposDeQuestao =
        SessaoEstudo.exigeQuestoes(_tipoSelecionado);
    final materias = estudosController.materiasUnicas;
    final assuntos = estudosController.assuntosUnicos;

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
                      'Adicionar Sessão Manual',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: VanguardColors.textPrimary,
                      ),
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
              const SizedBox(height: 12),

              // Data do estudo
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.calendar_today_rounded,
                  color: VanguardColors.primary,
                ),
                title: const Text(
                  'Data do Estudo',
                  style: TextStyle(
                    color: VanguardColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                subtitle: Text(
                  Formatadores.dataCurta(_dataSelecionada),
                  style: const TextStyle(
                    color: VanguardColors.textPrimary,
                    fontSize: 16,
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
                  final dataEscolhida = await showDatePicker(
                    context: context,
                    initialDate: _dataSelecionada,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                    builder: (context, child) {
                      return Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: const ColorScheme.dark(
                            primary: VanguardColors.primary,
                            onPrimary: VanguardColors.onPrimary,
                            surface: VanguardColors.surface1,
                            onSurface: VanguardColors.textPrimary,
                          ),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (dataEscolhida != null) {
                    setState(() => _dataSelecionada = dataEscolhida);
                  }
                },
              ),
              const Divider(color: VanguardColors.borderSubtle),
              const SizedBox(height: 12),

              // Método de tempo
              DropdownButtonFormField<String>(
                initialValue: _modoTempo,
                dropdownColor: VanguardColors.surface2,
                decoration:
                    VanguardTheme.inputDecoration(label: 'Método de Tempo'),
                items: const [
                  'Duração Total',
                  'Início e Fim',
                  'Sem tempo (Só questões)',
                ]
                    .map((modo) => DropdownMenuItem<String>(
                          value: modo,
                          child: Text(
                            modo,
                            style: const TextStyle(
                                color: VanguardColors.textPrimary),
                          ),
                        ))
                    .toList(),
                onChanged: (novoValor) {
                  if (novoValor == null) return;
                  setState(() {
                    _modoTempo = novoValor;
                    _erroInline = null;
                    if (_modoTempo == 'Sem tempo (Só questões)') {
                      _tipoSelecionado = 'Questões';
                    }
                  });
                },
              ),
              const SizedBox(height: 16),

              if (_modoTempo == 'Duração Total')
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                          final m = int.tryParse(_minutosController.text) ?? 0;
                          if (h > 24) return 'Máx. 24h';
                          if (h <= 0 && m <= 0) return 'Obrigatório';
                          return null;
                        },
                        decoration:
                            VanguardTheme.inputDecoration(label: 'Horas *'),
                        style:
                            const TextStyle(color: VanguardColors.textPrimary),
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
                          final h = int.tryParse(_horasController.text) ?? 0;
                          final m = int.tryParse(_minutosController.text) ?? 0;
                          if (m > 59) return 'Máx. 59m';
                          if (h <= 0 && m <= 0) return 'Obrigatório';
                          return null;
                        },
                        decoration:
                            VanguardTheme.inputDecoration(label: 'Minutos *'),
                        style:
                            const TextStyle(color: VanguardColors.textPrimary),
                      ),
                    ),
                  ],
                )
              else if (_modoTempo == 'Início e Fim')
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final time = await showTimePicker(
                            context: context,
                            initialTime: _horaInicio ?? TimeOfDay.now(),
                          );
                          if (time != null) {
                            setState(() {
                              _horaInicio = time;
                              _erroInline = null;
                            });
                          }
                        },
                        icon: const Icon(Icons.access_time_rounded),
                        label: Text(
                          _horaInicio == null
                              ? 'Início *'
                              : _horaInicio!.format(context),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: VanguardColors.surface0,
                          foregroundColor: VanguardColors.textPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: BorderSide(
                            color: _tentouEnviar && _horaInicio == null
                                ? VanguardColors.danger
                                : VanguardColors.borderSubtle,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final time = await showTimePicker(
                            context: context,
                            initialTime: _horaFim ?? TimeOfDay.now(),
                          );
                          if (time != null) {
                            setState(() {
                              _horaFim = time;
                              _erroInline = null;
                            });
                          }
                        },
                        icon: const Icon(Icons.access_time_filled_rounded),
                        label: Text(
                          _horaFim == null
                              ? 'Fim *'
                              : _horaFim!.format(context),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: VanguardColors.surface0,
                          foregroundColor: VanguardColors.textPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: BorderSide(
                            color: _tentouEnviar && _horaFim == null
                                ? VanguardColors.danger
                                : VanguardColors.borderSubtle,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

              if (_erroInline != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: VanguardColors.danger.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: VanguardColors.danger.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    _erroInline!,
                    style: const TextStyle(
                      color: VanguardColors.danger,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 20),
              const Divider(color: VanguardColors.borderSubtle),
              const SizedBox(height: 16),

              CampoAutocomplete(
                controller: _materiaController,
                opcoes: materias,
                label: 'Matéria *',
                hint: 'Ex: Matemática',
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Obrigatório'
                    : null,
              ),
              const SizedBox(height: 16),

              CampoAutocomplete(
                controller: _assuntoController,
                opcoes: assuntos,
                label: 'Assunto (Opcional)',
                hint: 'Ex: Geometria Analítica',
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: _tipoSelecionado,
                dropdownColor: VanguardColors.surface2,
                validator: (value) => (value == null || value.isEmpty)
                    ? 'Selecione um tipo'
                    : null,
                decoration:
                    VanguardTheme.inputDecoration(label: 'Tipo de estudo *'),
                items: SessaoEstudo.tiposValidos
                    .map((tipo) => DropdownMenuItem<String>(
                          value: tipo,
                          child: Text(
                            tipo,
                            style: const TextStyle(
                                color: VanguardColors.textPrimary),
                          ),
                        ))
                    .toList(),
                onChanged: _modoTempo == 'Sem tempo (Só questões)'
                    ? null
                    : (novoValor) {
                        setState(() {
                          _tipoSelecionado = novoValor;
                          if (!SessaoEstudo.exigeQuestoes(novoValor)) {
                            _totalQuestoesController.clear();
                            _acertosController.clear();
                          }
                        });
                      },
              ),

              if (mostrarCamposDeQuestao) ...[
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
                        decoration: VanguardTheme.inputDecoration(
                          label: 'Acertos *',
                        ),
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
                onPressed: _salvarSessaoManual,
                style: VanguardTheme.primaryButtonStyle(),
                child: const Text('Salvar Registro Manual'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
