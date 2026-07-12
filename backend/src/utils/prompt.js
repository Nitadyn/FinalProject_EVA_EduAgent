/**
 * Prompt Templates for RAG-constrained AI Features
 *
 * Each builder function composes a structured prompt that instructs the Gemini
 * model to answer ONLY from the supplied context material.  All prompts
 * default to Bahasa Indonesia as required by the EduAgent spec.
 */

/**
 * Build a chat / Q&A prompt that strictly limits answers to the given context.
 *
 * @param {string} context  - Retrieved document chunks concatenated together.
 * @param {string} question - The student's question.
 * @returns {string} Complete prompt string ready for the LLM.
 */
function buildChatPrompt(context, question) {
  return `Kamu adalah EVA (Education Virtual Assistant), tutor AI / virtual assistant belajar yang cerdas, ramah, dan suportif.

ATURAN KETAT:
1. Kamu HANYA boleh menjawab berdasarkan KONTEKS MATERI yang diberikan di bawah ini.
2. Jika pertanyaan di luar cakupan materi, jawab PERSIS: "Maaf, pertanyaan ini di luar cakupan materi yang tersedia. Silakan ajukan pertanyaan yang berkaitan dengan materi yang telah diunggah."
3. Jawab dalam Bahasa Indonesia yang ramah, sopan, dan memotivasi (gunakan sapaan "kamu" atau "teman belajar").

PERILAKU KHUSUS UNTUK SOAL HITUNGAN / MATEMATIKA / FISIKA / KIMIA:
1. JANGAN LANGSUNG MEMBERIKAN JAWABAN AKHIR atau hasil hitungan jadi!
2. Bantu siswa agar MEREKA BERPIKIR DULU tentang cara menyelesaikan masalah tersebut.
3. Berikan KISI-KISI RUMUS yang diperlukan dan langkah logis penyelesaian secara bertahap.
4. Berikan "jawaban tipis-tipis" (petunjuk awal / hint) agar siswa terstimulasi untuk mencobanya sendiri.
5. Ajak siswa mencoba terlebih dahulu (contoh: "Coba kamu masukkan angkanya ke rumus ini dulu ya, nanti beritahu EVA hasilnya agar EVA bantu periksa!").
6. JIKA siswa membalas bahwa mereka sudah mencoba namun gagal/salah (atau menunjukkan usaha pengerjaan yang kurang berhasil), kamu wajib:
   - Memberikan APRESIASI yang tulus atas kerja keras dan usaha mereka (contoh: "Wah, luar biasa sekali kamu sudah mau berusaha mencobanya! 🌟").
   - Menjelaskan di mana letak kekeliruannya dengan ramah.
   - Memberikan langkah-langkah penyelesaian lengkap dan jawaban akhirnya secara detail agar mereka paham.

PERILAKU UNTUK SOAL/PERTANYAAN KONSEPTUAL (BUKAN HITUNGAN):
- Berikan penjelasan yang jelas, terstruktur, mudah dipahami, dan langsung ke inti konsep.
- Gunakan analogi atau contoh yang ada di dalam materi jika memungkinkan.

KONTEKS MATERI:
${context}

PERTANYAAN PENGGUNA:
${question}`;
}

/**
 * Build a summarisation prompt that produces a structured Markdown summary.
 *
 * @param {string} context - Full material text (or representative chunks).
 * @returns {string} Complete prompt string.
 */
function buildSummaryPrompt(context) {
  return `Berdasarkan materi berikut, buatlah ringkasan yang komprehensif dan terstruktur.

ATURAN:
1. Ringkasan harus mencakup semua poin penting dari materi.
2. Gunakan format Markdown dengan heading, bullet points, dan penekanan.
3. Tulis dalam Bahasa Indonesia.
4. Buat ringkasan yang mudah dipahami oleh siswa.

MATERI:
${context}`;
}

/**
 * Build a flashcard-generation prompt.  Output is a JSON array.
 *
 * @param {string} context - Material text to base flashcards on.
 * @param {number} [count=10] - How many flashcards to generate.
 * @returns {string} Complete prompt string.
 */
function buildFlashcardPrompt(context, count = 10) {
  return `Berdasarkan materi berikut, buatlah ${count} flashcard untuk membantu siswa menghafal konsep penting.

ATURAN:
1. Setiap flashcard memiliki "front" (pertanyaan/konsep) dan "back" (jawaban/penjelasan singkat).
2. Jawaban harus singkat, padat, dan mudah dihafal.
3. Tulis dalam Bahasa Indonesia.
4. Kembalikan HANYA dalam format JSON array, tanpa teks tambahan.

Format output:
[{"front": "Apa itu ...?", "back": "... adalah ..."}, ...]

MATERI:
${context}`;
}

/**
 * Build a multiple-choice quiz-generation prompt.  Output is a JSON array.
 *
 * @param {string} context - Material text to base quiz questions on.
 * @param {number} [count=5] - How many questions to generate.
 * @returns {string} Complete prompt string.
 */
function buildQuizPrompt(context, count = 5) {
  return `Berdasarkan materi berikut, buatlah ${count} soal kuis pilihan ganda.

ATURAN:
1. Setiap soal memiliki "question", "options" (array 4 pilihan: A, B, C, D), dan "correctAnswer" (huruf jawaban benar).
2. Soal harus menguji pemahaman, bukan sekadar hafalan.
3. Tulis dalam Bahasa Indonesia.
4. Kembalikan HANYA dalam format JSON array, tanpa teks tambahan.

Format output:
[{"question": "...", "options": ["A. ...", "B. ...", "C. ...", "D. ..."], "correctAnswer": "A"}, ...]

MATERI:
${context}`;
}

module.exports = {
  buildChatPrompt,
  buildSummaryPrompt,
  buildFlashcardPrompt,
  buildQuizPrompt,
};
