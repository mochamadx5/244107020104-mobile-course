import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/presentation/pages/notes_page.dart';
import 'package:week5_offline_notes/features/notes/presentation/providers/notes_providers.dart';

import '../fakes/fake_note_repository.dart';

void main() {
  Widget createTestApp(FakeNoteRepository fakeRepo) {
    return ProviderScope(
      overrides: [noteRepositoryProvider.overrideWithValue(fakeRepo)],
      child: const MaterialApp(home: NotesPage()),
    );
  }

  group('NotesPage Widget Tests', () {
    testWidgets('menampilkan kondisi awal kosong dan badge Dirty: 0', (
      tester,
    ) async {
      final fakeRepo = FakeNoteRepository();

      await tester.pumpWidget(createTestApp(fakeRepo));
      await tester.pumpAndSettle();

      expect(find.text('Offline Notes + AI'), findsOneWidget);
      expect(find.text('Belum ada catatan.'), findsOneWidget);
      expect(find.text('Dirty: 0'), findsOneWidget);
    });

    testWidgets(
      'menampilkan pesan error validasi saat menyimpan judul kosong',
      (tester) async {
        final fakeRepo = FakeNoteRepository();

        await tester.pumpWidget(createTestApp(fakeRepo));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('add_note_fab')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('save_note_button')));
        await tester.pumpAndSettle();

        expect(find.text('Judul catatan tidak boleh kosong'), findsOneWidget);
        expect(fakeRepo.currentNotes, isEmpty);
      },
    );

    testWidgets('menambah catatan valid dan memfilter daftar lewat pencarian', (
      tester,
    ) async {
      final fakeRepo = FakeNoteRepository();

      await tester.pumpWidget(createTestApp(fakeRepo));
      await tester.pumpAndSettle();

      // Buka dialog tambah catatan
      await tester.tap(find.byKey(const Key('add_note_fab')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('note_title_field')),
        'Laporan Praktikum Week 12',
      );
      await tester.enterText(
        find.byKey(const Key('note_body_field')),
        'Pengujian unit, widget, dan integrasi',
      );

      await tester.tap(find.byKey(const Key('save_note_button')));
      await tester.pumpAndSettle();

      expect(find.text('Laporan Praktikum Week 12'), findsOneWidget);
      expect(find.text('Dirty: 1'), findsOneWidget);

      // Uji pencarian dengan kata kunci yang tidak ditemukan
      await tester.enterText(find.byKey(const Key('search_field')), 'XYZ999');
      await tester.pumpAndSettle();
      expect(find.text('Catatan tidak ditemukan'), findsOneWidget);

      // Uji pencarian dengan kata kunci cocok
      await tester.enterText(find.byKey(const Key('search_field')), 'Week 12');
      await tester.pumpAndSettle();
      expect(find.text('Laporan Praktikum Week 12'), findsOneWidget);
    });

    testWidgets(
      'menampilkan pesan error saat repository gagal memuat catatan',
      (tester) async {
        final fakeRepo = FakeNoteRepository(
          initialNotes: [
            Note(id: 1, title: 'Dummy', updatedAt: DateTime(2026, 12, 14)),
          ],
          fetchFailure: const LocalFailure('Database lokal rusak'),
        );

        await tester.pumpWidget(createTestApp(fakeRepo));
        await tester.pumpAndSettle();

        expect(find.textContaining('Database lokal rusak'), findsOneWidget);
      },
    );
  });
}
