# Risk Register — `week5_offline_notes`

Dokumen ini mencatat status akhir seluruh temuan keamanan serta daftar risiko sisa (*residual risk*) yang diterima secara sadar beserta justifikasi teknisnya.

---

## 1. Register Risiko yang Telah Dimitigasi

| ID Risiko | Deskripsi Risiko | Kategori OWASP | Tingkat Awal | Kontrol Mitigasi | Tingkat Akhir | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **SEC-001** | Ekstraksi data aplikasi melalui fitur Android Backup | M8, M9 | Tinggi | `allowBackup="false"` & `fullBackupContent="false"` di `AndroidManifest.xml` | Rendah | Mitigated |
| **SEC-002** | Potensi lalu lintas jaringan HTTP tidak terenkripsi | M5, M8 | Sedang | `usesCleartextTraffic="false"` & `network_security_config.xml` | Rendah | Mitigated |
| **SEC-003** | Tombol uji *fatal crash* tampil pada aplikasi rilis | M8 | Tinggi | Pembatasan komponen diagnostik dengan `if (kDebugMode)` di `settings_page.dart` | Sangat Rendah | Mitigated |
| **SEC-004** | Penyimpanan & validasi kredensial AI kurang terisolasi | M1, M9 | Tinggi | Abstraksi `ApiKeyStore` (`AndroidOptions()`), validasi input, & timeout 20 detik | Rendah | Mitigated |
| **SEC-005** | Pengiriman konteks catatan berlebih & kebocoran pesan error | M4, M6 | Sedang | `sanitizeContext()` maksimal 2.000 karakter & sanitasi pesan error UI | Rendah | Mitigated |

---

## 2. Daftar Risiko Sisa (*Residual Risks*) yang Diterima

| ID Risiko Sisa | Deskripsi Risiko Sisa | Kategori OWASP | Keputusan | Justifikasi Teknis & Operasional |
| :--- | :--- | :--- | :--- | :--- |
| **RISK-RES-01** | Database catatan lokal (`sqflite`) tidak menggunakan enkripsi tingkat file penuh (SQLCipher). | M9: *Insecure Data Storage* | **Accepted** | Catatan yang disimpan bersifat pribadi ringan (bukan data finansial, kata sandi, atau rekam medis). File database sudah terlindungi oleh sandbox direktori privat Android dan `android:allowBackup="false"`, sementara menghindari SQLCipher mencegah pembengkakan ukuran APK dan kompleksitas migrasi skema. |
| **RISK-RES-02** | Koneksi HTTPS ke endpoint AI menggunakan validasi sertifikat sistem standar tanpa *static certificate pinning*. | M5: *Insecure Communication* | **Accepted** | Sertifikat TLS domain pihak ketiga Google (`generativelanguage.googleapis.com`) dirotasi secara berkala di luar kendali pengembang. Penerapan *static pinning* berisiko menyebabkan kegagalan koneksi permanen pada pengguna saat sertifikat diperbarui. Penggunaan `cleartextTrafficPermitted="false"` dan trust anchor sistem sudah memadai. |
