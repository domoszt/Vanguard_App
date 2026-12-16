// lib/core/utils/formatadores.dart

class Formatadores {
  static String relogio(int segundosTotais) {
    final seguros = segundosTotais < 0 ? 0 : segundosTotais;
    final horas = seguros ~/ 3600;
    final minutos = (seguros % 3600) ~/ 60;
    final segundos = seguros % 60;
    return '${horas.toString().padLeft(2, '0')}:'
        '${minutos.toString().padLeft(2, '0')}:'
        '${segundos.toString().padLeft(2, '0')}';
  }

  static String duracaoCurta(int segundosTotais) {
    final seguros = segundosTotais < 0 ? 0 : segundosTotais;
    if (seguros == 0) return '0m';
    final horas = seguros ~/ 3600;
    final minutos = (seguros % 3600) ~/ 60;
    final segundos = seguros % 60;
    if (horas > 0) return '${horas}h ${minutos}m';
    if (minutos > 0) return '${minutos}m';
    return '${segundos}s';
  }

  static DateTime zerarHorario(DateTime data) {
    return DateTime(data.year, data.month, data.day);
  }

  /// Subtrai dias usando aritmética de calendário (seguro contra Horário de Verão / DST).
  static DateTime subtrairDias(DateTime data, int dias) {
    return DateTime(data.year, data.month, data.day - dias);
  }

  static String inicialDoDia(int weekday) {
    const dias = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];
    if (weekday < 1 || weekday > 7) return '?';
    return dias[weekday - 1];
  }

  static String dataCurta(DateTime data) {
    return '${data.day.toString().padLeft(2, '0')}/'
        '${data.month.toString().padLeft(2, '0')}/'
        '${data.year}';
  }

  static String normalizarChave(String texto) {
    return texto.trim().toLowerCase();
  }

  static String plural(int quantidade, String singular, String pluralTexto) {
    return '$quantidade ${quantidade == 1 ? singular : pluralTexto}';
  }
}
