// lib/data/repositories/config_repository.dart
import 'package:shared_preferences/shared_preferences.dart';

abstract class ConfigRepository {
  Future<int> carregarMetaDiaria();
  Future<void> salvarMetaDiaria(int segundos);
}

class SharedPreferencesConfigRepository implements ConfigRepository {
  static const String chaveMetaDiaria = 'meta_diaria_segundos';

  SharedPreferences? _prefs;

  SharedPreferencesConfigRepository();

  SharedPreferencesConfigRepository.comPrefs(this._prefs);

  Future<SharedPreferences> _obterPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  @override
  Future<int> carregarMetaDiaria() async {
    final prefs = await _obterPrefs();
    final valor = prefs.getInt(chaveMetaDiaria) ?? 0;
    return valor < 0 ? 0 : valor;
  }

  @override
  Future<void> salvarMetaDiaria(int segundos) async {
    final prefs = await _obterPrefs();
    await prefs.setInt(chaveMetaDiaria, segundos < 0 ? 0 : segundos);
  }
}
