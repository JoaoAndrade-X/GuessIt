/// Configuração lida em tempo de compilação via `--dart-define`.
///
/// Exemplo:
/// ```
/// flutter run --dart-define-from-file=env.json   (recomendado)
/// flutter run --dart-define=GROQ_API_KEY=xxxx
/// flutter run --dart-define=USE_MOCK_QUESTIONS=true
/// ```
///
/// ATENÇÃO: qualquer chave embutida no binário pode ser extraída. Serve para
/// jogar entre amigos; não publique o app com a chave dentro.
class AppConfig {
  const AppConfig._();

  /// Chave gratuita: https://console.groq.com/keys
  static const String groqApiKey = String.fromEnvironment('GROQ_API_KEY');

  static const String groqModel = String.fromEnvironment(
    'GROQ_MODEL',
    defaultValue: 'openai/gpt-oss-120b',
  );

  /// Valor inicial do "Modo teste" (perguntas offline, sem gastar cota).
  static const bool useMockQuestions = bool.fromEnvironment(
    'USE_MOCK_QUESTIONS',
  );

  static bool get hasRemoteConfig => groqApiKey.isNotEmpty;
}
