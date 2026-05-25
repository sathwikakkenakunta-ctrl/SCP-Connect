import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiService {
  GeminiService({GenerativeModel? model})
      : _model = model ??
            GenerativeModel(
              model: 'gemini-2.5-flash',
              apiKey: dotenv.env['GEMINI_API_KEY'] ?? '',
            );

  final GenerativeModel _model;

  Future<String> analyzeStudentResult(String resultData) async {
    final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
    if (apiKey.trim().isEmpty) {
      throw GeminiServiceException(
        'Gemini API key is missing. Add GEMINI_API_KEY to .env.',
      );
    }

    final cleanedData = resultData.trim();
    if (cleanedData.isEmpty) {
      throw GeminiServiceException('No result data was found on this page.');
    }

    final prompt = '''
Analyze this diploma student result and return:
- CGPA
- SGPA
- Total Credits
- Number of Backlogs
- Cleared Subjects
- Failed Subjects
- Performance Summary
- Academic Suggestions

Return clean structured text.
Keep the written analysis concise. Performance Summary and Academic Suggestions together must be no more than 7 short lines.
Use these exact labels when possible:
CGPA:
SGPA:
Total Credits:
Number of Backlogs:
Cleared Subjects:
Failed Subjects:
Performance Summary:
Academic Suggestions:

Student result data:
$cleanedData
''';

    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text?.trim();
      if (text == null || text.isEmpty) {
        throw GeminiServiceException(
          'Gemini returned an empty analysis. Try refreshing the result page.',
        );
      }
      return text;
    } catch (error) {
      if (error is GeminiServiceException) {
        rethrow;
      }
      throw GeminiServiceException(
        'Unable to analyze the result right now. Please check your internet connection and try again.',
        cause: error,
      );
    }
  }
}

class GeminiServiceException implements Exception {
  GeminiServiceException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}
