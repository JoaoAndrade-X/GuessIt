import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/question.dart';

/// Envia ao backend a denúncia de uma pergunta gerada por IA (exigência da
/// Google Play para conteúdo gerado por IA). Sem backend configurado, apenas
/// registra no console.
class ReportService {
  ReportService({String? apiUrl, http.Client? client})
    : _apiUrl = apiUrl ?? AppConfig.apiUrl,
      _client = client ?? http.Client();

  final String _apiUrl;
  final http.Client _client;

  static const reasons = [
    'Resposta errada',
    'Pergunta confusa',
    'Conteúdo ofensivo ou impróprio',
  ];

  /// Retorna `true` se a denúncia foi entregue.
  Future<bool> report(Question question, String reason) async {
    if (_apiUrl.isEmpty) return false;
    try {
      final uri = Uri.parse(
        '${_apiUrl.replaceFirst(RegExp(r'/+$'), '')}/report',
      );
      final response = await _client
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'motivo': reason,
              'pergunta': question.pergunta,
              'resposta': question.resposta,
              'unidade': question.unidade,
            }),
          )
          .timeout(const Duration(seconds: 15));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
