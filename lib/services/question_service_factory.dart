import '../config/app_config.dart';
import 'groq_question_service.dart';
import 'mock_question_service.dart';
import 'question_history.dart';
import 'question_service.dart';

/// Ponto único para escolher a fonte de perguntas: Groq ou as perguntas
/// offline do modo teste.
QuestionService createQuestionService({required bool useMock}) {
  if (useMock) return MockQuestionService();
  return GroqQuestionService(
    apiUrl: AppConfig.apiUrl,
    apiKey: AppConfig.groqApiKey,
    model: AppConfig.groqModel,
    history: QuestionHistory(),
  );
}
