import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class AiService {
  final FlutterSecureStorage _storage;
  final http.Client _client;

  // Endpoint default Google Gemini API
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

  AiService({FlutterSecureStorage? storage, http.Client? client})
      : _storage = storage ?? const FlutterSecureStorage(),
        _client = client ?? http.Client();

  /// Mengambil API Key dari penyimpanan terenkripsi
  Future<String?> getApiKey() async {
    return await _storage.read(key: 'ai_api_key');
  }

  /// Menyimpan API Key ke secure storage
  Future<void> saveApiKey(String key) async {
    await _storage.write(key: 'ai_api_key', value: key.trim());
  }

  /// Menghapus API Key
  Future<void> deleteApiKey() async {
    await _storage.delete(key: 'ai_api_key');
  }

  /// Mengirim pertanyaan ke Gemini API dengan System Prompt bawaan
  Future<String> ask(String question, {String? contextData}) async {
    final apiKey = await getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API key belum disetel. Masukkan API key pada menu AI.');
    }

    final uri = Uri.parse('$_baseUrl?key=$apiKey');

    // Desain prompt aman: System prompt + Konteks catatan + Pertanyaan pengguna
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
        'temperature': 0.7,
        'maxOutputTokens': 500,
      }
    });

    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json', 'x-goog-api-key': apiKey},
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
    } else if (response.statusCode == 400 || response.statusCode == 403) {
      throw Exception('API Key tidak valid atau kuota terlampaui (Error ${response.statusCode}).');
    } else {
      throw Exception('Gagal memanggil AI API: Status code ${response.statusCode}');
    }
  }
}

