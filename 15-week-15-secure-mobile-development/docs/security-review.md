# Security Review Report — `week5_offline_notes`

Dokumen ini merangkum hasil audit keamanan kode sumber dan konfigurasi proyek sebelum dan sesudah penerapan *hardening* pada Week 15.

---

## Ringkasan Temuan & Mitigasi

### `SEC-001` — Pencadangan Otomatis Android Masih Diizinkan
- **Kategori OWASP:** M8 (*Security Misconfiguration*), M9 (*Insecure Data Storage*)
- **Tingkat Keparahan:** Tinggi
- **Lokasi:** `android/app/src/main/AndroidManifest.xml`
- **Deskripsi Temuan:** Tag `<application>` tidak mendefinisikan atribut `android:allowBackup="false"`, sehingga data aplikasi dalam direktori privat berpotensi dicadangkan melalui ADB atau layanan cloud.
- **Tindakan Perbaikan:** Menambahkan `android:allowBackup="false"` dan `android:fullBackupContent="false"` pada `AndroidManifest.xml`.
- **Status:** Selesai & Terverifikasi

---

### `SEC-002` — Lalu Lintas Cleartext HTTP Belum Diblokir Eksplisit
- **Kategori OWASP:** M5 (*Insecure Communication*), M8 (*Security Misconfiguration*)
- **Tingkat Keparahan:** Sedang
- **Lokasi:** `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/xml/network_security_config.xml`
- **Deskripsi Temuan:** Konfigurasi jaringan belum menegakkan larangan koneksi HTTP tidak terenkripsi (*cleartext*) secara eksplisit di level sistem operasi.
- **Tindakan Perbaikan:** Menambahkan `android:usesCleartextTraffic="false"` serta file `network_security_config.xml` dengan `cleartextTrafficPermitted="false"` dan trust anchor khusus sertifikat sistem (`<certificates src="system" />`).
- **Status:** Selesai & Terverifikasi

---

### `SEC-003` — Kontrol Debug & Uji Fatal Crash Terbuka di UI Rilis
- **Kategori OWASP:** M8 (*Security Misconfiguration*)
- **Tingkat Keparahan:** Tinggi
- **Lokasi:** `lib/pages/settings_page.dart`
- **Deskripsi Temuan:** Bagian *Beta Monitoring & Telemetry* beserta tombol pemanggil `FirebaseCrashlytics.instance.crash()` dirender tanpa pengecekan mode kompilasi.
- **Tindakan Perbaikan:** Membungkus seluruh widget diagnostik dan aksi uji crash menggunakan guard waktu-kompilasi `if (kDebugMode)` agar otomatis dihilangkan saat build rilis.
- **Status:** Selesai & Terverifikasi

---

### `SEC-004` — Abstraksi Penyimpanan Kredensial & Batas Waktu Jaringan
- **Kategori OWASP:** M1 (*Improper Credential Usage*), M9 (*Insecure Data Storage*)
- **Tingkat Keparahan:** Tinggi
- **Lokasi:** `lib/ai/ai_service.dart`
- **Deskripsi Temuan:** `AiService` bergantung langsung pada instance konkret `FlutterSecureStorage()`, belum memvalidasi input API key kosong/spasi, dan tidak memiliki timeout permintaan HTTP.
- **Tindakan Perbaikan:**
  1. Membuat abstraksi `ApiKeyStore` dan implementasi `SecureApiKeyStore` dengan `AndroidOptions()` (enkripsi RSA-OAEP & AES-GCM Android Keystore).
  2. Menolak penyimpanan API key kosong menggunakan `ArgumentError`.
  3. Menetapkan `_requestTimeout = Duration(seconds: 20)` pada pemanggilan HTTP.
- **Status:** Selesai & Terverifikasi (`test/security_hardening_test.dart`)

---

### `SEC-005` — Pengiriman Konteks Tanpa Batas & Eksposur Error Mentah
- **Kategori OWASP:** M6 (*Inadequate Privacy Controls*), M4 (*Insufficient Input/Output Validation*)
- **Tingkat Keparahan:** Sedang
- **Lokasi:** `lib/ai/ai_service.dart`
- **Deskripsi Temuan:** Konteks catatan dikirim tanpa batas panjang karakter ke endpoint AI dan pesan error mentah dari server dapat diteruskan ke antarmuka pengguna.
- **Tindakan Perbaikan:** Menambahkan `sanitizeContext()` untuk membatasi pengiriman konteks maksimal `2000` karakter (*data minimization*) serta menormalisasi pesan pengecualian UI agar tidak membocorkan detail internal.
- **Status:** Selesai & Terverifikasi (`test/security_hardening_test.dart`)
