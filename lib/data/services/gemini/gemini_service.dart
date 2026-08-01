import 'dart:convert';

import 'package:google_generative_ai/google_generative_ai.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../domain/entities/ai_parsed_expense.dart';
import 'expense_parser.dart';

/// Wraps the Gemini API for the AI expense parsing flow.
///
/// The service is constructed with the user's API key (read from settings)
/// and model name. It exposes a single purpose: turn free-form text into a
/// validated [AiParsedExpense].
class GeminiService {
  GeminiService({
    required String apiKey,
    String model = AppConstants.defaultGeminiModel,
  }) : _model = GenerativeModel(
          model: model,
          apiKey: apiKey,
          generationConfig: GenerationConfig(
            temperature: 0.2,
            responseMimeType: 'application/json',
            responseSchema: ExpenseParser.outputSchema(),
          ),
          systemInstruction: Content.system(ExpenseParser.systemPrompt()),
        );

  final GenerativeModel _model;

  /// Parses [text] into a structured [AiParsedExpense].
  ///
  /// Throws [GeminiKeyMissingException] when no key was provided and
  /// [GeminiException] when the API rejects the request or returns an
  /// unparsable payload.
  Future<AiParsedExpense> parseExpense(String text) async {
    if (text.trim().isEmpty) {
      throw const GeminiException('Empty input text.');
    }
    final trimmed = text.trim().length > AppConstants.aiMaxInputLength
        ? text.trim().substring(0, AppConstants.aiMaxInputLength)
        : text.trim();

    try {
      final response = await _model.generateContent([
        Content.text(ExpenseParser.userPrompt(trimmed)),
      ]);
      final output = response.text;
      if (output == null || output.trim().isEmpty) {
        throw const GeminiException('The model returned an empty response.');
      }
      return AiParsedExpense.fromJson(_decodeJson(output));
    } on GeminiException {
      rethrow;
    } on Exception catch (error) {
      throw GeminiException('Failed to parse the expense with AI.', cause: error);
    }
  }

  /// Robustly decodes the model output into a JSON map.
  ///
  /// Strips accidental markdown code fences before decoding as a defensive
  /// measure even though the prompt forbids them.
  static Map<String, dynamic> _decodeJson(String raw) {
    var text = raw.trim();
    if (text.startsWith('```')) {
      final firstNewline = text.indexOf('\n');
      if (firstNewline != -1) text = text.substring(firstNewline + 1);
      if (text.endsWith('```')) {
        text = text.substring(0, text.length - 3);
      }
    }
    final decoded = jsonDecode(text);
    if (decoded is Map<String, dynamic>) return decoded;
    throw const GeminiException('The model response is not a JSON object.');
  }
}
