# Offline Notes + AI (Week 13 — CI/CD dan Otomatisasi)

Dokumentasi konfigurasi *pipeline* Continuous Integration dan Continuous Delivery (CI/CD) menggunakan **GitHub Actions** (`.github/workflows/flutter-ci.yml`) untuk memeriksa kualitas kode, menjalankan pengujian otomatis, serta menghasilkan artefak rilis Android (`APK` dan `AAB`).

---

## 1. Pemeriksaan & Tahapan Pipeline yang Dijalankan

Workflow berjalan otomatis pada event `push` dan `pull_request` ke branch `main` (serta pemicu manual `workflow_dispatch`) dengan izin minimum `contents: read` dan pembatalan run lama melalui `concurrency`:

| Tahap | Perintah / Action | Fungsi |
| :--- | :--- | :--- |
| **Checkout & SDK** | `actions/checkout@v4`, `subosito/flutter-action@v2` (`stable`) | Mengambil *source code* dan menyiapkan lingkungan Flutter stabil di runner `ubuntu-latest` |
| **Dependensi** | `flutter pub get` | Mengunduh paket sesuai `pubspec.lock` |
| **Cek Format** | `dart format --output=none --set-exit-if-changed .` | Menggagalkan pipeline jika ada file Dart yang belum diformat standar |
| **Analisis Statis** | `flutter analyze --fatal-infos` | Memastikan nol error, nol warning, dan nol info lint |
| **Pengujian Otomatis** | `flutter test --coverage` | Menjalankan seluruh 26 unit test & widget test serta menghasilkan `lcov.info` |
| **Build Android** | `flutter build apk --release` & `flutter build appbundle --release` | Mengompilasi paket uji internal (`app-release.apk`) dan distribusi Play Store (`app-release.aab`) |
| **Unggah Artefak** | `actions/upload-artifact@v4` (`android-builds`) | Menyimpan hasil APK dan AAB selama 7 hari agar dapat diunduh dan ditinjau dari tab Actions |

---

## 2. Versioning & Rencana Versi Berikutnya

* **Versi Saat Ini (`pubspec.yaml`):** `1.1.0+2` (tag rilis: `v1.1.0` pada commit yang lolos seluruh pemeriksaan pipeline).
  * `1` (*Major*): Rilis utama generasi pertama aplikasi Offline Notes + AI.
  * `1` (*Minor*): Penambahan cakupan pengujian otomatis (Week 12) dan otomatisasi pipeline CI/CD (Week 13) yang kompatibel ke belakang.
  * `0` (*Patch*): Belum ada *hotfix* terpisah setelah rilis minor ini.
  * `+2` (*Build Number*): Dinaikkan secara berurutan untuk setiap kandidat paket Android yang diunggah.
* **Rencana Versi Berikutnya:**
  * **`1.1.1+3` (Patch):** Digunakan jika terdapat perbaikan bug minor (misalnya perbaikan UI atau penanganan error sinkronisasi) tanpa perubahan skema data.
  * **`1.2.0+4` (Minor):** Digunakan saat menambahkan fitur baru yang kompatibel, seperti konfigurasi *release signing* produksi atau integrasi backend sinkronisasi jarak jauh.

---

## 3. Risiko Keamanan yang Masih Perlu Ditangani

1. **Signing Rilis Masih Menggunakan Debug Key Bawaan:**
   * Pipeline saat ini membangun `app-release.apk` dan `app-release.aab` tanpa *keystore* produksi khusus. Sebelum distribusi publik atau unggah ke Google Play Console, file `.jks`/`.keystore`, password keystore, dan alias kunci wajib disimpan di **GitHub Actions Secrets** dan diinjeksikan hanya pada workflow rilis yang dibatasi (bukan pada event `pull_request`).
2. **Isolasi Secrets pada Pull Request dari Fork:**
   * GitHub secara bawaan tidak meneruskan repository secrets ke `pull_request` yang berasal dari *fork* eksternal; alur kontribusi tetap harus mempertahankan prinsip *least privilege* (`contents: read`) dan tidak pernah mencetak nilai rahasia ke log build.
3. **Konfigurasi Lingkungan & `--dart-define`:**
   * Parameter yang disuntikkan melalui `--dart-define` (seperti URL endpoint API) terkompilasi ke dalam biner aplikasi dan dapat diekstrak dari APK/AAB, sehingga kunci API privat atau token sensitif tidak boleh ditanamkan di sisi klien maupun di-commit ke repositori.
4. **Validasi Izin Aplikasi & Pengujian Perangkat Nyata:**
   * Lolosnya kompilasi APK/AAB di CI belum memvalidasi izin `AndroidManifest.xml`, perilaku migrasi database SQLite antarversi, maupun kompatibilitas UI pada perangkat fisik.

---

## 4. Bukti Verifikasi Lokal & Eksekusi Pipeline

* **Verifikasi Lokal Sebelum Push:**
  * `dart format --output=none --set-exit-if-changed .` → `Formatted 36 files (0 changed)`
  * `flutter analyze --fatal-infos` → `No issues found!`
  * `flutter test --coverage` → `+26: All tests passed!`
* **Eksekusi GitHub Actions:**
  * Workflow `.github/workflows/flutter-ci.yml` dijalankan pada push ke branch `main` dan menghasilkan artefak `android-builds` (commit `bf0dc5b`, status: **Success**) (`app-release.apk` dan `app-release.aab`) pada tab **Actions** repositori `244107020104-mobile-course`.

---

## 5. Refleksi

1. **Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?**
   * Ketidaksesuaian format kode Dart (`dart format`), peringatan linter maupun potensi bug tipe data (`flutter analyze --fatal-infos`), regresi logika *use case* dan interaksi UI (`flutter test`), serta kegagalan kompilasi Gradle Android (`flutter build apk` / `appbundle`) langsung terdeteksi otomatis sehingga mencegah kode bermasalah masuk ke branch utama.
2. **Informasi apa yang Anda butuhkan untuk menyelidiki build yang gagal?**
   * Nama step yang gagal pada log job `test-and-build` di tab Actions, pesan error lengkap beserta *stack trace* dari Dart/Flutter/Gradle, ID *commit* (`GITHUB_SHA`) beserta `git diff` perubahan yang memicu run, serta versi Flutter SDK/dependensi yang terpasang pada runner.
3. **Bagian mana yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis?**
   * Peninjauan *Pull Request* (*code review*), pengelolaan serta persetujuan penggunaan *keystore* penandatanganan rilis (*release signing*), pengujian langsung pada perangkat fisik (termasuk skenario upgrade versi dan izin sistem), pengecekan *changelog* serta nomor versi, dan persetujuan akhir publikasi ke Google Play Console.

