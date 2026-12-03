/// Configuração lida em tempo de compilação via `--dart-define`.
///
/// Exemplo:
/// ```
/// flutter run --dart-define=GEMINI_API_KEY=xxxx
/// flutter run --dart-define=USE_MOCK_QUESTIONS=true
/// flutter run --dart-define=GEMINI_PROXY_URL=https://meu-backend/perguntas
/// ```
///
/// ATENÇÃO: qualquer chave embutida no binário pode ser extraída. Para
/// produção, prefira `GEMINI_PROXY_URL` apontando para um backend seu que
/// guarda a chave no servidor.
class AppConfig {
  const AppConfig._();

  static const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

  static const String geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-flash-latest',
  );

  /// Se definido, as requisições vão para este endpoint (sem chave no app).
  /// O proxy deve aceitar o mesmo corpo do `generateContent` do Gemini e
  /// devolver a mesma resposta.
  static const String geminiProxyUrl = String.fromEnvironment(
    'GEMINI_PROXY_URL',
  );

  /// Valor inicial do "Modo teste" (perguntas offline, sem gastar cota).
  static const bool useMockQuestions = bool.fromEnvironment(
    'USE_MOCK_QUESTIONS',
  );

  static bool get hasRemoteConfig =>
      geminiApiKey.isNotEmpty || geminiProxyUrl.isNotEmpty;
}
