# Implementation Plan - EduAgent Mobile App
**Dokumen Inisiasi, Manajemen Proyek, dan Target Implementasi RAG Tutor**

---

## 1. Gambaran Umum Proyek
EduAgent adalah aplikasi mobile berbasis Flutter yang mengintegrasikan kecerdasan buatan (Google Gemini API) dengan metode **Retrieval-Augmented Generation (RAG)**. Aplikasi ini dirancang untuk membatasi ruang lingkup jawaban AI agar tetap relevan dan akurat berdasarkan materi (file PDF/gambar) yang diunggah oleh pengguna. Fitur gamifikasi seperti *streak tracking*, statistik visual, kuis interaktif, dan kartu hafalan (*flashcards*) disematkan untuk memicu retensi belajar berkelanjutan.

## 2. Arsitektur Sistem & Aliran Data (RAG Flow)
Sistem berjalan menggunakan model *Client-Server Separation*:

```
[Flutter Frontend] 
       │  ▲
       │  │ (HTTP Requests: Upload file / Kirim Pesan Chat)
       ▼  │
[FastAPI Backend] ──> [LangChain Text Splitter] ──> [Google Embeddings] ──> [ChromaDB Vector Store]
       │                                                                            │
       ▼                                                                            │ (Ambil Konteks)
[Google Gemini API] <───────────────────────────────────────────────────────────────┘
```

1. **Frontend (Flutter)**: Menangani UI/UX, manajemen kamera untuk menangkap dokumen materi, penyimpanan luring (*streak* & data lokal via Hive), serta penanganan status login/register.
2. **Backend (FastAPI/Python)**: Bertanggung jawab mengekstrak teks dari materi (PDF/Citra hasil foto), memecah teks menjadi potongan kecil (*chunking*), membuat representasi vektor (*embedding*), menyimpan ke dalam *vector database* (ChromaDB), serta menyusun *prompt constraints* yang dikirimkan ke Google Gemini API.

---

## 3. Rencana Kerja & Garis Waktu (Timeline)

### Fase 1: Fondasi Proyek, Autentikasi, dan Basis Data Lokal (Minggu 1)
* **Target Frontend**: 
  * Penyusunan modul UI untuk halaman Login, Registrasi, dan Profil Pengguna.
  * Setup arsitektur repositori dan registrasi adapter Hive untuk persistensi status login awal.
* **Target Backend**: 
  * Pembuatan skema database relasional atau dokumenter dasar untuk menyimpan profil user terdaftar.
  * Implementasi endpoint autentikasi (`/auth/register` dan `/auth/login`) menggunakan sistem keamanan enkripsi kata sandi.

### Fase 2: Mesin RAG & Manajemen Berkas Materi (Minggu 2)
* **Target Backend (Inti Pemrosesan)**:
  * Pengembangan endpoint `/materi/upload` yang menerima file PDF maupun gambar (multipart form-data).
  * Pemrosesan OCR/ekstraksi teks, dilanjutkan dengan eksekusi pipeline LangChain + ChromaDB lokal pada server.
  * Konstruksi modul *Prompter* yang mengunci konteks jawaban Gemini API agar tidak berhalusinasi di luar korpus materi yang diunggah.
* **Target Frontend**:
  * Integrasi komponen `image_picker` dan `file_picker` pada UI unggah materi.
  * Pembuatan mekanisme penanganan *progress loader* saat file dikirimkan ke server.

### Fase 3: Siklus Chatbot Interaktif & Generasi Konten Edukasi (Minggu 3)
* **Target Integrasi**:
  * Implementasi UI percakapan berbasis *bubble chat* dua arah antara pengguna dan AI Agent.
  * Penyusunan endpoint sekunder backend untuk otomatisasi pembuatan dokumen ringkasan, set data *flashcard*, serta bank soal kuis berdasarkan riwayat materi aktif saat ini.
  * Integrasi manajemen state frontend agar mampu merender format teks ringkasan (Markdown rendering) dan navigasi modul kuis dinamis.

### Fase 4: Fitur Gamifikasi, Statistik Pembelajaran, dan Pengujian (Minggu 4)
* **Target Fitur Luring**:
  * Implementasi algoritma pencatatan *Streak* harian pada Hive lokal. *Streak* bertambah jika user melakukan aktivitas chat/kuis minimal sekali sehari.
  * Pembuatan visualisasi grafik statistik belajar mingguan pada dashboard utama.
* **Pengujian Final**:
  * *Unit Testing* pada fungsi logika enkapsulasi data.
  * *Integration Testing* end-to-end (Frontend menembak Backend lokal menggunakan IP lokal jaringan wifi yang sama).

---

## 4. Struktur Database Lokal (Hive Boxes)
Untuk efisiensi kuota data dan kecepatan respons aplikasi, beberapa data disimpan secara lokal pada perangkat client menggunakan Hive:

1. `userData`:
   * `token`: String (JWT Token untuk autentikasi API backend).
   * `name`: String.
   * `email`: String.
2. `studyStats`:
   * `current_streak`: Integer (Jumlah hari belajar berturut-turut).
   * `last_activity_date`: String (Format: YYYY-MM-DD, untuk validasi pembaruan streak).
   * `quizzes_completed`: Integer.
   * `flashcards_reviewed`: Integer.

---

## 5. Mitigasi Risiko Teknis
* **Masalah Batasan Token Gemini API**: Dokumen materi yang terlalu besar dapat menghabiskan kuota token/konteks dengan cepat. 
  * *Mitigasi*: Backend wajib melakukan pembatasan ukuran maksimal upload file (misal maks 10MB) dan menerapkan pembagian potongan teks (*chunk size* sebesar 1000 karakter dengan *overlap* 200 karakter) saat ekstraksi ke ChromaDB.
* **Koneksi IP Address Localhost**: Saat pengujian menggunakan real device Android, alamat `localhost` atau `127.0.0.1` pada frontend tidak akan merujuk ke backend Python di PC/Laptop.
  * *Mitigasi*: Frontend harus diarahkan ke alamat IP lokal mesin komputer server (contoh: `http://192.168.1.X:8000`) dan kedua perangkat wajib berada dalam satu jaringan Wi-Fi yang sama.
