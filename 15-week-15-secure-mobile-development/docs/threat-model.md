# Threat Model — Offline Notes (`week5_offline_notes`)

- **Nama:** Mochamad Reza Firdaus
- **NIM:** 244107020104
- **Kelas:** TI-2F
- **Standar Acuan:** OWASP Mobile Top 10 (2024)

---

## 1. Empat Pertanyaan Dasar Threat Modeling

1. **Apa yang sedang kita bangun?**  
   Aplikasi pencatat offline berbasis Flutter (`week5_offline_notes`) yang menyimpan catatan secara lokal menggunakan SQLite (`sqflite`), menyimpan preferensi pengguna di `SharedPreferences`, menyimpan API key layanan AI di `flutter_secure_storage`, serta mengirim permintaan HTTPS ke endpoint AI eksternal dan telemetri Firebase.
2. **Apa saja yang bisa salah?**  
   - API key layanan AI bocor atau disalahgunakan akibat penyimpanan/validasi yang lemah (**M1**, **M9**).
   - Database catatan lokal terekstrak melalui pencadangan ADB/cloud Android (**M8**, **M9**).
   - Komunikasi jaringan disadap melalui downgrade HTTP *cleartext* atau sertifikat tidak tepercaya (**M5**).
   - Tombol uji *fatal crash* di halaman pengaturan ikut terbawa ke build rilis dan memicu *denial of service* pada pengguna (**M8**).
   - Seluruh isi catatan dikirim tanpa batas ukuran ke API eksternal dan pesan error mentah membocorkan detail internal (**M4**, **M6**).
3. **Apa yang akan kita lakukan terhadap risiko tersebut?**  
   Menonaktifkan backup Android (`allowBackup="false"`), memblokir lalu lintas *cleartext* melalui `network_security_config.xml`, membatasi fitur debug/crash dengan `kDebugMode`, mengekstrak antarmuka `ApiKeyStore` berbasis Android Keystore (`AndroidOptions()`), membatasi panjang konteks AI (`maxContextChars = 2000`), serta memverifikasinya dengan unit test dan analisis statis.
4. **Apakah mitigasi kita sudah cukup memadai?**  
   Ya, seluruh risiko tingkat tinggi dan menengah telah dimitigasi dan diuji melalui `flutter analyze --fatal-infos` serta `flutter test`. Dua risiko rendah yang tersisa dicatat secara eksplisit pada `docs/risk-register.md`.

---

## 2. Inventaris Aset & Klasifikasi Data

| ID Aset | Nama Aset | Lokasi / Komponen | Klasifikasi | Dampak jika Kompromis |
| :--- | :--- | :--- | :--- | :--- |
| **AST-01** | API Key Layanan AI | `flutter_secure_storage` (`ApiKeyStore`) | Rahasia / Kredensial | Penyalahgunaan kuota & tagihan API |
| **AST-02** | Database Catatan Lokal | SQLite (`sqflite` di direktori privat) | Internal / Pribadi | Kebocoran catatan pribadi pengguna |
| **AST-03** | Koneksi API AI & Telemetri | `http` client & Firebase SDK | Publik / Terenkripsi | Modifikasi data *in-transit* (MitM) |
| **AST-04** | Stabilitas Build Rilis | `SettingsPage` (`kDebugMode` guard) | Operasional | Aplikasi crash jika tombol uji terbuka |
| **AST-05** | Payload Konteks Catatan | `AiService.sanitizeContext()` | Sensitif / Privasi | Eksposur data berlebih ke pihak ketiga |

---

## 3. Pemetaan Ancaman (OWASP Mobile Top 10 — 2024)

| ID Ancaman | Kategori OWASP (2024) | Skenario Ancaman | Tingkat Risiko Awal | ID Kontrol |
| :--- | :--- | :--- | :--- | :--- |
| **THR-01** | M1: *Improper Credential Usage* | Input API key kosong/tidak valid atau akses penyimpanan kunci tanpa abstraksi uji | Tinggi | `SEC-004` |
| **THR-02** | M8: *Security Misconfiguration* | Backup aplikasi Android aktif secara default memungkinkan ekstraksi data lokal | Tinggi | `SEC-001` |
| **THR-03** | M5: *Insecure Communication* | Koneksi HTTP *cleartext* tidak diblokir eksplisit oleh kebijakan jaringan OS | Sedang | `SEC-002` |
| **THR-04** | M8: *Security Misconfiguration* | Tombol `FirebaseCrashlytics.instance.crash()` dapat diakses pengguna pada mode rilis | Tinggi | `SEC-003` |
| **THR-05** | M6: *Inadequate Privacy Controls* & M4 | Pengiriman seluruh isi catatan tanpa batas karakter & kebocoran pesan error mentah | Sedang | `SEC-005` |
