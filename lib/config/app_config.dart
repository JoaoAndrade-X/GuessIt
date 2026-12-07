/// Configuração lida em tempo de compilação via `--dart-define`.
///
/// Exemplo:
/// ```
/// flutter run --dart-define-from-file=env.json   (recomendado)
/// flutter run --dart-define=GROQ_API_KEY=xxxx
/// flutter run --dart-define=USE_MOCK_QUESTIONS=true
/// ```
///
/// Produção: use só `API_URL` (o backend em `backend/` guarda a chave).
/// `GROQ_API_KEY` é para desenvolvimento: qualquer chave embutida no
/// binário pode ser extraída.
class AppConfig {
  const AppConfig._();

  /// Endereço do backend (Cloudflare Worker), ex.:
  /// https://guessit-api.seu-usuario.workers.dev — tem prioridade sobre a
  /// chave.
  static const String apiUrl = String.fromEnvironment('API_URL');

  /// Só para desenvolvimento. Chave gratuita: https://console.groq.com/keys
  static const String groqApiKey = String.fromEnvironment('GROQ_API_KEY');

  static const String groqModel = String.fromEnvironment(
    'GROQ_MODEL',
    defaultValue: 'openai/gpt-oss-120b',
  );

  /// Valor inicial do "Modo teste" (perguntas offline, sem gastar cota).
  static const bool useMockQuestions = bool.fromEnvironment(
    'USE_MOCK_QUESTIONS',
  );

  static bool get hasRemoteConfig => apiUrl.isNotEmpty || groqApiKey.isNotEmpty;
}
