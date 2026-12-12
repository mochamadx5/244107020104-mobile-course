# Offline Notes + AI (Week 11 — Performance & Memory Optimization)

Aplikasi catatan luring (*offline-first*) berbasis **Flutter**, **Riverpod**, **SQLite (`sqflite`)**, dan integrasi **Gemini AI** yang telah dioptimasi untuk performa rendering (90 FPS) dan efisiensi memori.

## Ringkasan Optimasi Week 11
1. **Database, Preferences & Repository Caching:** Singleton koneksi SQLite (`openNotesDb`), *cache* `SharedPreferences`, serta *in-memory cache* pada `NoteRepositoryImpl` dengan invalidasi otomatis pada operasi tulis.
2. **Synchronous In-Memory Search & Dirty Counter:** Pencarian judul (`filteredNotesProvider`) dan penghitungan status *dirty* (`dirtyCountProvider`) dievaluasi langsung dari *state* `notesProvider` di memori tanpa membuka ulang database.
3. **Widget Rebuild Isolation & `RepaintBoundary`:** Pemisahan sub-widget (`_DirtyBadge`, `_NotesSearchField`, `_NotesListSection`, `_NoteItemTile`), penggunaan `.select()` di Riverpod, serta `RepaintBoundary` per item daftar catatan dan gelembung chat.
4. **Memory Leak Prevention & Non-Blocking Startup:** Pembersihan `TextEditingController` melalui `dispose()` pada `_AddNoteDialog` dan `_ApiKeyDialog`, serta inisialisasi `markOpenedNow()` secara non-blocking menggunakan `unawaited`.

## Hasil Pengukuran (Profile Mode — Impeller 90 Hz)
* **Worst-Case Raster Frame:** Turun dari **28.8 ms** (`screenshots/before-profile.png`) menjadi **14.7 ms** (`screenshots/after-profile.png`) — membaik **49.0%**.
* **Worst-Case UI Frame:** **3.5 ms** (`Build: 1.1 ms`, `Paint: 1.8 ms`), jauh di bawah anggaran 11.1 ms (90 FPS).
* **Dart Heap Memory:** Stabil di **12.8 MB** setelah skenario pengujian penuh tanpa kebocoran memori pada dialog.

Detail lengkap analisis dan langkah reproduksi tersedia di [`docs/performance-findings.md`](docs/performance-findings.md).

### Bukti Profiling (Before vs After)
| Before (`screenshots/before-profile.png`) | After (`screenshots/after-profile.png`) |
| :---: | :---: |
| ![Before](screenshots/before-profile.png) | ![After](screenshots/after-profile.png) |

## Verifikasi Lokal
```bash
flutter pub get
flutter analyze
flutter test
```
