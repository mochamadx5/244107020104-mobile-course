import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:week5_offline_notes/ai/ai_provider.dart';
import 'package:week5_offline_notes/ai/ai_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AI Service & State Unit Tests', () {
    test(
      '1. Inisialisasi ChatMessage memiliki timestamp dan role yang valid',
      () {
        final msg = ChatMessage(text: 'Halo Gemini', isUser: true);
        expect(msg.text, 'Halo Gemini');
        expect(msg.isUser, isTrue);
        expect(msg.timestamp, isNotNull);
      },
    );

    test(
      '2. ChatState default dimulai dalam kondisi kosong dan tidak loading',
      () {
        final state = ChatState();
        expect(state.messages, isEmpty);
        expect(state.isLoading, isFalse);
        expect(state.errorMessage, isNull);
      },
    );

    test(
      '3. ChatState copyWith memperbarui data pesan dan error dengan benar',
      () {
        final state = ChatState();
        final updated = state.copyWith(
          messages: [ChatMessage(text: 'Respon AI', isUser: false)],
          errorMessage: 'Koneksi terputus',
        );
        expect(updated.messages.length, 1);
        expect(updated.messages.first.text, 'Respon AI');
        expect(updated.errorMessage, 'Koneksi terputus');
      },
    );

    test(
      '4. AiService melempar Exception ramah saat API key belum diatur',
      () async {
        FlutterSecureStorage.setMockInitialValues({});
        final service = AiService();

        expect(
          () async => await service.ask('Halo'),
          throwsA(isA<Exception>()),
        );
      },
    );
  });
}
