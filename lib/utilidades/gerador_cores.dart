// lib/utilidades/gerador_cores.dart
import 'package:flutter/material.dart';

class GeradorCores {
  /// Paleta ampliada com 28 cores vibrantes e bem distintas, otimizadas para Dark Mode.
  static const List<Color> _paleta = [
    Color(0xFF4DA6FF), // 0: Azul Celeste
    Color(0xFF00E5FF), // 1: Ciano Elétrico
    Color(0xFF1DE9B6), // 2: Turquesa Neon
    Color(0xFF69F0AE), // 3: Menta Vibrante
    Color(0xFF81C784), // 4: Verde Esmeralda
    Color(0xFFB2FF59), // 5: Verde Limão
    Color(0xFFDCE775), // 6: Lima Claro
    Color(0xFFFFEE58), // 7: Amarelo Solar
    Color(0xFFFFD54F), // 8: Dourado
    Color(0xFFFFB74D), // 9: Âmbar
    Color(0xFFFF8A65), // 10: Laranja Coral
    Color(0xFFFF7043), // 11: Laranja Forte
    Color(0xFFFF5252), // 12: Vermelho Vivo
    Color(0xFFE57373), // 13: Vermelho Suave
    Color(0xFFFF4081), // 14: Rosa Choque
    Color(0xFFF06292), // 15: Rosa Médio
    Color(0xFFF48FB1), // 16: Rosa Claro
    Color(0xFFE040FB), // 17: Magenta
    Color(0xFFBA68C8), // 18: Orquídea
    Color(0xFFCE93D8), // 19: Lavanda
    Color(0xFF9575CD), // 20: Violeta
    Color(0xFF7C4DFF), // 21: Roxo Profundo
    Color(0xFF7986CB), // 22: Índigo
    Color(0xFF536DFE), // 23: Azul Royal
    Color(0xFF40C4FF), // 24: Azul Piscina
    Color(0xFF26A69A), // 25: Verde-Azulado
    Color(0xFFFFCA28), // 26: Mostarda Brilhante
    Color(0xFFBCAAA4), // 27: Bronze Claro
  ];

  static Color obterCor(String materia) {
    final chave = materia.trim().toLowerCase();
    if (chave.isEmpty) return _paleta[0];

    // Hash FNV-1a 32-bit para melhor distribuição entre as 28 cores
    int hash = 0x811c9dc5;
    for (int i = 0; i < chave.length; i++) {
      hash ^= chave.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7fffffff;
    }

    return _paleta[hash % _paleta.length];
  }
}
