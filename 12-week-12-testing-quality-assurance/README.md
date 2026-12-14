# Offline Notes + AI (Week 12 — Testing & Quality Assurance)

Dokumentasi pengujian unit, widget, dan integrasi pada aplikasi **Offline Notes + AI** untuk memverifikasi perilaku fitur utama, menjaga kualitas kode, dan mencegah regresi.

---

## 1. Tujuan & Peran `FakeNoteRepository`

File `test/fakes/fake_note_repository.dart` dibuat sebagai pengganti tiruan (*test double*) dari kontrak abstrak `NoteRepository` dengan tujuan:

1. **Isolasi dari SQLite (`sqflite`):** Menyimpan data catatan sementara di memori (`List<Note>`) agar *unit test* dan *widget test* dapat berjalan *headless* di terminal tanpa memerlukan database SQLite fisik, *platform channel*, maupun perangkat/emulator.
2. **Eksekusi Cepat & Deterministik:** Menjamin setiap skenario uji dimulai dari kondisi data yang bersih dan seragam tanpa terpengaruh sisa data pengujian lain.
3. **Simulasi Kegagalan Terkendali (*Error Injection*):** Menyediakan properti `fetchFailure`, `addFailure`, `deleteFailure`, dan `syncFailure` untuk menguji penanganan galat pada *use case* maupun UI tanpa harus merusak database asli.
4. **Validasi Ketergantungan Abstrak:** Memastikan lapisan *domain* dan *presentation* (melalui `noteRepositoryProvider.overrideWithValue`) terlepas sepenuhnya dari detail implementasi penyimpanan lokal.

---

## 2. Daftar Skenario Pengujian

| Kategori | File Pengujian | Jenis Kasus | Skenario Perilaku | Hasil yang Diharapkan |
| :--- | :--- | :--- | :--- | :--- |
| **Unit Test** | `test/unit/notes_usecases_test.dart` | Normal (Sukses) | `AddNote` menyimpan catatan valid dengan spasi berlebih di awal/akhir | Judul & isi di-*trim*, catatan tersimpan dengan `dirty: true`, `failure == null` |
| **Unit Test** | `test/unit/notes_usecases_test.dart` | Kasus Tepi (*Edge Case*) | `AddNote` menerima judul kosong (`""`) atau hanya spasi (`"    "`) | Ditolak dengan `LocalFailure('Judul catatan tidak boleh kosong')` tanpa menulis ke repository |
| **Unit Test** | `test/unit/notes_usecases_test.dart` | Kegagalan (*Error*) | `GetNotes` & `SyncNotes` saat `FakeNoteRepository` mengembalikan `LocalFailure` | Kegagalan diteruskan secara eksplisit dan tidak diubah diam-diam menjadi daftar kosong |
| **Unit Test** | `test/unit/notes_usecases_test.dart` | Normal & Edge Case | `filterNotesByTitle` & `SyncNotes` menyinkronkan catatan `dirty` | Pencarian bersifat *case-insensitive*; proses *sync* mereset status `dirty` menjadi `0` |
| **Widget Test** | `test/widget/notes_page_test.dart` | Kondisi Awal | Membuka `NotesPage` saat daftar catatan kosong | Menampilkan teks `'Belum ada catatan.'` dan indikator `'Dirty: 0'` |
| **Widget Test** | `test/widget/notes_page_test.dart` | Input Tidak Valid | Membuka dialog tambah catatan lalu menekan **Simpan** dengan judul kosong | Muncul `SnackBar` pesan validasi `'Judul catatan tidak boleh kosong'` dan data tidak bertambah |
| **Widget Test** | `test/widget/notes_page_test.dart` | Interaksi Sukses & Filter | Menambah catatan baru lewat dialog, lalu menguji pencarian cocok & tidak cocok | Catatan baru tampil, indikator berubah menjadi `'Dirty: 1'`, dan pencarian memfilter daftar |
| **Widget Test** | `test/widget/notes_page_test.dart` | Kegagalan (*Error*) | `NotesPage` dirender saat `FakeNoteRepository` mengembalikan `LocalFailure` | UI menampilkan pesan galat `'Error: ...'` tanpa *crash* |
| **Integration Test** | `integration_test/app_test.dart` | Alur Utama (*End-to-End*) | Menjalankan `app.main()`, membuka dialog tambah catatan, menyimpan data, lalu mencari judulnya | Catatan tersimpan hingga penyimpanan lokal dan muncul kembali saat difilter di kolom pencarian |

---

## 3. Hasil Eksekusi & Analisis

* **Static Analysis (`flutter analyze`):** `No issues found!` (0 warning, 0 error).
* **Unit & Widget Test (`flutter test --coverage`):** `All tests passed!` (**26/26 tes lulus** mencakup unit test use case, AI service, model, filter pencarian, dan widget test `NotesPage`).
* **Code Coverage (`coverage/lcov.info`):** **27.81% (161/579 baris)**
* **Integration Test (`integration_test/app_test.dart`):** File pengujian integrasi sudah disiapkan dengan `IntegrationTestWidgetsFlutterBinding.ensureInitialized()`, namun belum dieksekusi langsung di perangkat fisik.

---

## 4. Temuan & Kendala

1. **Bug Validasi Dialog Tambah Catatan (Ditemukan & Diperbaiki saat Menulis Widget Test):**
   * Pada implementasi sebelumnya di `_AddNoteDialog`, kondisi `if (_titleController.text.isEmpty) return;` menghentikan proses sebelum memanggil use case `AddNote`. Akibatnya, pengguna yang langsung menekan tombol **Simpan** tanpa mengisi judul tidak mendapatkan umpan balik pesan error. Pengecekan awal tersebut telah dihapus agar validasi terpusat pada `AddNote` dan menampilkan `SnackBar` `'Judul catatan tidak boleh kosong'`.
2. **Kendala Eksekusi Integration Test pada Perangkat:**
   * Pengujian integrasi memerlukan kompilasi penuh APK/instrumen Android melalui Gradle ke perangkat fisik atau emulator (`flutter test integration_test/app_test.dart -d <device_id>`). Karena keterbatasan memori perangkat pengembangan lokal (RAM 4 GB) untuk menjalankan proses *build* Gradle Android secara lokal serta tidak terhubungnya perangkat uji saat sesi pengujian berlangsung, verifikasi dijalankan secara *headless* melalui `flutter test --coverage` menggunakan `FakeNoteRepository`.
   * **Perintah eksekusi integration test pada perangkat:**
     ```bash
     flutter test integration_test/app_test.dart -d <device_id>
     ```

---

## 5. Refleksi

1. **Bug apa yang paling mungkin terlewat tanpa pengujian yang Anda tulis?**
   * *Silent failure* pada validasi input kosong di dialog tambah catatan (tombol **Simpan** tidak memberikan pesan error apa pun saat judul kosong) serta potensi kegagalan pembacaan/penulisan database lokal yang tertelan menjadi daftar kosong tanpa pemberitahuan ke pengguna.
2. **Bagian mana yang perlu fake, dan bagaimana fake itu membuat pengujian lebih konsisten?**
   * Akses penyimpanan lokal SQLite melalui kontrak `NoteRepository` digantikan oleh `FakeNoteRepository` (`test/fakes/fake_note_repository.dart`). Dengan menyimpan data di memori dan menyediakan properti simulasi error (`fetchFailure`, `addFailure`, `syncFailure`), pengujian berjalan deterministik, terisolasi dari sisa data antar-tes, jauh lebih cepat tanpa I/O disk, serta mampu menguji skenario galat database secara terkendali.
3. **Perbedaan nilai yang diberikan pengujian widget dan pengujian integrasi pada fitur Anda?**
   * **Pengujian widget** memverifikasi tampilan komponen UI, status *loading*/*error*, validasi form, dan reaksi interaksi pengguna pada `NotesPage` secara cepat dan terisolasi menggunakan `FakeNoteRepository`. Sementara itu, **pengujian integrasi** memverifikasi keterhubungan seluruh lapisan aplikasi secara nyata (*end-to-end*) mulai dari `main.dart`, manajemen state Riverpod, navigasi dialog, hingga persistensi SQLite asli pada perangkat/emulator.
