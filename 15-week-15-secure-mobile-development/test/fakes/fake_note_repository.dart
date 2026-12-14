import 'package:week5_offline_notes/core/failures.dart';
import 'package:week5_offline_notes/features/notes/domain/entities/note.dart';
import 'package:week5_offline_notes/features/notes/domain/repositories/note_repository.dart';

class FakeNoteRepository implements NoteRepository {
  FakeNoteRepository({
    List<Note>? initialNotes,
    this.fetchFailure,
    this.addFailure,
    this.deleteFailure,
    this.syncFailure,
  }) : _notes = List<Note>.from(initialNotes ?? const []);

  final List<Note> _notes;
  Failure? fetchFailure;
  Failure? addFailure;
  Failure? deleteFailure;
  Failure? syncFailure;

  int _nextId = 1;

  List<Note> get currentNotes => List<Note>.unmodifiable(_notes);

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async {
    if (fetchFailure != null) {
      return (notes: const <Note>[], failure: fetchFailure);
    }
    return (notes: List<Note>.unmodifiable(_notes), failure: null);
  }

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    if (addFailure != null) {
      return (note: null, failure: addFailure);
    }
    final created = Note(
      id: _nextId++,
      title: title,
      body: body,
      updatedAt: DateTime(2026, 12, 14, 15, 0),
      dirty: true,
    );
    _notes.insert(0, created);
    return (note: created, failure: null);
  }

  @override
  Future<Failure?> deleteNote(int id) async {
    if (deleteFailure != null) {
      return deleteFailure;
    }
    _notes.removeWhere((n) => n.id == id);
    return null;
  }

  @override
  Future<({int count, Failure? failure})> countDirty() async {
    if (fetchFailure != null) {
      return (count: 0, failure: fetchFailure);
    }
    final count = _notes.where((n) => n.dirty).length;
    return (count: count, failure: null);
  }

  @override
  Future<Failure?> markAllSynced() async {
    if (syncFailure != null) {
      return syncFailure;
    }
    for (var i = 0; i < _notes.length; i++) {
      final n = _notes[i];
      if (n.dirty) {
        _notes[i] = Note(
          id: n.id,
          title: n.title,
          body: n.body,
          updatedAt: n.updatedAt,
          dirty: false,
        );
      }
    }
    return null;
  }
}
