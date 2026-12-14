import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

abstract interface class ApiKeyStore {
  Future<String?> readApiKey();
  Future<void> saveApiKey(String key);
  Future<void> deleteApiKey();
}

class SecureApiKeyStore implements ApiKeyStore {
  SecureApiKeyStore([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;
  static const String _keyName = 'ai_api_key';

  @override
  Future<String?> readApiKey() => _storage.read(key: _keyName);

  @override
  Future<void> saveApiKey(String key) async {
    final cleanKey = key.trim();
    if (cleanKey.isEmpty) {
      throw ArgumentError('API key tidak boleh kosong.');
    }
    await _storage.write(key: _keyName, value: cleanKey);
  }

  @override
  Future<void> deleteApiKey() => _storage.delete(key: _keyName);
}

class AiService {
  final ApiKeyStore _keyStore;
  final http.Client _client;

  static const int maxContextChars = 2000;
  static const Duration _requestTimeout = Duration(seconds: 20);

  static const List<String> _models = [
    'gemini-4-hydrogen',
    'gemini-3.5-flash-lite',
    'gemini-4-neon',
  ];

  AiService({
    ApiKeyStore? keyStore,
    FlutterSecureStorage? storage,
    http.Client? client,
  })  : _keyStore = keyStore ?? SecureApiKeyStore(storage),
        _client = client ?? http.Client();

  Future<String?> getApiKey() => _keyStore.readApiKey();

  Future<String> saveApiKey(String key) async {
    final cleanKey = key.trim();
    await _keyStore.saveApiKey(cleanKey);
    return cleanKey;
  }

  Future<void> deleteApiKey() => _keyStore.deleteApiKey();

  String _sanitizeContext(String rawContext) {
    final trimmed = rawContext.trim();
    if (trimmed.length <= maxContextChars) return trimmed;
    return '${trimmed.substring(0, maxContextChars)}... [dipotong untuk minimisasi data]';
  }

  Future<String> ask(String question, {String? contextData}) async {
    final cleanQuestion = question.trim();
    if (cleanQuestion.isEmpty) {
      throw Exception('Pertanyaan tidak boleh kosong.');
    }

    final apiKey = await getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('API key belum disetel. Masukkan API key pada menu AI.');
    }

    const systemPrompt =
        'Kamu adalah asisten pintar untuk aplikasi Offline Notes. '
        'Bantu pengguna merangkum ide atau menjawab pertanyaan dengan ramah, '
        'padat, dan dalam Bahasa Indonesia. Jangan membocorkan data sensitif.';

    final sanitizedContext = (contextData != null && contextData.trim().isNotEmpty)
        ? _sanitizeContext(contextData)
        : null;

    final fullPrompt = sanitizedContext != null
        ? '$systemPrompt\n\nKonteks Catatan:\n$sanitizedContext\n\nPertanyaan: $cleanQuestion'
        : '$systemPrompt\n\nPertanyaan: $cleanQuestion';

    final requestBody = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': fullPrompt},
          ],
        },
      ],
      'generationConfig': {'maxOutputTokens': 500},
    });

    int? lastStatusCode;

    for (final model in _models) {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
      );

      try {
        final response = await _client
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': apiKey,
              },
              body: requestBody,
            )
            .timeout(_requestTimeout);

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

        lastStatusCode = response.statusCode;
        if (kDebugMode) {
          debugPrint('[AiService] Model $model gagal (HTTP $lastStatusCode)');
        }

        if (response.statusCode == 503 || response.statusCode == 404) {
          continue;
        }
        break;
      } on TimeoutException {
        throw Exception('Permintaan ke layanan AI melebihi batas waktu.');
      }
    }

    if (lastStatusCode == 401 || lastStatusCode == 403) {
      throw Exception('Autentikasi AI ditolak. Periksa kembali API key Anda.');
    }
    throw Exception(
      'Layanan AI sedang tidak tersedia${lastStatusCode != null ? ' (kode $lastStatusCode)' : ''}.',
    );
  }
}
