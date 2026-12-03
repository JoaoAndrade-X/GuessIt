import 'package:shared_preferences/shared_preferences.dart';

/// Persiste localmente a lista de jogadores da última partida.
class PlayerStorage {
  PlayerStorage(this._prefs);

  static const _key = 'last_players';
  final SharedPreferences _prefs;

  List<String> load() => _prefs.getStringList(_key) ?? const [];

  Future<void> save(List<String> names) => _prefs.setStringList(_key, names);
}
