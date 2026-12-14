# Week 14 — Deployment, App Distribution & Monitoring

- **Nama:** Mochamad Reza Firdaus
- **NIM:** 244107020104
- **Kelas:** TI-2F
- **Mata Kuliah:** Pemrograman Mobile
- **Direktori Proyek:** `14-week-14-deployment-monitoring`
- **Package / Application ID:** `com.example.week5_offline_notes`
- **Versi Rilis:** `1.2.0+4` (Commit `7142f73`)

---

## 1. Ringkasan Implementasi

Pada praktikum Week 14 ini dilakukan proses *build* aplikasi rilis (`.aab` dan `.apk`), distribusi rilis beta ke perangkat fisik, serta pemantauan stabilitas dan telemetri pengguna secara *realtime* menggunakan ekosistem Firebase:

1. **Automated Release Build (GitHub Actions):**
   - Workflow `.github/workflows/week14-release.yml` mengompilasi artefak `week14-app-release-aab` dan `week14-app-release-apk` versi `1.2.0+4`.
2. **Firebase App Distribution:**
   - Distribusi rilis `1.2.0 (4)` pada proyek Firebase **`offline-notes-beta-reza`** dan instalasi langsung ke perangkat penguji (*tester*).
3. **Firebase Crashlytics:**
   - Pencatatan *non-fatal error* (`SettingsPage._sendNonFatalError`) serta pengujian *fatal crash* (`FirebaseCrashlyticsTestCrash`) pada build `1.2.0`.
4. **Google Analytics for Firebase:**
   - Integrasi aliran data Android (Stream ID: `16545352431`) dan pengiriman *custom event* **`beta_feedback_sent`** dari menu Pengaturan aplikasi.

---

## 2. Bukti Pengujian & Monitoring

### A. Build Release GitHub Actions (`1.2.0+4`)
Workflow `Build Week 14 Release (AAB & APK)` berhasil dijalankan dan menghasilkan dua artefak rilis siap distribusi.

![GitHub Actions Release Build](img/01-github-actions-release.png)

### B. Firebase App Distribution
Rilis versi `1.2.0 (4)` berhasil diunggah, diterima, dan diunduh oleh *tester* (`houguy6@gmail.com`).

![Firebase App Distribution](img/02-firebase-app-distribution.png)

### C. Firebase Crashlytics
Laporan *crash* (`p2.run` / `FirebaseCrashlyticsTestCrash`) dan pengecualian *non-fatal* berhasil terekam pada dashboard Crashlytics.

![Firebase Crashlytics](img/03-firebase-crashlytics.png)

### D. Google Analytics Realtime (`beta_feedback_sent`)
Event kustom **`beta_feedback_sent`** beserta event bawaan (`first_open`, `screen_view`, `user_engagement`, `app_exception`) terverifikasi masuk pada **Ringkasan realtime** properti `offline-notes-beta-reza`.

![Google Analytics Realtime](img/04-google-analytics-realtime.png)

---

## 3. Cara Menjalankan & Memverifikasi

```bash
flutter pub get
flutter build apk --release
flutter build appbundle --release
