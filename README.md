# 🎓 EduAgent - AI Virtual Education Assistant (RAG)

EduAgent adalah aplikasi asisten virtual cerdas berbasis seluler (Flutter) yang dirancang untuk membantu siswa belajar secara interaktif. Aplikasi ini menggunakan teknologi **RAG (Retrieval-Augmented Generation)** dengan Google Gemini AI untuk menjawab pertanyaan, membuat kuis, dan menghasilkan *flashcard* secara eksklusif berdasarkan materi PDF yang diunggah oleh siswa.

---

## 🛠️ Persyaratan Sistem (Prerequisites)
Sebelum menjalankan proyek ini, pastikan komputer Anda telah terinstal:
1. **[Node.js](https://nodejs.org/)** (v18 atau lebih baru) - Untuk menjalankan server backend.
2. **[Flutter SDK](https://flutter.dev/)** (v3.19 atau lebih baru) - Untuk menjalankan dan mem-build aplikasi mobile.
3. **Android Studio** - Untuk emulator Android atau kompilasi ke perangkat asli.

---

## 🚀 Cara Menjalankan Aplikasi Secara Lokal (Localhost)

Aplikasi ini terbagi menjadi dua bagian: **Backend (Server Node.js)** dan **Frontend (Aplikasi Flutter)**. Ikuti langkah-langkah di bawah ini secara berurutan.

### Langkah 1: Menjalankan Server Backend
Buka terminal/Command Prompt, lalu arahkan ke folder `backend`:
```bash
cd backend
```

1. **Instal dependensi (Package Node.js):**
   ```bash
   npm install
   ```
2. **Konfigurasi Environment:**
   Buat file bernama `.env` di dalam folder `backend/` (jika belum ada), lalu isi dengan format berikut:
   ```env
   PORT=8000
   GEMINI_API_KEY=MASUKKAN_API_KEY_GEMINI_ANDA_DI_SINI
   JWT_SECRET=rahasia_jwt_eduagent_123
   ```
3. **Nyalakan Server:**
   ```bash
   npm run dev
   ```
   *Jika berhasil, akan muncul tulisan: `🚀 Server is running on port 8000` dan `📦 Database initialized in WAL mode`.*

---

### Langkah 2: Menjalankan Frontend (Aplikasi Mobile)
Buka terminal **baru** (biarkan terminal backend tetap menyala), lalu arahkan ke folder `frontend`:
```bash
cd frontend
```

1. **Konfigurasi IP Jaringan (Penting!):**
   Buka file `frontend/lib/utils/constants.dart`. Pastikan variabel `baseUrl` menggunakan alamat IP Wi-Fi komputer Anda (misal `192.168.1.xxx`).
   ```dart
   // Contoh jika menggunakan Wi-Fi lokal:
   static String get baseUrl {
     return defaultTargetPlatform == TargetPlatform.android
         ? 'http://192.168.1.102:8000'
         : 'http://localhost:8000';
   }
   ```
2. **Instal dependensi (Package Flutter):**
   ```bash
   flutter pub get
   ```
3. **Jalankan Aplikasi:**
   Hubungkan HP Android Anda (dengan *USB Debugging* aktif) atau buka Emulator, lalu jalankan:
   ```bash
   flutter run
   ```
   Atau, jika Anda hanya ingin membuat file APK untuk di-install ke HP:
   ```bash
   flutter build apk --debug
   ```
   *(File APK akan tersimpan di `frontend\build\app\outputs\flutter-apk\app-debug.apk`)*

---

## 🏗️ Struktur Proyek (Tech Stack)
* **Frontend:** Flutter, Dart, Provider (State Management), Hive (Local Storage).
* **Backend:** Node.js, Express.js, Better-SQLite3, JsonWebToken.
* **AI & Pemrosesan Data:** `@google/genai` (Google Gemini API), LangChain.js, HNSWLib (Vector Store), PDF-Parse.

---
*Dibuat untuk keperluan Tugas Akhir / Proyek Pengembangan Aplikasi Edukasi Cerdas.*
