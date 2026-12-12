import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class AiService {
  final FlutterSecureStorage _storage;
  final http.Client _client;

  static const List<String> _models = [
    'gemini-4-hydrogen',
    'gemini-3.5-flash-lite',
    'gemini-4-neon',
  ];

  AiService({FlutterSecureStorage? storage, http.Client? client})
      : _storage = storage ?? const FlutterSecureStorage(),
        _client = client ?? http.Client();

  Future<String?> getApiKey() async {
    return await _storage.read(key: 'ai_api_key');
  }

  Future<String> saveApiKey(String key) async {
    final cleanKey = key.trim();
    await _storage.write(key: 'ai_api_key', value: cleanKey);
    return cleanKey;
  }

  Future<void> deleteApiKey() async {
    await _storage.delete(key: 'ai_api_key');
  }

  Future<String> ask(String question, {String? contextData}) async {
    final apiKey = await getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API key belum disetel. Masukkan API key pada menu AI.');
    }

    final systemPrompt =
        'Kamu adalah asisten pintar untuk aplikasi Offline Notes. '
        'Bantu pengguna merangkum ide atau menjawab pertanyaan dengan ramah, '
        'padat, dan dalam Bahasa Indonesia. Jangan membocorkan data sensitif.';

    final fullPrompt = contextData != null && contextData.isNotEmpty
        ? '$systemPrompt\n\nKonteks Catatan:\n$contextData\n\nPertanyaan: $question'
        : '$systemPrompt\n\nPertanyaan: $question';

    final requestBody = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': fullPrompt}
          ]
        }
      ],
      'generationConfig': {
        'maxOutputTokens': 500,
      }
    });

    String lastDetail = 'Server sibuk';

    for (final model in _models) {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
      );

      final response = await _client.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': apiKey,
        },
        body: requestBody,
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final candidates = data['candidates'] as List?;
        if (candidates != null && candidates.isNotEmpty) {
          final content = candidates[0]['content'];
          final parts = content['parts'] as List?;
          if (parts != null && parts.isNotEmpty) {
            return parts[0]['text'] as String;
          }
        }
        return 'AI memberikan respons kosong.';
      }

      lastDetail = 'Status code ${response.statusCode}';
      try {
        final err = jsonDecode(response.body);
        if (err['error'] != null && err['error']['message'] != null) {
          lastDetail = '${response.statusCode}: ${err['error']['message']}';
        }
      } catch (_) {}

      // Jika 503 (high demand) atau 404, lanjut ke model cadangan berikutnya
      if (response.statusCode == 503 || response.statusCode == 404) {
        continue;
      }

      throw Exception('Gagal memanggil AI API ($lastDetail)');
    }

    throw Exception('Gagal memanggil AI API ($lastDetail)');
  }
}
