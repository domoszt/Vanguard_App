// lib/data/repositories/backup_service.dart
import 'dart:convert';
import '../../modelos/sessao_estudo.dart';

class BackupPayload {
  final int schemaVersion;
  final int? metaDiariaSegundos;
  final List<SessaoEstudo> sessoes;

  const BackupPayload({
    required this.schemaVersion,
    required this.sessoes,
    this.metaDiariaSegundos,
  });
}

class BackupService {
  static const int currentSchemaVersion = 2;

  /// Exporta backup estruturado V2 em Base64 (inclui meta diária e schemaVersion).
  static String exportarBase64({
    required List<SessaoEstudo> sessoes,
    required int metaDiariaSegundos,
  }) {
    final jsonString = exportarJson(
      sessoes: sessoes,
      metaDiariaSegundos: metaDiariaSegundos,
    );
    return base64Encode(utf8.encode(jsonString));
  }

  /// Exporta backup estruturado V2 em JSON UTF-8.
  static String exportarJson({
    required List<SessaoEstudo> sessoes,
    required int metaDiariaSegundos,
  }) {
    final mapa = {
      'schemaVersion': currentSchemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'metaDiariaSegundos': metaDiariaSegundos < 0 ? 0 : metaDiariaSegundos,
      'sessoes': sessoes.map((s) => s.toJson()).toList(),
    };
    return jsonEncode(mapa);
  }

  /// Decodifica e valida estritamente um backup (aceita Base64 V2, JSON V2 ou Base64 legado V1).
  /// Lança [FormatException] se qualquer sessão estiver corrompida ou fora do formato.
  static BackupPayload decodificarEValidar(String entrada) {
    final limpo = entrada.trim();
    if (limpo.isEmpty) {
      throw const FormatException('O código de backup está vazio.');
    }

    String jsonString;
    if (limpo.startsWith('{') || limpo.startsWith('[')) {
      jsonString = limpo;
    } else {
      try {
        jsonString = utf8.decode(base64Decode(limpo));
      } catch (_) {
        throw const FormatException('Código Base64 inválido ou corrompido.');
      }
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(jsonString);
    } catch (_) {
      throw const FormatException('Conteúdo JSON inválido no backup.');
    }

    // Formato V2: objeto com schemaVersion, metaDiariaSegundos e sessoes
    if (decoded is Map<String, dynamic>) {
      final rawSessoes = decoded['sessoes'];
      if (rawSessoes is! List) {
        throw const FormatException('Backup V2 sem lista de sessões válida.');
      }
      final sessoes = _validarListaSessoes(rawSessoes);
      final rawMeta = decoded['metaDiariaSegundos'];
      final int? meta = rawMeta is num ? rawMeta.toInt().clamp(0, 86400 * 7) : null;
      final version = decoded['schemaVersion'] is int
          ? decoded['schemaVersion'] as int
          : currentSchemaVersion;
      return BackupPayload(
        schemaVersion: version,
        metaDiariaSegundos: meta,
        sessoes: sessoes,
      );
    }

    // Formato legado V1: List<String> onde cada item é uma string JSON de SessaoEstudo
    if (decoded is List) {
      final sessoes = _validarListaSessoes(decoded);
      return BackupPayload(
        schemaVersion: 1,
        metaDiariaSegundos: null,
        sessoes: sessoes,
      );
    }

    throw const FormatException('Formato de backup não reconhecido.');
  }

  static List<SessaoEstudo> _validarListaSessoes(List<dynamic> lista) {
    final resultado = <SessaoEstudo>[];
    for (final item in lista) {
      Map<String, dynamic> mapa;
      if (item is Map<String, dynamic>) {
        mapa = item;
      } else if (item is String) {
        final inner = jsonDecode(item);
        if (inner is! Map<String, dynamic>) {
          throw const FormatException(
              'Item de sessão inválido dentro do backup.');
        }
        mapa = inner;
      } else {
        throw const FormatException(
            'Estrutura de sessão inválida dentro do backup.');
      }
      resultado.add(SessaoEstudo.fromBackupJson(mapa));
    }
    return resultado;
  }
}
