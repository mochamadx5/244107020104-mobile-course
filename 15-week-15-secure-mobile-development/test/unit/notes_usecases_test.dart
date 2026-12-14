import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/add_note.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/filter_notes.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/get_notes.dart';
import 'package:week5_offline_notes/features/notes/domain/usecases/sync_notes.dart';

import '../fakes/fake_note_repository.dart';

void main() {
  group('AddNote UseCase', () {
    test(
      'menyimpan catatan valid dengan judul di-trim dan status dirty true',
      () async {
        final fakeRepo = FakeNoteRepository();
        final addNote = AddNote(fakeRepo);

        final result = await addNote(
          title: '  Rencana Sprint 12  ',
          body: '  Menulis unit dan widget test  ',
        );

        expect(result.failure, isNull);
        expect(result.note, isNotNull);
        expect(result.note!.title, 'Rencana Sprint 12');
        expect(result.note!.body, 'Menulis unit dan widget test');
        expect(result.note!.dirty, isTrue);
        expect(fakeRepo.currentNotes.length, 1);
      },
    );

    test('menolak judul kosong atau hanya spasi (edge case)', () async {
      final fakeRepo = FakeNoteRepository();
      final addNote = AddNote(fakeRepo);

      final emptyResult = await addNote(title: '');
      final spaceResult = await addNote(title: '    ');

      expect(emptyResult.note, isNull);
      expect(emptyResult.failure, isA<LocalFailure>());
      expect(emptyResult.failure!.message, 'Judul catatan tidak boleh kosong');

      expect(spaceResult.note, isNull);
      expect(spaceResult.failure, isA<LocalFailure>());
      expect(fakeRepo.currentNotes, isEmpty);
    });

    test('meneruskan failure jika repository gagal menyimpan', () async {
      final fakeRepo = FakeNoteRepository(
        addFailure: const LocalFailure('Disk penuh'),
      );
      final addNote = AddNote(fakeRepo);

      final result = await addNote(title: 'Catatan Baru');

      expect(result.note, isNull);
      expect(result.failure?.message, 'Disk penuh');
    });
  });

  group('GetNotes & FilterNotes', () {
    test('mengambil daftar catatan dari fake repository', () async {
      final fakeRepo = FakeNoteRepository(
        initialNotes: [
          Note(
            id: 1,
            title: 'Belajar Flutter Test',
            body: 'Unit & Widget',
            updatedAt: DateTime(2026, 12, 14),
            dirty: true,
          ),
        ],
      );
      final getNotes = GetNotes(fakeRepo);

      final result = await getNotes();

      expect(result.failure, isNull);
      expect(result.notes.length, 1);
      expect(result.notes.first.title, 'Belajar Flutter Test');
    });

    test(
      'tidak menyembunyikan error repository menjadi daftar kosong',
      () async {
        final fakeRepo = FakeNoteRepository(
          fetchFailure: const LocalFailure('Koneksi SQLite gagal'),
        );
        final getNotes = GetNotes(fakeRepo);

        final result = await getNotes();

        expect(result.notes, isEmpty);
        expect(result.failure, isA<LocalFailure>());
        expect(result.failure!.message, 'Koneksi SQLite gagal');
      },
    );

    test('memfilter catatan berdasarkan judul secara case-insensitive', () {
      final notes = [
        Note(
          id: 1,
          title: 'Arsitektur Bersih',
          updatedAt: DateTime(2026, 12, 14),
        ),
        Note(
          id: 2,
          title: 'Optimasi Performa',
          updatedAt: DateTime(2026, 12, 14),
        ),
      ];

      expect(filterNotesByTitle(notes, 'performa').length, 1);
      expect(filterNotesByTitle(notes, 'tidak-ada'), isEmpty);
      expect(filterNotesByTitle(notes, '   ').length, 2);
    });
  });

  group('SyncNotes UseCase', () {
    test(
      'menyinkronkan seluruh catatan dirty dan mengubah status menjadi bersih',
      () async {
        final fakeRepo = FakeNoteRepository(
          initialNotes: [
            Note(
              id: 1,
              title: 'Note A',
              updatedAt: DateTime(2026, 12, 14),
              dirty: true,
            ),
            Note(
              id: 2,
              title: 'Note B',
              updatedAt: DateTime(2026, 12, 14),
              dirty: true,
            ),
          ],
        );
        final syncNotes = SyncNotes(fakeRepo);

        final result = await syncNotes();

        expect(result.failure, isNull);
        expect(result.syncedCount, 2);
        expect((await fakeRepo.countDirty()).count, 0);
      },
    );

    test('mengembalikan kegagalan jika proses update sync gagal', () async {
      final fakeRepo = FakeNoteRepository(
        initialNotes: [
          Note(
            id: 1,
            title: 'Note A',
            updatedAt: DateTime(2026, 12, 14),
            dirty: true,
          ),
        ],
        syncFailure: const LocalFailure('Gagal update status sync'),
      );
      final syncNotes = SyncNotes(fakeRepo);

      final result = await syncNotes();

      expect(result.syncedCount, 0);
      expect(result.failure?.message, 'Gagal update status sync');
    });
  });
}
