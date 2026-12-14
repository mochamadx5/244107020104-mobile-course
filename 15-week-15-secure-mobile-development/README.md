# Week 15 — Secure Mobile Development (`week5_offline_notes`)

- **Nama:** Mochamad Reza Firdaus
- **NIM:** 244107020104
- **Kelas:** TI-2F
- **Mata Kuliah:** Pemrograman Mobile
- **Direktori Proyek:** `15-week-15-secure-mobile-development`
- **Repositori:** [`mochamadx5/244107020104-mobile-course`](https://github.com/mochamadx5/244107020104-mobile-course)

---

## 1. Tujuan & Ruang Lingkup

Praktikum Week 15 berfokus pada penerapan prinsip *Secure Mobile Development* pada aplikasi Flutter **Offline Notes** (`week5_offline_notes`) dengan mengacu pada kerangka **OWASP Mobile Top 10 (2024)**. Ruang lingkup pengerjaan meliputi:

1. **Threat Modeling & Risk Management:** Pemetaan aset, jalur serangan, tingkat keparahan, dan keputusan risiko sisa pada [`docs/threat-model.md`](docs/threat-model.md), [`docs/security-review.md`](docs/security-review.md), dan [`docs/risk-register.md`](docs/risk-register.md).
2. **Code & Configuration Hardening:** Perbaikan menyeluruh pada konfigurasi manifest Android, kebijakan jaringan, penyimpanan kredensial AI, validasi/minimisasi konteks data, serta pembatasan fitur diagnostik debug.
3. **Security Testing & Supply Chain Audit:** Pengujian unit dan uji negatif terisolasi (`test/security_hardening_test.dart`), analisis statis (`flutter analyze --fatal-infos`), dan audit dependensi (`flutter pub outdated`).

---

## 2. Rincian Implementasi *Hardening*

Berikut adalah rincian perbaikan keamanan (`SEC-001` s.d. `SEC-005`) yang diterapkan pada kode sumber dan konfigurasi proyek:

### A. Konfigurasi Backup & Keamanan Jaringan Android (`SEC-001` & `SEC-002`)
- **Kategori OWASP:** M8 (*Security Misconfiguration*), M9 (*Insecure Data Storage*), M5 (*Insecure Communication*)
- **File Terkait:**
  - `android/app/src/main/AndroidManifest.xml`
  - `android/app/src/main/res/xml/network_security_config.xml`
- **Kondisi Sebelumnya:** Aplikasi mengizinkan pencadangan otomatis Android secara default (`allowBackup` tidak disetel) sehingga database catatan lokal (`sqflite`) berisiko diekstrak, serta belum memblokir lalu lintas HTTP tidak terenkripsi (*cleartext*) secara eksplisit di level OS.
- **Perbaikan yang Diterapkan:**
  1. Menambahkan `android:allowBackup="false"` dan `android:fullBackupContent="false"` pada tag `<application>` di `AndroidManifest.xml`.
  2. Menambahkan `android:usesCleartextTraffic="false"` dan `android:networkSecurityConfig="@xml/network_security_config"`.
  3. Membuat `network_security_config.xml` dengan `cleartextTrafficPermitted="false"` dan membatasi `<trust-anchors>` hanya pada sertifikat resmi sistem (`<certificates src="system" />`).

```xml
<!-- android/app/src/main/res/xml/network_security_config.xml -->
<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <base-config cleartextTrafficPermitted="false">
        <trust-anchors>
            <certificates src="system" />
        </trust-anchors>
    </base-config>
</network-security-config>
```

---

### B. Pembatasan Fitur Debug & Crash Test pada Build Rilis (`SEC-003`)
- **Kategori OWASP:** M8 (*Security Misconfiguration*)
- **File Terkait:** `lib/pages/settings_page.dart`
- **Kondisi Sebelumnya:** Bagian *Beta Monitoring & Telemetry (v1.2.0+3)* beserta tombol **Uji Fatal Crash** (`FirebaseCrashlytics.instance.crash()`) tampil secara terbuka di halaman Pengaturan tanpa pengecekan mode kompilasi, sehingga berisiko dipicu oleh pengguna pada versi rilis.
- **Perbaikan yang Diterapkan:** Membungkus seluruh bagian diagnostik, pengiriman event uji, dan tombol *fatal crash* di `SettingsPage` menggunakan guard konstanta waktu-kompilasi `if (kDebugMode)` dari `package:flutter/foundation.dart`, sehingga kode dan antarmuka pengujian tersebut otomatis dihilangkan pada build rilis (`--release`).

---

### C. Abstraksi Penyimpanan Kredensial AI & Proteksi Keystore (`SEC-004`)
- **Kategori OWASP:** M1 (*Improper Credential Usage*), M9 (*Insecure Data Storage*)
- **File Terkait:** `lib/ai/ai_service.dart`
- **Kondisi Sebelumnya:** `AiService` bergantung langsung pada instance konkret `FlutterSecureStorage()` tanpa antarmuka abstraksi untuk pengujian otomatis, serta tidak memiliki validasi input kosong atau batas waktu (*timeout*) saat menghubungi endpoint API.
- **Perbaikan yang Diterapkan:**
  1. Mengekstrak antarmuka `ApiKeyStore` dan implementasi `SecureApiKeyStore` menggunakan `FlutterSecureStorage(aOptions: AndroidOptions())` yang memanfaatkan enkripsi kunci **RSA-OAEP** dan **AES-GCM** berbasis Android Keystore.
  2. Menambahkan validasi `ArgumentError` saat penyimpanan API key kosong atau hanya berisi spasi, serta memastikan `deleteApiKey()` menghapus kredensial secara bersih.
  3. Menambahkan batas waktu permintaan HTTP (`_requestTimeout = Duration(seconds: 20)`) guna mencegah proses menggantung (*hanging request*).

---

### D. *Data Minimization* Konteks Catatan & Sanitasi Pesan Error (`SEC-005`)
- **Kategori OWASP:** M6 (*Inadequate Privacy Controls*), M4 (*Insufficient Input/Output Validation*)
- **File Terkait:** `lib/ai/ai_service.dart`
- **Kondisi Sebelumnya:** Seluruh isi catatan (`contextData`) dikirim tanpa batas panjang ke layanan AI pihak ketiga, dan pesan error JSON mentah dari respons server diteruskan langsung ke antarmuka pengguna.
- **Perbaikan yang Diterapkan:**
  1. Menerapkan fungsi `sanitizeContext()` dengan batas maksimal `maxContextChars = 2000` karakter untuk menerapkan prinsip *data minimization*.
  2. Menormalisasi pesan pengecualian ke UI (misalnya membedakan status autentikasi `401/403` dan *timeout* secara ramah pengguna) tanpa membocorkan payload error mentah ke tampilan produksi, sementara log detail dibatasi hanya saat `kDebugMode`.

---

### E. Opsi *Code Obfuscation* & Pemisahan Simbol Debug (Release Hardening)
Untuk meminimalkan risiko *reverse engineering* (OWASP M7: *Insufficient Binary Protections*) saat membangun artefak rilis, proyek dikonfigurasi agar siap dikompilasi menggunakan flag obfuscation Dart dan pemisahan simbol:

```bash
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

---

## 3. Verifikasi & Pengujian Keamanan

### Ringkasan Skenario Pengujian (`test/security_hardening_test.dart`)
1. **Siklus Hidup Kredensial:** Memverifikasi `saveApiKey()`, `getApiKey()`, dan `deleteApiKey()` menggunakan `FakeApiKeyStore` terisolasi.
2. **Uji Negatif Kredensial Kosong:** Memastikan `saveApiKey('   ')` melempar `ArgumentError`.
3. **Uji Negatif Tanpa API Key:** Memastikan pemanggilan `ask()` tanpa API key gagal secara terkendali sebelum melakukan panggilan jaringan.
4. **Uji Negatif Pertanyaan Kosong:** Memastikan input pertanyaan kosong ditolak sebelum diproses.
5. **Uji *Data Minimization*:** Memastikan teks konteks catatan sepanjang 2.500 karakter otomatis dipotong sesuai batas aman `2.000` karakter.

### Bukti Tangkapan Layar (`screenshots/`)

1. **Analisis Statis (`flutter analyze --fatal-infos`)** — Bebas error maupun peringatan (*No issues found*):
   ![Flutter Analyze](screenshots/01-flutter-analyze.png)

2. **Unit & Security Testing (`flutter test`)** — Seluruh skenario pengujian keamanan lulus:
   ![Flutter Test](screenshots/02-flutter-test.png)

3. **Audit Supply Chain Dependensi (`flutter pub outdated`)** — `flutter_secure_storage` berada pada versi terbaru tanpa ketertinggalan patch keamanan:
   ![Flutter Pub Outdated](screenshots/03-pub-outdated.png)

---

## 4. Dokumen Manajemen Risiko

Seluruh artefak analisis keamanan dan keputusan risiko tersimpan di direktori `docs/`:
- [`docs/threat-model.md`](docs/threat-model.md) — Pemetaan aset, klasifikasi data, ancaman, dan tingkat risiko awal.
- [`docs/security-review.md`](docs/security-review.md) — Laporan detail 5 temuan audit (`SEC-001` s.d. `SEC-005`), bukti kode, dampak, dan status mitigasi.
- [`docs/risk-register.md`](docs/risk-register.md) — Matriks status mitigasi akhir dan daftar risiko sisa (*residual risk*) yang diterima beserta justifikasinya.

---

## 5. AI Challenge: Review Keamanan dengan Verifikasi

### Prompt yang Digunakan (Konteks Disamarkan)
> **Peran:** Reviewer keamanan aplikasi mobile.  
> **Konteks:** Aplikasi Flutter (`week5_offline_notes`), penyimpanan API key memakai `flutter_secure_storage`, HTTP client ke layanan AI eksternal, penyimpanan lokal `sqflite` dan `SharedPreferences`.  
> **Tugas:** Petakan potongan kode `AndroidManifest.xml`, `ai_service.dart`, dan `settings_page.dart` ke OWASP Mobile Top 10 (2024). Berikan kategori, alasan, dampak, dan langkah verifikasi tanpa mengarang API.

### Hasil Verifikasi Manual terhadap Rekomendasi AI
1. **Rekomendasi yang Diterima & Diterapkan:**
   - Menambahkan `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`, dan `network_security_config.xml` (**M5 / M8 / M9**).
   - Membatasi tombol `FirebaseCrashlytics.instance.crash()` di `SettingsPage` dengan `if (kDebugMode)` (**M8**).
   - Mengekstrak antarmuka `ApiKeyStore` agar alur simpan/hapus API key dapat diverifikasi melalui unit test (**M1 / M9**).
2. **Rekomendasi yang Ditolak / Disesuaikan setelah Verifikasi:**
   - **Parameter `AndroidOptions(encryptedSharedPreferences: true)`:** Disesuaikan karena pada `flutter_secure_storage` versi terbaru parameter tersebut telah dihapus dan digantikan secara bawaan oleh enkripsi Android Keystore (`RSA-OAEP` + `AES-GCM`).
   - **Static Certificate Pinning ke `generativelanguage.googleapis.com`:** Ditolak karena sertifikat domain pihak ketiga Google dirotasi di luar kendali pengembang; pinning statis berisiko melumpuhkan fitur AI secara massal saat sertifikat diperbarui.
   - **Enkripsi Penuh SQLite dengan SQLCipher:** Ditunda/diterima sebagai risiko sisa karena catatan bersifat lokal non-finansial dan penambahan pustaka native SQLCipher memperbesar ukuran binary serta kompleksitas migrasi skema.

---

## 6. Refleksi Akhir

1. **Risiko keamanan apa yang paling berdampak pada aplikasi Anda dan mengapa?**  
   Kebocoran API key layanan AI (`M1: Improper Credential Usage`) dan terbukanya tombol *Uji Fatal Crash* pada build rilis (`M8: Security Misconfiguration`). Kebocoran API key dapat menyebabkan penyalahgunaan kuota dan pembengkakan biaya pada akun pemilik kunci, sedangkan tombol crash di halaman pengaturan rilis berdampak langsung pada stabilitas dan ketersediaan aplikasi bagi seluruh pengguna akhir.
2. **Kontrol mana yang gagal atau belum ada, dan bagaimana Anda memprioritaskan perbaikannya?**  
   Kontrol pembatasan antarmuka debug pada halaman pengaturan (`kDebugMode`), konfigurasi larangan backup/cleartext pada `AndroidManifest.xml`, pembatasan ukuran konteks AI, serta abstraksi pengujian `ApiKeyStore` belum tersedia pada versi Week 14. Prioritas perbaikan diurutkan berdasarkan tingkat keparahan dan kemudahan eksploitasi: pertama menutup akses crash rilis di `SettingsPage`, kedua mengunci konfigurasi backup dan jaringan di `AndroidManifest.xml`, dan ketiga memperkeras `AiService` beserta unit test-nya.
3. **Bagian mana dari hasil AI yang Anda tolak setelah verifikasi, dan apa alasannya?**  
   Saran untuk menerapkan *certificate pinning* statis terhadap endpoint `generativelanguage.googleapis.com` ditolak setelah diverifikasi terhadap praktik terbaik keamanan mobile, karena pinning domain pihak ketiga tanpa kontrol atas jadwal rotasi sertifikat berisiko menyebabkan kegagalan koneksi permanen bagi pengguna ketika sertifikat server diperbarui. Selain itu, penggunaan parameter usang `encryptedSharedPreferences: true` juga disesuaikan dengan API terbaru `flutter_secure_storage`.
4. **Risiko sisa apa yang Anda terima, dan dengan justifikasi apa?**  
   Dua risiko sisa yang diterima secara sadar pada [`docs/risk-register.md`](docs/risk-register.md) adalah penyimpanan database `sqflite` lokal tanpa enkripsi tingkat file SQLCipher (`RISK-RES-01`) dan penggunaan validasi sertifikat TLS standar sistem tanpa pinning statis (`RISK-RES-02`). Justifikasinya adalah aplikasi hanya menyimpan catatan pribadi ringan (bukan kredensial perbankan atau data medis), perlindungan sandbox direktori privat Android telah diperkuat dengan `android:allowBackup="false"`, serta keandalan konektivitas jangka panjang ke layanan cloud tetap terjaga.
