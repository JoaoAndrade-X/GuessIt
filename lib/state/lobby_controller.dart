import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../services/player_storage.dart';

/// Estado da tela inicial: lista de jogadores (persistida) e modo teste.
class LobbyController extends ChangeNotifier {
  LobbyController(this._storage) : _players = List.of(_storage.load());

  static const int minPlayers = 2;
  static const int maxPlayers = 12;
  static const int maxNameLength = 20;

  final PlayerStorage _storage;
  final List<String> _players;
  bool _useMock = AppConfig.useMockQuestions || !AppConfig.hasRemoteConfig;

  List<String> get players => List.unmodifiable(_players);
  bool get canStart => _players.length >= minPlayers;
  bool get useMock => _useMock;

  /// Adiciona um jogador. Retorna mensagem de erro ou `null` se ok.
  String? addPlayer(String rawName) {
    final name = rawName.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) return 'Digite um nome.';
    if (name.length > maxNameLength) {
      return 'Use no máximo $maxNameLength caracteres.';
    }
    if (_players.length >= maxPlayers) {
      return 'Máximo de $maxPlayers jogadores.';
    }
    if (_players.any((p) => p.toLowerCase() == name.toLowerCase())) {
      return '"$name" já está na lista.';
    }
    _players.add(name);
    _persist();
    return null;
  }

  void removePlayer(int index) {
    _players.removeAt(index);
    _persist();
  }

  void reorder(int oldIndex, int newIndex) {
    final item = _players.removeAt(oldIndex);
    _players.insert(newIndex, item);
    _persist();
  }

  void setUseMock(bool value) {
    _useMock = value;
    notifyListeners();
  }

  void _persist() {
    notifyListeners();
    _storage.save(_players);
  }
}
