import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart';
import 'package:translator_plus/translator_plus.dart';

import '../helper/global.dart';

class APIs {
  // get answer from OpenAI GPT
  static Future<String> getAnswer(String question) async {
    try {
      final url = Uri.parse('https://api.openai.com/v1/chat/completions');

      final response = await post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-4o-mini',
          'messages': [
            {'role': 'system', 'content': 'Bạn là trợ lý AI thông minh.'},
            {'role': 'user', 'content': question}
          ],
          'max_tokens': 512,
          'temperature': 0.7,
        }),
      );

        if (response.statusCode == 200) {
          final data = jsonDecode(utf8.decode(response.bodyBytes));
          final answer = data['choices'][0]['message']['content'];
          log('res: $answer');
          return answer.trim();
        } else {
          log('OpenAI API error:\n${response.statusCode} ${utf8.decode(response.bodyBytes)}');
          return 'OpenAI API error: ${response.statusCode}\n${utf8.decode(response.bodyBytes)}';
      }
    } catch (e) {
      log('getAnswerOpenAIE: $e');
      return 'Something went wrong (Try again in sometime)';
    }
  }

  static Future<List<String>> searchAiImages(String prompt) async {
    try {
      final res = await get(Uri.parse('https://lexica.art/api/v1/search?q=${Uri.encodeComponent(prompt)}'));
      if (res.statusCode != 200) {
        log('Lexica API error: ${res.statusCode} ${res.body}');
        return [];
      }
      final data = jsonDecode(res.body);
      if (data['images'] == null || data['images'].isEmpty) {
        log('Lexica: No images found for prompt: $prompt');
        return [];
      }
      return List.from(data['images'])
          .map((e) => e['src'].toString())
          .toList();
    } catch (e) {
      log('searchAiImagesE: $e');
      return [];
    }
  }

  // google translate
  static Future<String> googleTranslate({
    required String from,
    required String to,
    required String text,
  }) async {
    try {
      final res = await GoogleTranslator().translate(text, from: from, to: to);
      return res.text;
    } catch (e) {
      log('googleTranslateE: $e ');
      return 'Something went wrong!';
    }
  }
}
