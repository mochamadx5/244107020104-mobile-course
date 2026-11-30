# AI Integration Log - Praktikum Minggu 10

**Nama:** Mochamad Reza Firdaus  
**NIM:** 244107020104  
**Kelas:** TI-2  
**Mata Kuliah:** Pemrograman Mobile  
**Aplikasi:** Offline Notes + AI Assistant  
**Model AI:** Google Gemini 1.5 Flash (`v1beta/models/gemini-1.5-flash:generateContent`)  

---

## 1. Desain Prompt Mobile (Prompt Architecture)

Perancangan prompt pada aplikasi *Offline Notes* mengadopsi 4 komponen esensial sesuai standar materi Minggu 10:

| Komponen | Implementasi pada Aplikasi | Tujuan & Alasan Teknis |
| :--- | :--- | :--- |
| **System Prompt** | `"Kamu adalah asisten pintar untuk aplikasi Offline Notes. Bantu pengguna merangkum ide, menyusun rencana, atau menjawab pertanyaan seputar catatan mereka dengan ramah, padat, dan menggunakan Bahasa Indonesia. Jangan pernah meminta atau membocorkan data pribadi/sensitif (seperti NIK, password, data perbankan)."` | Menetapkan persona asisten yang ringkas, responsif di layar mobile, serta membatasi cakupan jawaban agar tidak menyimpang. |
| **User Prompt** | Teks pertanyaan yang diinputkan pengguna melalui TextField pada antarmuka `ChatScreen`. | Menerima instruksi langsung dari pengguna secara bebas dan interaktif. |
| **Konteks (Context)** | Injeksi otomatis string catatan aktif: `"${note.title}: ${note.body}"` saat tombol AI pada baris catatan ditekan. | Menyediakan data latar belakang relevan (*grounding*) agar model tidak berhalusinasi terhadap isi catatan pengguna. |
| **Batas (Constraints)** | Pembatasan parameter generasi: `maxOutputTokens: 500`, `temperature: 0.7`, serta penyaringan larangan data rahasia (*zero PII*). | Menghemat konsumsi token/biaya, mempercepat waktu inferensi jaringan mobile, dan menjaga privasi pengguna. |

---

## 2. Struktur Request Payload (JSON)

Panggilan API dieksekusi secara asinkron (`HTTP POST`) dengan format request terstruktur berikut:

```json
{
  "contents": [
    {
      "parts": [
        {
          "text": "Kamu adalah asisten pintar untuk aplikasi Offline Notes. Bantu pengguna merangkum ide, menyusun rencana, atau menjawab pertanyaan seputar catatan mereka dengan ramah, padat, dan menggunakan Bahasa Indonesia. Jangan pernah meminta atau membocorkan data pribadi/sensitif.\n\nKonteks Catatan:\nJadwal Kuliah Pemrograman Mobile: Hari Senin jam 07.00 di Lab JTI, bawa modul praktikum 10 dan pastikan laptop terinstal Flutter.\n\nPertanyaan: Rangkum apa saja yang wajib dibawa dan dipersiapkan untuk hari Senin!"
        }
      ]
    }
  ],
  "generationConfig": {
    "temperature": 0.7,
    "maxOutputTokens": 500
  }
}
```

---

## 3. Log Output Awal Model (Raw AI Response)

Berikut adalah contoh respon aktual yang dikembalikan oleh server Google Gemini API saat pengujian fitur:

### Skenario A: Tanya Jawab Berdasarkan Konteks Catatan

* **User Prompt:**  
  `"Rangkum apa saja yang wajib dibawa dan dipersiapkan untuk hari Senin!"`
* **Konteks:**  
  `"Jadwal Kuliah Pemrograman Mobile: Hari Senin jam 07.00 di Lab JTI, bawa modul praktikum 10 dan pastikan laptop terinstal Flutter."`
* **Output Awal AI:**  
  ```text
  Berdasarkan catatanmu, berikut hal-hal yang wajib dipersiapkan untuk hari Senin:
  1. Hadir di Lab JTI tepat waktu sebelum pukul 07.00 WIB.
  2. Membawa dokumen/file Modul Praktikum 10.
  3. Memastikan laptop sudah terinstal Flutter SDK dan siap digunakan untuk koding.
  ```

---

### Skenario B: Permintaan Umum Tanpa Konteks Khusus

* **User Prompt:**  
  `"Beri saya 3 ide judul catatan untuk kegiatan akhir pekan mahasiswa IT."`
* **Konteks:** *(Kosong / Chat Langsung)*
* **Output Awal AI:**  
  ```text
  Berikut 3 ide judul catatan yang cocok untuk akhir pekanmu:
  1. Eksplorasi Widget Flutter & Clean Architecture
  2. Backlog Proyek Akhir & Bug Tracking
  3. Istirahat Digital & Refleksi Mingguan
  ```

---

## 4. Analisis Privasi, Biaya, dan Pengalaman Pengguna (UX)

### A. Pengelolaan Kunci Rahasia (API Key Security)
* Kunci API tidak disimpan (*hardcoded*) di dalam berkas Dart, aset, maupun `AndroidManifest.xml`.
* Pengguna memasukkan kunci API secara mandiri melalui modal dialog di dalam aplikasi.
* Kunci disimpan di ruang penyimpanan lokal terenkripsi perangkat menggunakan paket `flutter_secure_storage` (memanfaatkan Android Keystore / iOS Keychain).

### B. Efisiensi Biaya & Kuota
* Token output dibatasi maksimal `500 tokens` per panggilan untuk mencegah respon yang terlalu panjang dan memboroskan kuota free-tier.
* Injeksi catatan hanya dilakukan atas aksi sadar pengguna (menekan tombol *Tanya AI* pada catatan tertentu), bukan melakukan sinkronisasi otomatis seluruh isi database SQLite ke cloud.

### C. Alur Fallback (Error Handling UX)
Apabila terjadi kendala saat pemanggilan API, alur sistem menangani kondisi tersebut sebagai berikut:
1. **API Key Belum Diisi:** Sistem memunculkan notifikasi peringatan dan langsung mengarahkan pengguna ke dialog input API Key.
2. **Koneksi Internet Putus / API Down:** Ditangkap melalui blok `try-catch` pada `ChatNotifier`, kemudian memicu dialog peringatan *"Layanan AI Sibuk / Error"* tanpa menyebabkan aplikasi crash.
3. **Integritas Offline:** Seluruh fungsi inti aplikasi catatan (menambah, mengubah, mencari judul, menghapus data lokal SQLite) tetap berfungsi normal 100% tanpa jaringan internet.
