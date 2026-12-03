import '../config/app_config.dart';
import 'gemini_question_service.dart';
import 'mock_question_service.dart';
import 'question_service.dart';

/// Ponto único para escolher a fonte de perguntas.
QuestionService createQuestionService({required bool useMock}) {
  if (useMock) return MockQuestionService();
  return GeminiQuestionService(
    apiKey: AppConfig.geminiApiKey,
    model: AppConfig.geminiModel,
    proxyUrl: AppConfig.geminiProxyUrl,
  );
}
