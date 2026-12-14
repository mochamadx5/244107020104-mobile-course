import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:week5_offline_notes/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'alur utama: pengguna menambah catatan baru dan mencarinya di daftar',
    (tester) async {
      app.main();
      await tester.pumpAndSettle();

      final uniqueTitle =
          'Integrasi Week 12 ${DateTime.now().millisecondsSinceEpoch}';

      await tester.tap(find.byKey(const Key('add_note_fab')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('note_title_field')),
        uniqueTitle,
      );
      await tester.enterText(
        find.byKey(const Key('note_body_field')),
        'Verifikasi alur end-to-end pada perangkat',
      );

      await tester.tap(find.byKey(const Key('save_note_button')));
      await tester.pumpAndSettle();

      expect(find.text(uniqueTitle), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('search_field')),
        uniqueTitle,
      );
      await tester.pumpAndSettle();

      expect(find.text(uniqueTitle), findsOneWidget);
    },
  );
}
