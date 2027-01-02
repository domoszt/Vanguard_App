// lib/telas/tela_mentor.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/vanguard_theme.dart';
import '../data/repositories/mentor_repository.dart';
import '../domain/mentor_insights.dart';
import '../servicos/gemini_mentor_service.dart';
import '../state/estudos_controller.dart';

class TelaMentor extends StatefulWidget {
  const TelaMentor({super.key});

  @override
  State<TelaMentor> createState() => _TelaMentorState();
}

class _TelaMentorState extends State<TelaMentor>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static const List<String> _bancoPerguntas = [
    'Onde estou errando mais questões?',
    'O que devo focar hoje com base nos meus dados?',
    'O que eu mais estudei este mês?',
    'Como está minha constância e minha meta diária?',
    'Qual matéria estou deixando de lado ultimamente?',
    'Quais assuntos estão puxando minha nota para baixo?',
    'Quais revisões atrasadas são mais urgentes agora?',
    'Como está meu equilíbrio entre Teoria e Questões?',
    'Monte minha ordem de prioridades para os próximos 3 dias',
    'Plano rápido para melhorar minha pior matéria',
    'Quais concursos estão previstos ou com edital aberto?',
    'O que mais cai nas provas da minha área?',
    'Como estou indo nos simulados até agora?',
    'Analise minhas observações recentes e aponte padrões',
    'Que ajuste prático devo fazer na minha rotina esta semana?',
    'Faça um raio-x completo do meu mês atual',
  ];

  final Random _random = Random();
  late List<String> _sugestoesAtuais;

  final MentorRepository _repository = MentorRepository();
  final GeminiMentorService _service = GeminiMentorService();
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<MensagemMentor> _mensagens = [];
  List<String> _memorias = [];
  String? _apiKey;
  bool _carregandoInicial = true;
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    _sugestoesAtuais = _sortearSugestoes();
    _carregarEstadoMentor();
  }

  List<String> _sortearSugestoes() {
    final copia = List<String>.from(_bancoPerguntas)..shuffle(_random);
    return copia.take(4).toList();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _carregarEstadoMentor() async {
    final key = await _repository.carregarApiKey();
    final msgs = await _repository.carregarMensagens();
    final mems = await _repository.carregarMemorias();
    if (!mounted) return;
    setState(() {
      _apiKey = key;
      _mensagens = msgs;
      _memorias = mems;
      _carregandoInicial = false;
    });
  }

  Future<void> _enviarPergunta(String textoBruto) async {
    final pergunta = textoBruto.trim();
    if (pergunta.isEmpty || _enviando) return;

    if (_apiKey == null || _apiKey!.isEmpty) {
      _abrirConfiguracaoChave();
      return;
    }

    _inputController.clear();
    final agora = DateTime.now();
    final historicoAnterior = List<MensagemMentor>.from(_mensagens);
    final novaMsgUsuario = MensagemMentor(
      isUsuario: true,
      texto: pergunta,
      timestamp: agora,
    );

    setState(() {
      _mensagens = [..._mensagens, novaMsgUsuario];
      _enviando = true;
    });
    _rolarParaFim();

    try {
      final dossie = MontadorContextoEstudos.montar(
        estudosController.sessoes,
        estudosController.metaDiariaSegundos,
      );
      final resposta = await _service.perguntar(
        apiKey: _apiKey!,
        dossieEstudos: dossie,
        historico: historicoAnterior,
        perguntaAtual: pergunta,
        memoriasUsuario: _memorias,
      );

      final novaMsgIa = MensagemMentor(
        isUsuario: false,
        texto: resposta.texto,
        timestamp: DateTime.now(),
      );

      List<String> memoriasAtualizadas = _memorias;
      bool aprendeuAlgo = false;
      if (resposta.novasMemorias.isNotEmpty) {
        final antes = _memorias.length;
        memoriasAtualizadas =
            await _repository.adicionarMemorias(resposta.novasMemorias);
        aprendeuAlgo = memoriasAtualizadas.length > antes;
      }

      if (!mounted) return;
      setState(() {
        _mensagens = [..._mensagens, novaMsgIa];
        _memorias = memoriasAtualizadas;
      });
      await _repository.salvarMensagens(_mensagens);

      if (aprendeuAlgo && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '🧠 Preferência salva na memória do Mentor!',
              style: TextStyle(
                color: VanguardColors.onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            backgroundColor: VanguardColors.primary,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } on GeminiMentorException catch (e) {
      if (!mounted) return;
      final temSessoes = estudosController.sessoes.isNotEmpty;
      final textoErro = (e.permiteFallbackOffline && temSessoes)
          ? '${e.mensagem}\n\n${GeradorInsightsOffline.gerarResumoFallbackOffline(estudosController.sessoes, estudosController.metaDiariaSegundos)}'
          : e.mensagem;
      setState(() {
        _mensagens = [
          ..._mensagens,
          MensagemMentor(
            isUsuario: false,
            texto: textoErro,
            timestamp: DateTime.now(),
          ),
        ];
      });
      await _repository.salvarMensagens(_mensagens);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _mensagens = [
          ..._mensagens,
          MensagemMentor(
            isUsuario: false,
            texto: 'Não foi possível conectar à IA agora. Tente novamente em instantes.',
            timestamp: DateTime.now(),
          ),
        ];
      });
      await _repository.salvarMensagens(_mensagens);
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
        _rolarParaFim();
      }
    }
  }

  Future<void> _limparConversa() async {
    await _repository.limparMensagens();
    if (!mounted) return;
    setState(() {
      _mensagens = [];
      _sugestoesAtuais = _sortearSugestoes();
    });
  }

  void _rolarParaFim() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _abrirPainelMemorias() {
    final novaMemoriaController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: VanguardColors.surface1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 12,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VanguardTheme.sheetDragHandle(),
                  Row(
                    children: [
                      const Icon(
                        Icons.psychology_rounded,
                        color: VanguardColors.primary,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Memória do Mentor',
                          style: TextStyle(
                            color: VanguardColors.textPrimary,
                            fontSize: 18,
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
                  const Text(
                    'Preferências e objetivos que o Mentor lembra mesmo após o chat limpar em 24h.',
                    style: TextStyle(
                      color: VanguardColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: novaMemoriaController,
                          style: const TextStyle(
                            color: VanguardColors.textPrimary,
                            fontSize: 13,
                          ),
                          decoration: VanguardTheme.inputDecoration(
                            label: 'Adicionar preferência',
                            hint: 'Ex: Meu foco é o concurso da PRF',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Salvar memória',
                        onPressed: () async {
                          final txt = novaMemoriaController.text.trim();
                          if (txt.isEmpty) return;
                          final atualizadas =
                              await _repository.adicionarMemorias([txt]);
                          novaMemoriaController.clear();
                          if (mounted) setState(() => _memorias = atualizadas);
                          setSheetState(() {});
                        },
                        style: IconButton.styleFrom(
                          backgroundColor: VanguardColors.primary,
                          foregroundColor: VanguardColors.onPrimary,
                          minimumSize: const Size(48, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_memorias.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: VanguardTheme.cardDecoration(
                        color: VanguardColors.surface0,
                        radius: 12,
                      ),
                      child: const Text(
                        'Nenhuma memória salva ainda. Conforme você conversar e contar suas preferências ou concurso-alvo, o Mentor aprende automaticamente.',
                        style: TextStyle(
                          color: VanguardColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 260),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: _memorias.length,
                        itemBuilder: (_, idx) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                            decoration: VanguardTheme.cardDecoration(
                              color: VanguardColors.surface0,
                              radius: 10,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _memorias[idx],
                                    style: const TextStyle(
                                      color: VanguardColors.textPrimary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Remover memória',
                                  onPressed: () async {
                                    final atualizadas =
                                        await _repository.removerMemoria(idx);
                                    if (mounted) {
                                      setState(() => _memorias = atualizadas);
                                    }
                                    setSheetState(() {});
                                  },
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: VanguardColors.danger,
                                    size: 19,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      Future.delayed(const Duration(milliseconds: 300), () {
        novaMemoriaController.dispose();
      });
    });
  }

  void _abrirConfiguracaoChave() {
    final keyController = TextEditingController(text: _apiKey ?? '');
    bool ocultarTexto = true;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: VanguardColors.primary),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Chave da IA (Gemini)',
                      style: TextStyle(
                        color: VanguardColors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Para conversar com o Mentor IA (custo R\$ 0):\n'
                      '1. Acesse aistudio.google.com/apikey\n'
                      '2. Crie sua chave gratuita do Google Gemini\n'
                      '3. Cole abaixo — ela fica salva só neste aparelho.',
                      style: TextStyle(
                        color: VanguardColors.textSecondary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: keyController,
                      obscureText: ocultarTexto,
                      style: const TextStyle(
                        color: VanguardColors.textPrimary,
                        fontSize: 13,
                      ),
                      decoration: VanguardTheme.inputDecoration(
                        label: 'Gemini API Key',
                        hint: 'AIza...',
                      ).copyWith(
                        suffixIcon: IconButton(
                          onPressed: () => setDialogState(
                            () => ocultarTexto = !ocultarTexto,
                          ),
                          icon: Icon(
                            ocultarTexto
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: VanguardColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: VanguardColors.textSecondary),
                  ),
                ),
                if (_apiKey != null && _apiKey!.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      await _repository.removerApiKey();
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                      if (!mounted) return;
                      setState(() => _apiKey = null);
                    },
                    child: const Text(
                      'Remover',
                      style: TextStyle(color: VanguardColors.danger),
                    ),
                  ),
                TextButton(
                  onPressed: () async {
                    final novaChave = keyController.text.trim();
                    await _repository.salvarApiKey(novaChave);
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                    if (!mounted) return;
                    setState(() {
                      _apiKey = novaChave.isEmpty ? null : novaChave;
                    });
                    if (novaChave.isNotEmpty) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Chave do Mentor IA salva neste aparelho!',
                            style: TextStyle(
                              color: VanguardColors.onSuccess,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          backgroundColor: VanguardColors.success,
                        ),
                      );
                    }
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
        keyController.dispose();
      });
    });
  }

  Widget _construirBarraTopoDiscreta() {
    final temChave = _apiKey != null && _apiKey!.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
      child: Row(
        children: [
          const Icon(
            Icons.schedule_rounded,
            size: 13,
            color: VanguardColors.textMuted,
          ),
          const SizedBox(width: 5),
          const Expanded(
            child: Text(
              'Conversa temporária • limpa em 24h',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: VanguardColors.textMuted,
                fontSize: 11,
              ),
            ),
          ),
          if (_mensagens.isNotEmpty)
            IconButton(
              tooltip: 'Nova conversa',
              onPressed: _enviando ? null : _limparConversa,
              icon: const Icon(
                Icons.refresh_rounded,
                color: VanguardColors.textSecondary,
                size: 20,
              ),
            ),
          IconButton(
            tooltip: 'Memória do Mentor (${_memorias.length})',
            onPressed: _abrirPainelMemorias,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.psychology_rounded,
                  color: VanguardColors.textSecondary,
                  size: 21,
                ),
                if (_memorias.isNotEmpty)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: VanguardColors.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_memorias.length}',
                        style: const TextStyle(
                          color: VanguardColors.onPrimary,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: temChave ? 'Chave IA configurada' : 'Configurar chave IA',
            onPressed: _abrirConfiguracaoChave,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(
                  Icons.key_rounded,
                  color: VanguardColors.textSecondary,
                  size: 20,
                ),
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: temChave
                          ? VanguardColors.success
                          : VanguardColors.warning,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirBoasVindasLimpa(bool temChave) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.auto_awesome_rounded,
              color: VanguardColors.primary,
              size: 36,
            ),
            const SizedBox(height: 10),
            const Text(
              'Como posso ajudar hoje?',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: VanguardColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Pergunte sobre seus dados de estudo, concursos, editais, datas ou estratégias.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: VanguardColors.textSecondary,
                fontSize: 13,
              ),
            ),
            if (!temChave) ...[
              const SizedBox(height: 16),
              Center(
                child: ElevatedButton.icon(
                  onPressed: _abrirConfiguracaoChave,
                  icon: const Icon(Icons.key_rounded, size: 16),
                  label: const Text('Configurar chave gratuita Gemini'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VanguardColors.primary,
                    foregroundColor: VanguardColors.onPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Sugestões',
                    style: TextStyle(
                      color: VanguardColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => setState(
                    () => _sugestoesAtuais = _sortearSugestoes(),
                  ),
                  icon: const Icon(Icons.shuffle_rounded, size: 14),
                  label: const Text('Outras', style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    foregroundColor: VanguardColors.primary,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _sugestoesAtuais.map((pergunta) {
                return ActionChip(
                  label: Text(pergunta),
                  backgroundColor: VanguardColors.surface1,
                  side: const BorderSide(color: VanguardColors.borderSubtle),
                  labelStyle: const TextStyle(
                    color: VanguardColors.textPrimary,
                    fontSize: 13,
                  ),
                  onPressed: () => _enviarPergunta(pergunta),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _construirListaMensagens() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: _mensagens.length + (_enviando ? 1 : 0),
      itemBuilder: (context, index) {
        if (_enviando && index == _mensagens.length) {
          return Align(
            alignment: Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: VanguardTheme.cardDecoration(radius: 14),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: VanguardColors.primary,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Analisando e pesquisando...',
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

        final msg = _mensagens[index];
        final isUser = msg.isUsuario;
        return Align(
          alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.86,
            ),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: isUser
                ? BoxDecoration(
                    color: VanguardColors.primary,
                    borderRadius: BorderRadius.circular(14),
                  )
                : VanguardTheme.cardDecoration(radius: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isUser)
                  Text(
                    msg.texto,
                    style: const TextStyle(
                      color: VanguardColors.onPrimary,
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
                  _TextoFormatadoMentor(texto: msg.texto),
                if (!isUser) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: msg.texto));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Resposta copiada!',
                              style: TextStyle(
                                color: VanguardColors.onSuccess,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            backgroundColor: VanguardColors.success,
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.copy_rounded,
                              size: 13,
                              color: VanguardColors.textMuted,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Copiar',
                              style: TextStyle(
                                color: VanguardColors.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_carregandoInicial) {
      return const Center(
        child: CircularProgressIndicator(color: VanguardColors.primary),
      );
    }

    final temChave = _apiKey != null && _apiKey!.isNotEmpty;

    return Column(
      children: [
        _construirBarraTopoDiscreta(),
        Expanded(
          child: _mensagens.isEmpty
              ? _construirBoasVindasLimpa(temChave)
              : _construirListaMensagens(),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          decoration: const BoxDecoration(
            color: VanguardColors.surface1,
            border: Border(
              top: BorderSide(color: VanguardColors.borderSubtle),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _inputController,
                  enabled: !_enviando,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _enviarPergunta,
                  style: const TextStyle(
                    color: VanguardColors.textPrimary,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Pergunte sobre estudos, concursos ou dados...',
                    hintStyle: const TextStyle(color: VanguardColors.textMuted),
                    filled: true,
                    fillColor: VanguardColors.surface0,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: VanguardColors.borderSubtle,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: VanguardColors.borderSubtle,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: VanguardColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Enviar pergunta',
                onPressed: _enviando
                    ? null
                    : () => _enviarPergunta(_inputController.text),
                style: IconButton.styleFrom(
                  backgroundColor: VanguardColors.primary,
                  foregroundColor: VanguardColors.onPrimary,
                  minimumSize: const Size(48, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.send_rounded, size: 20),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Renderizador visual de Markdown leve para as respostas do Mentor IA:
/// suporta títulos (`###`), listas (`-`, `*`, `1.`), **negrito**, *itálico*, `destaque` e `---`.
class _TextoFormatadoMentor extends StatelessWidget {
  final String texto;

  const _TextoFormatadoMentor({required this.texto});

  @override
  Widget build(BuildContext context) {
    final linhas = texto.split('\n');
    final blocos = <Widget>[];

    for (int i = 0; i < linhas.length; i++) {
      final linha = linhas[i].trimRight();
      final trim = linha.trim();

      if (trim.isEmpty) {
        if (blocos.isNotEmpty) {
          blocos.add(const SizedBox(height: 6));
        }
        continue;
      }

      if (trim == '---' || trim == '***') {
        blocos.add(
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Divider(color: VanguardColors.borderSubtle, height: 1),
          ),
        );
        continue;
      }

      final matchTitulo = RegExp(r'^#{1,3}\s+(.*)$').firstMatch(trim);
      if (matchTitulo != null) {
        final conteudo = matchTitulo.group(1)!.replaceAll('**', '');
        blocos.add(
          Padding(
            padding: EdgeInsets.only(top: blocos.isEmpty ? 0 : 14, bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 3,
                  height: 14,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: VanguardColors.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: Text(
                    conteudo,
                    style: const TextStyle(
                      color: VanguardColors.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      final matchLista = RegExp(r'^[-*•]\s+(.*)$').firstMatch(trim);
      if (matchLista != null) {
        blocos.add(
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 8, right: 8),
                  child: Icon(
                    Icons.circle,
                    size: 4.5,
                    color: VanguardColors.primary,
                  ),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: _parseInline(matchLista.group(1)!)),
                    style: const TextStyle(
                      color: Color(0xFFDCDCDC),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      final matchNum = RegExp(r'^(\d+\.)\s+(.*)$').firstMatch(trim);
      if (matchNum != null) {
        blocos.add(
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: Text(
                    matchNum.group(1)!,
                    style: const TextStyle(
                      color: VanguardColors.primary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.5,
                    ),
                  ),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: _parseInline(matchNum.group(2)!)),
                    style: const TextStyle(
                      color: Color(0xFFDCDCDC),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      blocos.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text.rich(
            TextSpan(children: _parseInline(trim)),
            style: const TextStyle(
              color: Color(0xFFDCDCDC),
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocos,
    );
  }

  List<InlineSpan> _parseInline(String texto) {
    final spans = <InlineSpan>[];
    final regex = RegExp(r'(\*\*(.+?)\*\*|\*(.+?)\*|`(.+?)`)');
    int ultimo = 0;

    for (final m in regex.allMatches(texto)) {
      if (m.start > ultimo) {
        spans.add(TextSpan(text: texto.substring(ultimo, m.start)));
      }
      if (m.group(2) != null) {
        spans.add(
          TextSpan(
            text: m.group(2),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: VanguardColors.textPrimary,
            ),
          ),
        );
      } else if (m.group(3) != null) {
        spans.add(
          TextSpan(
            text: m.group(3),
            style: const TextStyle(
              fontStyle: FontStyle.italic,
              color: VanguardColors.textSecondary,
            ),
          ),
        );
      } else if (m.group(4) != null) {
        spans.add(
          TextSpan(
            text: ' ${m.group(4)} ',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: VanguardColors.primary,
              backgroundColor: VanguardColors.primary.withValues(alpha: 0.14),
            ),
          ),
        );
      }
      ultimo = m.end;
    }

    if (ultimo < texto.length) {
      spans.add(TextSpan(text: texto.substring(ultimo)));
    }
    return spans;
  }
}
