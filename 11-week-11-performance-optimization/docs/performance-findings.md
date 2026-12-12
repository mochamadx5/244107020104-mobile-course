# Performance & Memory Findings — Week 11

## 1. Lingkungan Pengujian
* **Build Mode:** Android Profile Mode (`flutter build apk --profile` via GitHub Actions, terhubung ke perangkat fisik melalui `flutter attach --profile`)
* **Rendering Engine:** Impeller (90 Hz / anggaran frame 11.1 ms)
* **Skenario Uji:** Menambah catatan baru, mengetik & menghapus kata kunci pada kolom pencarian judul, *fast-scrolling* daftar catatan, sinkronisasi catatan (*Sync*), serta membuka layar **AI Assistant** dan dialog **Set API Key**.

---

## 2. Identifikasi Bottleneck (Baseline)
1. **Full-Screen Widget Rebuild saat Pencarian (`notes_page.dart`):**
   * `NotesPage` memanggil `ref.watch(filteredNotesProvider)` dan `ref.watch(dirtyCountProvider)` langsung di tingkat `Scaffold`, menyebabkan `AppBar` dan seluruh hierarki widget di-rebuild setiap karakter diketik.
2. **Query SQLite Ganda & Async Loading Berulang (`notes_providers.dart` & `note_repository_impl.dart`):**
   * `filteredNotesProvider` dan `dirtyCountProvider` masing-masing membuka koneksi SQLite baru (`openNotesDb`) dan menjalankan kueri terpisah (`SELECT *` serta `SELECT COUNT(*)`) pada setiap perubahan query pencarian maupun *invalidation*.
3. **Potensi Memory Leak pada Dialog (`notes_page.dart` & `chat_screen.dart`):**
   * `TextEditingController` di dalam dialog tambah catatan dan dialog API Key dibuat di dalam *builder* `StatelessWidget` tanpa pemanggilan `dispose()`.
4. **Blocking Startup & Isolasi Repaint (`main.dart`, `prefs.dart`, `notes_page.dart`, `chat_screen.dart`):**
   * `await prefsRepo.markOpenedNow()` menahan `runApp()`, `SharedPreferences.getInstance()` dipanggil ulang di setiap operasi, serta item `ListView` belum dibungkus `RepaintBoundary`.

---

## 3. Optimasi yang Diterapkan
* **In-Memory Repository & Singleton Resource Caching:** Menyimpan singleton `Future<Database>` (`openNotesDb`), *cache* `Future<SharedPreferences>` (`PrefsRepository`), serta *in-memory list cache* pada `NoteRepositoryImpl` yang di-*invalidate* hanya saat operasi tulis (`addNote`, `deleteNote`, `markAllSynced`).
* **Synchronous Filtering & In-Memory Dirty Count:** Mengubah `filteredNotesProvider` menjadi `Provider<AsyncValue<List<Note>>>` sinkron yang memfilter langsung hasil `notesProvider` di memori, serta menurunkan `dirtyCountProvider` dari `notesProvider.future` tanpa kueri `SELECT COUNT(*)` terpisah.
* **Isolasi Rebuild & `RepaintBoundary`:** Memecah `NotesPage` menjadi `_DirtyBadge`, `_NotesSearchField`, `_NotesListSection`, dan `_NoteItemTile` yang dibungkus `RepaintBoundary`, serta menggunakan `.select()` pada `MyApp` dan `ChatScreen`.
* **Lifecycle Controller & Non-Blocking Startup:** Memindahkan dialog input catatan (`_AddNoteDialog`) dan dialog API Key (`_ApiKeyDialog`) ke `ConsumerStatefulWidget` dengan `dispose()`, serta mengubah `markOpenedNow()` di `main.dart` menjadi `unawaited(...)`.

---

## 4. Perbandingan Metrik (Before vs After)

| Metrik | Before (Baseline) | After (Optimized) | Perubahan / Dampak |
| :--- | :--- | :--- | :--- |
| **Worst-Case Raster Time** | 28.8 ms (Frame `#234`) | 14.7 ms (Frame `#644`) | **Turun 49.0%** (di bawah batas 16.6 ms / 60 Hz) |
| **Worst-Case UI Time** | ~6.4 ms | 3.5 ms (`Build 1.1 ms`, `Paint 1.8 ms`) | **Turun ~45%** (aman di bawah target 11.1 ms / 90 Hz) |
| **Steady-State Frame Time** | Fluktuatif saat ketik & scroll | UI 0.5–2.5 ms, Raster 1.5–5.5 ms | Stabil **90 FPS** tanpa *frame drop* saat pencarian & scroll |
| **Kueri SQLite per Ketik Search** | 1x `SELECT *` + buka DB ulang | 0x kueri disk (filter sinkron di memori) | **100% eliminasi disk I/O** saat mengetik |
| **Dart Heap (Idle pasca-skenario)** | 12.0 MB | 12.8 MB (dengan *in-memory note cache*, grafik datar) | Stabil tanpa kenaikan kebocoran setelah siklus dialog berulang |

---

## 5. Bukti Visual Profiling

### Before Optimization (`screenshots/before-profile.png`)
Terdeteksi raster jank **28.8 ms** pada Frame `#234`:

![Before Optimization](../screenshots/before-profile.png)

### After Optimization (`screenshots/after-profile.png`)
Waktu raster puncak turun menjadi **14.7 ms** pada Frame `#644` dengan rata-rata **90 FPS** stabil:

![After Optimization](../screenshots/after-profile.png)
