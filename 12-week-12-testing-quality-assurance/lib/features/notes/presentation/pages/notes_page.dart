import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../pages/settings_page.dart';
import '../../../chat_screen.dart';
import '../../domain/entities/note.dart';
import '../providers/notes_providers.dart';

class NotesPage extends ConsumerWidget {
  const NotesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline Notes + AI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            tooltip: 'Asisten AI',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChatScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Pengaturan',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              );
            },
          ),
          const Center(child: _DirtyBadge()),
          IconButton(
            key: const Key('sync_notes_button'),
            icon: const Icon(Icons.sync),
            tooltip: 'Sync Notes',
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              messenger.showSnackBar(
                const SnackBar(content: Text('Menyinkronkan data...')),
              );
              final syncResult = await ref.read(syncNotesProvider).call();
              ref.invalidate(notesProvider);
              if (context.mounted) {
                final message = syncResult.failure?.message ??
                    '${syncResult.syncedCount} catatan berhasil disinkronkan!';
                messenger.showSnackBar(
                  SnackBar(content: Text(message)),
                );
              }
            },
          ),
        ],
      ),
      body: const Column(
        children: [
          _NotesSearchField(),
          Expanded(child: _NotesListSection()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('add_note_fab'),
        child: const Icon(Icons.add),
        onPressed: () => _showAddDialog(context),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => const _AddNoteDialog(),
    );
  }
}

class _DirtyBadge extends ConsumerWidget {
  const _DirtyBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dirtyAsync = ref.watch(dirtyCountProvider);
    return dirtyAsync.when(
      data: (count) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: count > 0 ? Colors.orange : Colors.green,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'Dirty: $count',
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ),
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}

class _NotesSearchField extends ConsumerWidget {
  const _NotesSearchField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        key: const Key('search_field'),
        decoration: const InputDecoration(
          hintText: 'Cari berdasarkan judul',
          prefixIcon: Icon(Icons.search),
          border: OutlineInputBorder(),
        ),
        onChanged: ref.read(searchQueryProvider.notifier).setQuery,
      ),
    );
  }
}

class _NotesListSection extends ConsumerWidget {
  const _NotesListSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredAsync = ref.watch(filteredNotesProvider);
    final isQueryEmpty = ref.watch(
      searchQueryProvider.select((q) => q.trim().isEmpty),
    );

    return filteredAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
      data: (notes) {
        if (notes.isEmpty) {
          return Center(
            child: Text(
              isQueryEmpty
                  ? 'Belum ada catatan.'
                  : 'Catatan tidak ditemukan',
            ),
          );
        }
        return ListView.builder(
          itemCount: notes.length,
          itemBuilder: (context, index) {
            final note = notes[index];
            return RepaintBoundary(
              key: ValueKey(note.id ?? '${note.title}_$index'),
              child: _NoteItemTile(note: note),
            );
          },
        );
      },
    );
  }
}

class _NoteItemTile extends ConsumerWidget {
  const _NoteItemTile({required this.note});

  final Note note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      title: Text(note.title),
      subtitle: Text(note.body),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(
              Icons.auto_awesome,
              size: 20,
              color: Colors.blueAccent,
            ),
            tooltip: 'Tanya AI tentang catatan ini',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatScreen(
                    initialNoteContext: '${note.title}: ${note.body}',
                  ),
                ),
              );
            },
          ),
          note.dirty
              ? const Chip(
                  label: Text(
                    'Belum sync',
                    style: TextStyle(fontSize: 10),
                  ),
                  backgroundColor: Colors.amberAccent,
                )
              : const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 20,
                ),
        ],
      ),
      onLongPress: () async {
        final noteId = note.id;
        if (noteId != null) {
          await ref.read(noteRepositoryProvider).deleteNote(noteId);
          ref.invalidate(notesProvider);
        }
      },
    );
  }
}

class _AddNoteDialog extends ConsumerStatefulWidget {
  const _AddNoteDialog();

  @override
  ConsumerState<_AddNoteDialog> createState() => _AddNoteDialogState();
}

class _AddNoteDialogState extends ConsumerState<_AddNoteDialog> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _saveNote() async {
    final result = await ref.read(addNoteProvider).call(
          title: _titleController.text,
          body: _bodyController.text,
        );
    if (!mounted) return;

    if (result.failure != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.failure!.message)),
      );
    } else {
      ref.invalidate(notesProvider);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Catatan'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('note_title_field'),
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Judul'),
          ),
          TextField(
            key: const Key('note_body_field'),
            controller: _bodyController,
            decoration: const InputDecoration(labelText: 'Isi'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('save_note_button'),
          onPressed: _saveNote,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
