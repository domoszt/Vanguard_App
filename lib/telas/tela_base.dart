// lib/telas/tela_base.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/vanguard_theme.dart';
import '../core/utils/formatadores.dart';
import '../data/repositories/backup_service.dart';
import '../data/repositories/mentor_repository.dart';
import '../servicos/cronometro_background_service.dart';
import '../state/estudos_controller.dart';
import 'painel_adicionar_manual.dart';
import 'tela_cronometro.dart';
import 'tela_desempenho.dart';
import 'tela_historico.dart';
import 'tela_mentor.dart';
import 'tela_modo_prova.dart';
import 'tela_revisoes.dart';

class TelaBase extends StatefulWidget {
  const TelaBase({super.key});

  @override
  State<TelaBase> createState() => _TelaBaseState();
}

class _TelaBaseState extends State<TelaBase> with WidgetsBindingObserver {
  static const List<String> _titulosAbas = [
    'Foco',
    'Histórico',
    'Revisões',
    'Dados',
    'Mentor',
  ];

  int _indiceAtual = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController(initialPage: _indiceAtual);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      estudosController.verificarViradaDeDia();
    }
  }

  void _abrirConfiguracaoMeta() {
    final metaAtual = estudosController.metaDiariaSegundos;
    final hAtual = metaAtual ~/ 3600;
    final mAtual = (metaAtual % 3600) ~/ 60;

    final horasController =
        TextEditingController(text: hAtual > 0 ? hAtual.toString() : '');
    final minutosController =
        TextEditingController(text: mAtual > 0 ? mAtual.toString() : '');

    showDialog(
      context: context,
      builder: (dialogContext) {
        String? erroInline;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Meta Diária de Estudos',
                style: TextStyle(
                  color: VanguardColors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Defina o tempo que pretende estudar hoje:',
                    style: TextStyle(
                      color: VanguardColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: horasController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(2),
                          ],
                          style: const TextStyle(
                            color: VanguardColors.textPrimary,
                          ),
                          decoration: VanguardTheme.inputDecoration(
                            label: 'Horas',
                            hint: '0',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: minutosController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(2),
                          ],
                          style: const TextStyle(
                            color: VanguardColors.textPrimary,
                          ),
                          decoration: VanguardTheme.inputDecoration(
                            label: 'Minutos',
                            hint: '0',
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (erroInline != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      erroInline!,
                      style: const TextStyle(
                        color: VanguardColors.danger,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: VanguardColors.textSecondary),
                  ),
                ),
                if (metaAtual > 0)
                  TextButton(
                    onPressed: () async {
                      await estudosController.definirMetaDiaria(0);
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                    },
                    child: const Text(
                      'Remover',
                      style: TextStyle(color: VanguardColors.danger),
                    ),
                  ),
                TextButton(
                  onPressed: () async {
                    final h = int.tryParse(horasController.text) ?? 0;
                    final m = int.tryParse(minutosController.text) ?? 0;
                    if (h > 24 || m > 59) {
                      setDialogState(() {
                        erroInline = 'Use no máximo 24 horas e 59 minutos.';
                      });
                      return;
                    }
                    final totalSegundos = (h * 3600) + (m * 60);
                    if (totalSegundos <= 0) {
                      setDialogState(() {
                        erroInline = 'A meta precisa ser maior que zero.';
                      });
                      return;
                    }
                    await estudosController.definirMetaDiaria(totalSegundos);
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                  },
                  child: const Text(
                    'Salvar',
                    style: TextStyle(
                      color: VanguardColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(() {
      Future.delayed(const Duration(milliseconds: 300), () {
        horasController.dispose();
        minutosController.dispose();
      });
    });
  }

  Future<void> _exportarBackup() async {
    if (estudosController.sessoes.isEmpty &&
        estudosController.metaDiariaSegundos == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não há dados para exportar.',
            style: TextStyle(
              color: VanguardColors.onDanger,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: VanguardColors.danger,
        ),
      );
      return;
    }

    final codigo = estudosController.exportarBackupBase64();
    await Clipboard.setData(ClipboardData(text: codigo));

    if (!mounted) return;
    final total = estudosController.sessoes.length;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              color: VanguardColors.success,
            ),
            SizedBox(width: 8),
            Text(
              'Backup Copiado!',
              style: TextStyle(
                color: VanguardColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          'Código de backup V2 (${Formatadores.plural(total, 'sessão', 'sessões')} + meta diária) copiado para a área de transferência.\n\n'
          'Cole-o em um bloco de notas, e-mail ou arquivo local para guardá-lo com segurança.',
          style: const TextStyle(color: VanguardColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Entendido',
              style: TextStyle(
                color: VanguardColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _abrirPainelImportarBackup() {
    final codigoController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        String? erroInline;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.download_rounded, color: VanguardColors.primary),
                  SizedBox(width: 8),
                  Text(
                    'Restaurar Dados',
                    style: TextStyle(
                      color: VanguardColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Cole o código de backup (Base64 V1/V2 ou JSON). Os dados serão validados antes de substituir o histórico atual.',
                    style: TextStyle(
                      color: VanguardColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: codigoController,
                    maxLines: 4,
                    style: const TextStyle(
                      color: VanguardColors.textPrimary,
                      fontSize: 12,
                    ),
                    decoration: VanguardTheme.inputDecoration(
                      label: 'Código de Backup',
                      hint: 'Cole o código aqui...',
                    ),
                  ),
                  if (erroInline != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      erroInline!,
                      style: const TextStyle(
                        color: VanguardColors.danger,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: VanguardColors.textSecondary),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    try {
                      final payload = BackupService.decodificarEValidar(
                        codigoController.text,
                      );
                      Navigator.pop(dialogContext);
                      _confirmarRestauracaoBackup(payload);
                    } on FormatException catch (e) {
                      setDialogState(() {
                        erroInline = e.message;
                      });
                    } catch (_) {
                      setDialogState(() {
                        erroInline = 'Código inválido ou corrompido.';
                      });
                    }
                  },
                  child: const Text(
                    'Validar e Continuar',
                    style: TextStyle(
                      color: VanguardColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(() {
      Future.delayed(const Duration(milliseconds: 300), () {
        codigoController.dispose();
      });
    });
  }

  void _confirmarRestauracaoBackup(BackupPayload payload) {
    final resumoMeta = payload.metaDiariaSegundos != null &&
            payload.metaDiariaSegundos! > 0
        ? ' • Meta diária: ${Formatadores.duracaoCurta(payload.metaDiariaSegundos!)}'
        : '';

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Confirmar Restauração',
          style: TextStyle(
            color: VanguardColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Backup válido (versão ${payload.schemaVersion}): '
          '${Formatadores.plural(payload.sessoes.length, 'sessão', 'sessões')}$resumoMeta.\n\n'
          'Isso substituirá seus registros atuais. Deseja continuar?',
          style: const TextStyle(color: VanguardColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: VanguardColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () async {
              await estudosController.restaurarBackup(payload);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Dados restaurados com sucesso!',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: VanguardColors.onSuccess,
                    ),
                  ),
                  backgroundColor: VanguardColors.success,
                ),
              );
            },
            child: const Text(
              'Restaurar Agora',
              style: TextStyle(
                color: VanguardColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmarExclusaoTotal() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: VanguardColors.danger),
            SizedBox(width: 8),
            Text(
              'Apagar tudo?',
              style: TextStyle(
                color: VanguardColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: const Text(
          'Tem certeza de que deseja apagar TODOS os registros do aplicativo? Esta ação é irreversível e também encerrará o cronômetro e removerá sua meta diária.',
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
            onPressed: () async {
              await estudosController.apagarTodosOsDados();
              final mentorRepo = MentorRepository();
              await mentorRepo.limparMensagens();
              await mentorRepo.limparMemorias();
              await CronometroBackgroundService.limparEEncerrar();
              await CronometroBackgroundService.limparModoProva();
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Todos os dados foram apagados.',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: VanguardColors.onDanger,
                    ),
                  ),
                  backgroundColor: VanguardColors.danger,
                ),
              );
            },
            child: const Text(
              'Sim, Apagar Tudo',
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

  void _abrirPainelAdicionarManual() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: VanguardColors.surface1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const PainelAdicionarManual(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Drawer(
        backgroundColor: VanguardColors.surface1,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/icones/icone.png',
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Vanguard',
                          style: TextStyle(
                            color: VanguardColors.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                        Text(
                          'Gestor Tático de Estudos',
                          style: TextStyle(
                            color: VanguardColors.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(color: VanguardColors.borderSubtle),
              ListTile(
                leading: const Icon(
                  Icons.track_changes_rounded,
                  color: VanguardColors.primary,
                ),
                title: const Text(
                  'Definir Meta Diária',
                  style: TextStyle(
                    color: VanguardColors.textPrimary,
                    fontSize: 15,
                  ),
                ),
                subtitle: const Text(
                  'Alvo de horas por dia',
                  style: TextStyle(
                    color: VanguardColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _abrirConfiguracaoMeta();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.add_task_rounded,
                  color: VanguardColors.textPrimary,
                ),
                title: const Text(
                  'Adicionar registro manual',
                  style: TextStyle(
                    color: VanguardColors.textPrimary,
                    fontSize: 15,
                  ),
                ),
                subtitle: const Text(
                  'Inserir sessão passada',
                  style: TextStyle(
                    color: VanguardColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _abrirPainelAdicionarManual();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.flag_rounded,
                  color: VanguardColors.primary,
                ),
                title: const Text(
                  'Modo Prova',
                  style: TextStyle(
                    color: VanguardColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: const Text(
                  'Simulador sem pausas',
                  style: TextStyle(
                    color: VanguardColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TelaModoProva()),
                  );
                },
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Divider(color: VanguardColors.borderSubtle),
              ),
              ListTile(
                leading: const Icon(
                  Icons.file_upload_outlined,
                  color: VanguardColors.textPrimary,
                ),
                title: const Text(
                  'Exportar Backup',
                  style: TextStyle(
                    color: VanguardColors.textPrimary,
                    fontSize: 15,
                  ),
                ),
                subtitle: const Text(
                  'Copiar código seguro (V2)',
                  style: TextStyle(
                    color: VanguardColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _exportarBackup();
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.file_download_outlined,
                  color: VanguardColors.textPrimary,
                ),
                title: const Text(
                  'Importar Backup',
                  style: TextStyle(
                    color: VanguardColors.textPrimary,
                    fontSize: 15,
                  ),
                ),
                subtitle: const Text(
                  'Restaurar código salvo',
                  style: TextStyle(
                    color: VanguardColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _abrirPainelImportarBackup();
                },
              ),
              const Spacer(),
              const Divider(color: VanguardColors.borderSubtle),
              ListTile(
                leading: const Icon(
                  Icons.delete_forever_rounded,
                  color: VanguardColors.danger,
                ),
                title: const Text(
                  'Apagar todos os dados',
                  style: TextStyle(
                    color: VanguardColors.danger,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _confirmarExclusaoTotal();
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        title: Text(_titulosAbas[_indiceAtual]),
        actions: [
          IconButton(
            tooltip: 'Adicionar sessão manual',
            onPressed: _abrirPainelAdicionarManual,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: PageView(
        controller: _pageController,
        physics: const BouncingScrollPhysics(),
        onPageChanged: (index) {
          setState(() {
            _indiceAtual = index;
          });
        },
        children: [
          TelaCronometro(aoEditarMeta: _abrirConfiguracaoMeta),
          TelaHistorico(aoAdicionarManual: _abrirPainelAdicionarManual),
          const TelaRevisoes(),
          const TelaDesempenho(),
          const TelaMentor(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: VanguardColors.borderSubtle, width: 1),
          ),
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          backgroundColor: VanguardColors.surface1,
          currentIndex: _indiceAtual,
          selectedItemColor: VanguardColors.primary,
          unselectedItemColor: VanguardColors.textMuted,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          selectedFontSize: 12,
          unselectedFontSize: 11,
          onTap: (index) {
            setState(() {
              _indiceAtual = index;
            });
            _pageController.animateToPage(
              index,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeInOut,
            );
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.timer_rounded),
              label: 'Foco',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_rounded),
              label: 'Histórico',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.fact_check_rounded),
              label: 'Revisões',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.query_stats_rounded),
              label: 'Dados',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.auto_awesome_rounded),
              label: 'Mentor',
            ),
          ],
        ),
      ),
    );
  }
}
