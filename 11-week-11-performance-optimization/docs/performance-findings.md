# Performance Profiling & Audit Findings (Week 11)

## 1. Baseline Profiling Results (Before Optimization)

Pengujian dilakukan menggunakan build `--profile` (`app-profile.apk`) pada perangkat fisik Android dengan koneksi **Flutter DevTools** (`Engine: Impeller`):

- **Target Frame Budget (60 FPS):** `16.67 ms` per frame
- **Total Jank Frames Tercatat:** `2 frames` melampaui budget (`> 16.67 ms`)
- **Bottleneck Frame Terparah (`Frame #234`):**
  - **Status:** `Raster Jank Detected`
  - **UI Thread (Paint):** `0.9 ms`
  - **Raster Thread:** `28.8 ms` (melampaui batas 16.67 ms sebesar `+12.13 ms`)
- **Baseline Memory (Dart Heap):** `12.0 MB` saat idle di halaman utama
- **Bukti Screenshot:** `screenshots/before-profile.png`

---

## 2. Daftar Masalah Performa & Memori yang Ditemukan

### Masalah 1: Full-Screen Widget Rebuild & Async Re-evaluation saat Pencarian
- **Lokasi:** `lib/features/notes/presentation/pages/notes_page.dart` dan `lib/features/notes/presentation/providers/notes_providers.dart`
- **Penyebab:**
  1. `NotesPage` melakukan `ref.watch` terhadap `filteredNotesProvider`, `dirtyCountProvider`, dan `searchQueryProvider` langsung di root `build()`, sehingga setiap perubahan state memicu rebuild penuh pada `Scaffold`, `AppBar`, `TextField`, dan `FloatingActionButton`.
  2. `filteredNotesProvider` menggunakan `FutureProvider` untuk operasi sinkron (`filterNotesByTitle`), sehingga setiap ketikan huruf di kotak pencarian memicu state `AsyncLoading` sesaat dan alokasi `Future` baru.
  3. Item di dalam `ListView.builder` belum dipisahkan menjadi widget khusus dengan `RepaintBoundary` serta `prototypeItem`/`itemExtent` untuk membantu kalkulasi layout saat scrolling cepat.
- **Rencana Solusi:**
  - Ubah `filteredNotesProvider` menjadi `Provider<AsyncValue<List<Note>>>` yang memfilter secara sinkron di memori tanpa siklus `AsyncLoading` berulang.
  - Pecah bagian `AppBar` (badge dirty), bagian daftar catatan (`_NotesListSection`), dan item kartu (`_NoteItemTile` dibungkus `RepaintBoundary`) menggunakan `Consumer` / `select()` terisolasi agar hanya subtree terkait yang rebuild.

### Masalah 2: Re-opening Koneksi SQLite & Query Redundan Tanpa Repository Cache
- **Lokasi:** `lib/data/local/db.dart`, `lib/features/notes/data/repositories/note_repository_impl.dart`, dan `lib/features/notes/presentation/providers/notes_providers.dart`
- **Penyebab:**
  1. `openNotesDb()` memanggil `openDatabase(...)` setiap kali operasi database dijalankan tanpa caching instance `Future<Database>`.
  2. `NoteRepositoryImpl` belum menerapkan *in-memory cache* untuk hasil `fetchNotes()`, sehingga setiap invalidasi provider langsung membaca ulang ke disk SQLite.
  3. `dirtyCountProvider` menjalankan query terpisah `SELECT COUNT(*) FROM notes WHERE dirty = 1` secara paralel dengan `notesProvider`, padahal daftar `notes` sudah memuat flag `dirty` setiap catatan.
- **Rencana Solusi:**
  - Simpan singleton `Future<Database>? _cachedDb` pada `openNotesDb()` (dengan parameter opsional untuk tetap mendukung isolasi unit/widget test).
  - Tambahkan *in-memory cache* (`_cachedNotes`) pada `NoteRepositoryImpl` yang otomatis di-invalidate hanya saat terjadi mutasi (`addNote`, `deleteNote`, `markAllSynced`).
  - Turunkan `dirtyCountProvider` langsung dari `notesProvider` menggunakan `.select()` di memori tanpa query SQLite tambahan.

### Masalah 3: Memory Leak pada `TextEditingController` & Rebuild Berlebih di `ChatScreen`
- **Lokasi:** `lib/features/notes/presentation/pages/notes_page.dart` dan `lib/features/chat_screen.dart`
- **Penyebab:**
  1. `titleController` dan `bodyController` di `NotesPage._showAddDialog()`, serta `keyController` di `ChatScreen._showApiKeyDialog()`, dialokasikan lokal tanpa pemanggilan `.dispose()` saat dialog ditutup.
  2. Pada `ChatScreen`, `ref.listen` memanggil `_scrollToBottom()` di setiap perubahan state (termasuk saat hanya `isLoading` atau `errorMessage` yang berubah), dan `build()` memanggil `ref.watch(chatProvider)` secara menyeluruh sehingga seluruh layar ikut rebuild saat indikator loading berubah.
- **Rencana Solusi:**
  - Ekstrak dialog ke `StatefulWidget` terpisah (`_AddNoteDialog` dan `_ApiKeyDialog`) yang memanggil `.dispose()` secara eksplisit di lifecycle `dispose()`.
  - Gunakan `ref.watch(chatProvider.select(...))` pada `ChatScreen` agar daftar pesan (`messages`) dan indikator loading (`isLoading`) terisolasi, serta jalankan `_scrollToBottom()` hanya ketika `next.messages.length > (previous?.messages.length ?? 0)`.

### Masalah 4: Pemanggilan `SharedPreferences.getInstance()` Berulang & Startup Blocking
- **Lokasi:** `lib/data/prefs.dart` dan `lib/main.dart`
- **Penyebab:**
  1. `PrefsRepository` menunggu `SharedPreferences.getInstance()` di setiap pemanggilan metode.
  2. `main()` melakukan `await prefsRepo.markOpenedNow()` sebelum `runApp()`, menambah jeda pada frame pertama aplikasi (*cold start*).
- **Rencana Solusi:**
  - Cache instance `Future<SharedPreferences>` di `PrefsRepository` dan jalankan `markOpenedNow()` secara non-blocking (`unawaited`) setelah inisialisasi binding.
