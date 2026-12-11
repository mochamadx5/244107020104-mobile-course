# Week 10 — AI Feature Integration (Offline Notes + Gemini API)

**Nama:** Mochamad Reza Firdaus  
**NIM:** 244107020104  
**Kelas:** TI-2F (D-IV Teknik Informatika — Politeknik Negeri Malang)  

---

## 1. Deskripsi Fitur
Aplikasi **Offline Notes** diperluas dengan fitur **AI Notes Assistant** yang terintegrasi dengan **Google Gemini API** untuk membantu pengguna meringkas catatan maupun menjawab pertanyaan secara kontekstual dalam Bahasa Indonesia.

### Komponen Utama yang Diimplementasikan:
- **`AiService` (`lib/services/ai_service.dart`):** Mengelola komunikasi HTTP ke endpoint `generativelanguage.googleapis.com` menggunakan header autentikasi `x-goog-api-key`, *system prompt* terstruktur, pengelolaan konteks catatan, serta mekanisme *automatic model fallback* (`gemini-4-hydrogen` → `gemini-3.5-flash-lite` → `gemini-4-neon`) saat terjadi lonjakan trafik (`HTTP 503`).
- **Penyimpanan Kunci Aman (`flutter_secure_storage`):** API Key Google AI Studio tidak pernah di-*hardcode* di dalam kode sumber maupun repositori Git, melainkan diinput melalui dialog pengaturan dan disimpan secara terenkripsi di perangkat.
- **Fallback & Error Handling:** Menangani kondisi API Key kosong, tidak valid, jaringan terputus, maupun server sibuk dengan dialog informatif tanpa membuat aplikasi *crash*.
- **Unit & Widget Testing (`test/`):** Pengujian terisolasi menggunakan `MockClient` untuk memverifikasi alur respons sukses, penanganan error HTTP, dan penyimpanan API Key.

---

## 2. Dokumentasi Pengujian (Screenshots)

| 1. Halaman Catatan + Tombol AI | 2. Dialog Pengaturan API Key |
| :---: | :---: |
| <img src="screenshot/01_notes_with_ai_button.png" width="240" alt="Notes with AI Button" /> | <img src="screenshot/02_api_key_dialog.png" width="240" alt="API Key Dialog" /> |

| 3. Respons Berhasil AI Assistant | 4. Penanganan Error / Fallback |
| :---: | :---: |
| <img src="screenshot/03_chat_assistant_response.png" width="240" alt="Chat Assistant Response" /> | <img src="screenshot/04_fallback_error_handling.png" width="240" alt="Fallback Error Handling" /> |

---

## 3. Cara Menjalankan Pengujian
```bash
flutter pub get
flutter test
