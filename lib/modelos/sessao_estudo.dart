// lib/modelos/sessao_estudo.dart

class SessaoEstudo {
  static int _contadorId = 0;

  static const List<String> tiposValidos = [
    'Teoria',
    'Questões',
    'Teoria e Questões',
    'Prática de Redação',
    'Simulado',
  ];

  static bool exigeQuestoes(String? tipo) {
    return tipo == 'Questões' ||
        tipo == 'Teoria e Questões' ||
        tipo == 'Simulado';
  }

  static String gerarId() {
    _contadorId++;
    return '${DateTime.now().microsecondsSinceEpoch}_$_contadorId';
  }

  final String id;
  final String materia;
  final String assunto;
  final String tipoEstudo;
  final String observacoes;
  final int duracaoSegundos;
  final DateTime data;

  final int? totalQuestoes;
  final int? acertos;

  // Sensores de revisão espaçada (24h, 7d, 30d)
  final bool rev24h;
  final bool rev7d;
  final bool rev30d;

  SessaoEstudo({
    String? id,
    required String materia,
    required String assunto,
    required this.tipoEstudo,
    required String observacoes,
    required int duracaoSegundos,
    required this.data,
    this.totalQuestoes,
    this.acertos,
    this.rev24h = false,
    this.rev7d = false,
    this.rev30d = false,
  })  : id = (id == null || id.trim().isEmpty) ? gerarId() : id.trim(),
        materia = materia.trim(),
        assunto = assunto.trim(),
        observacoes = observacoes.trim(),
        duracaoSegundos = duracaoSegundos < 0 ? 0 : duracaoSegundos;

  SessaoEstudo copyWith({
    String? id,
    String? materia,
    String? assunto,
    String? tipoEstudo,
    String? observacoes,
    int? duracaoSegundos,
    DateTime? data,
    int? totalQuestoes,
    bool limparTotalQuestoes = false,
    int? acertos,
    bool limparAcertos = false,
    bool? rev24h,
    bool? rev7d,
    bool? rev30d,
  }) {
    return SessaoEstudo(
      id: id ?? this.id,
      materia: materia ?? this.materia,
      assunto: assunto ?? this.assunto,
      tipoEstudo: tipoEstudo ?? this.tipoEstudo,
      observacoes: observacoes ?? this.observacoes,
      duracaoSegundos: duracaoSegundos ?? this.duracaoSegundos,
      data: data ?? this.data,
      totalQuestoes:
          limparTotalQuestoes ? null : (totalQuestoes ?? this.totalQuestoes),
      acertos: limparAcertos ? null : (acertos ?? this.acertos),
      rev24h: rev24h ?? this.rev24h,
      rev7d: rev7d ?? this.rev7d,
      rev30d: rev30d ?? this.rev30d,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'materia': materia,
        'assunto': assunto,
        'tipoEstudo': tipoEstudo,
        'observacoes': observacoes,
        'duracaoSegundos': duracaoSegundos,
        'data': data.toIso8601String(),
        'totalQuestoes': totalQuestoes,
        'acertos': acertos,
        'rev24h': rev24h,
        'rev7d': rev7d,
        'rev30d': rev30d,
      };

  factory SessaoEstudo.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final parsedData = rawData is String ? DateTime.tryParse(rawData) : null;
    final rawDuracao = json['duracaoSegundos'];
    final duracao = rawDuracao is int
        ? rawDuracao
        : (rawDuracao is num ? rawDuracao.toInt() : 0);

    final rawTotal = json['totalQuestoes'];
    final total = rawTotal is int
        ? rawTotal
        : (rawTotal is num ? rawTotal.toInt() : null);

    final rawAcertos = json['acertos'];
    final acertos = rawAcertos is int
        ? rawAcertos
        : (rawAcertos is num ? rawAcertos.toInt() : null);

    return SessaoEstudo(
      id: json['id'] is String ? json['id'] as String : null,
      materia: json['materia'] is String ? json['materia'] as String : '',
      assunto: json['assunto'] is String ? json['assunto'] as String : '',
      tipoEstudo: json['tipoEstudo'] is String &&
              (json['tipoEstudo'] as String).trim().isNotEmpty
          ? (json['tipoEstudo'] as String).trim()
          : 'Indefinido',
      observacoes:
          json['observacoes'] is String ? json['observacoes'] as String : '',
      duracaoSegundos: duracao < 0 ? 0 : duracao,
      data: parsedData ?? DateTime.now(),
      totalQuestoes: total,
      acertos: acertos,
      rev24h: json['rev24h'] == true,
      rev7d: json['rev7d'] == true,
      rev30d: json['rev30d'] == true,
    );
  }

  /// Validação estrita para importação de backup (rejeita registros malformados).
  factory SessaoEstudo.fromBackupJson(Map<String, dynamic> json) {
    final materia = json['materia'];
    if (materia is! String || materia.trim().isEmpty) {
      throw const FormatException('Sessão sem campo "materia" válido.');
    }
    final rawData = json['data'];
    if (rawData is! String || DateTime.tryParse(rawData) == null) {
      throw const FormatException('Sessão com campo "data" inválido.');
    }
    final rawDuracao = json['duracaoSegundos'];
    if (rawDuracao != null && rawDuracao is! num) {
      throw const FormatException(
          'Sessão com campo "duracaoSegundos" inválido.');
    }
    return SessaoEstudo.fromJson(json);
  }
}
