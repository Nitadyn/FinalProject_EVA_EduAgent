import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/material_item.dart';
import '../../models/quiz_question.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';

class QuizScreen extends StatefulWidget {
  final MaterialItem material;
  const QuizScreen({super.key, required this.material});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final ApiService _apiService = ApiService();

  List<QuizQuestion> _questions = [];
  bool _isLoading = true;
  String? _error;

  int _currentIndex = 0;
  String? _selectedAnswer;
  bool _isAnswered = false;
  int _score = 0;
  bool _quizCompleted = false;

  @override
  void initState() {
    super.initState();
    _fetchQuiz();
  }

  Future<void> _fetchQuiz({bool force = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
      _currentIndex = 0;
      _selectedAnswer = null;
      _isAnswered = false;
      _score = 0;
      _quizCompleted = false;
    });

    try {
      final quiz = await _apiService.getQuiz(widget.material.id, forceGenerate: force);
      await _apiService.logActivity('quiz', widget.material.id);

      setState(() {
        _materialsQuizAdapter(quiz);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _materialsQuizAdapter(List<QuizQuestion> quiz) {
    _questions = quiz.map((q) {
      final cleanedOptions = q.options.map((o) => o.trim()).toList();
      return QuizQuestion(
        id: q.id,
        question: q.question,
        options: cleanedOptions,
        correctAnswer: q.correctAnswer.trim(),
      );
    }).toList();
  }

  void _selectOption(String option) {
    if (_isAnswered) return;

    String selectedLetter = '';
    if (option.startsWith('A.') || option.startsWith('A)')) {
      selectedLetter = 'A';
    } else if (option.startsWith('B.') || option.startsWith('B)')) {
      selectedLetter = 'B';
    } else if (option.startsWith('C.') || option.startsWith('C)')) {
      selectedLetter = 'C';
    } else if (option.startsWith('D.') || option.startsWith('D)')) {
      selectedLetter = 'D';
    } else {
      final index = _questions[_currentIndex].options.indexOf(option);
      selectedLetter = String.fromCharCode(65 + index);
    }

    final correctLetter = _questions[_currentIndex].correctAnswer;
    final isCorrect = selectedLetter.toUpperCase() == correctLetter.toUpperCase();

    setState(() {
      _selectedAnswer = option;
      _isAnswered = true;
      if (isCorrect) _score++;
    });
  }

  void _nextQuestion() {
    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedAnswer = null;
        _isAnswered = false;
      });
    } else {
      setState(() => _quizCompleted = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textDark),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Kuis Pintar'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : _error != null
              ? _buildErrorState()
              : _questions.isEmpty
                  ? _buildEmptyState()
                  : _quizCompleted
                      ? _buildQuizResultState()
                      : _buildQuizQuestionState(),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 56, color: Colors.redAccent),
            const SizedBox(height: 16),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.subtitle)),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(colors: [AppTheme.primary, AppTheme.primaryDark]),
              ),
              child: ElevatedButton(
                onPressed: () => _fetchQuiz(),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent),
                child: const Text('Coba Lagi', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.quiz_outlined, size: 64, color: AppTheme.subtitleLight),
            const SizedBox(height: 16),
            const Text('Belum ada Kuis', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textDark)),
            const SizedBox(height: 8),
            const Text('Kuis belum dibuat untuk materi ini.', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.subtitle)),
          ],
        ),
      ),
    );
  }

  Widget _buildQuizQuestionState() {
    final currentQuestion = _questions[_currentIndex];

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Progress
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'PERTANYAAN ${_currentIndex + 1} DARI ${_questions.length}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.primary, letterSpacing: 1.2),
                ),
                Text('Skor: $_score', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textDark)),
              ],
            ),
            const SizedBox(height: 8),
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (_currentIndex + 1) / _questions.length,
                backgroundColor: AppTheme.border,
                valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                minHeight: 6,
              ),
            ),
            const SizedBox(height: 28),
  
            // Question Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.border),
              ),
              child: Text(
                currentQuestion.question,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  height: 1.5,
                  color: AppTheme.textDark,
                ),
              ),
            ),
            const SizedBox(height: 24),

          // Options
          ...currentQuestion.options.map((opt) => _buildOptionButton(opt)),
          const SizedBox(height: 16),

          // Next Button
          AnimatedOpacity(
            opacity: _isAnswered ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            child: _isAnswered
                ? Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(colors: [AppTheme.primary, AppTheme.primaryDark]),
                    ),
                    child: ElevatedButton(
                      onPressed: _nextQuestion,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        _currentIndex < _questions.length - 1 ? 'Pertanyaan Berikutnya' : 'Lihat Hasil Kuis',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                  )
                : const SizedBox(height: 56),
          ),
        ],
      ),
    ));
  }

  Widget _buildOptionButton(String option) {
    final isSelected = _selectedAnswer == option;
    final correctAnswer = _questions[_currentIndex].correctAnswer.toUpperCase();
    
    bool isThisCorrect = false;
    if (option.startsWith('A.') || option.startsWith('A)')) {
      isThisCorrect = correctAnswer == 'A';
    } else if (option.startsWith('B.') || option.startsWith('B)')) {
      isThisCorrect = correctAnswer == 'B';
    } else if (option.startsWith('C.') || option.startsWith('C)')) {
      isThisCorrect = correctAnswer == 'C';
    } else if (option.startsWith('D.') || option.startsWith('D)')) {
      isThisCorrect = correctAnswer == 'D';
    } else {
      final index = _questions[_currentIndex].options.indexOf(option);
      isThisCorrect = correctAnswer == String.fromCharCode(65 + index);
    }

    Color bgColor = Colors.white;
    Color txtColor = AppTheme.textDark;
    BorderSide borderSide = const BorderSide(color: AppTheme.quizBorder);

    if (_isAnswered) {
      if (isThisCorrect) {
        bgColor = AppTheme.quizCorrect;
        txtColor = const Color(0xFF166534);
        borderSide = const BorderSide(color: AppTheme.success, width: 2);
      } else if (isSelected) {
        bgColor = AppTheme.quizWrong;
        txtColor = const Color(0xFF991B1B);
        borderSide = const BorderSide(color: Colors.red, width: 2);
      } else {
        txtColor = AppTheme.subtitle;
      }
    } else {
      if (isSelected) {
        bgColor = AppTheme.quizSelected;
        txtColor = AppTheme.primary;
        borderSide = const BorderSide(color: AppTheme.primary, width: 2);
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: OutlinedButton(
        onPressed: () => _selectOption(option),
        style: OutlinedButton.styleFrom(
          backgroundColor: bgColor,
          side: borderSide,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                option,
                style: GoogleFonts.outfit(
                  color: txtColor,
                  fontWeight: isSelected || (isThisCorrect && _isAnswered) ? FontWeight.bold : FontWeight.normal,
                  fontSize: 14,
                ),
              ),
            ),
            if (_isAnswered && isThisCorrect)
              const Icon(Icons.check_circle_rounded, color: AppTheme.success),
            if (_isAnswered && isSelected && !isThisCorrect)
              const Icon(Icons.cancel_rounded, color: Colors.redAccent),
          ],
        ),
      ),
    );
  }

  Widget _buildQuizResultState() {
    final scorePercentage = (_score / _questions.length) * 100;
    
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // EVA mascot
            Center(
              child: Image.asset('assets/images/eva_fitur_quiz.png', height: 80, fit: BoxFit.contain),
            ),
            const SizedBox(height: 20),
            // Score circle
            Center(
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.quizSelected,
                  border: Border.all(color: AppTheme.primary, width: 6),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$_score',
                      style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: AppTheme.primary),
                    ),
                    Text(
                      'dari ${_questions.length} benar',
                      style: const TextStyle(color: AppTheme.subtitle, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
  
            Text(
              scorePercentage >= 80 ? 'Luar biasa! 🏆' : scorePercentage >= 60 ? 'Bagus sekali! 👍' : 'Ayo belajar lagi! 📚',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: AppTheme.textDark),
            ),
            const SizedBox(height: 8),
            Text(
              'Anda menjawab ${scorePercentage.toStringAsFixed(0)}% kuis ini dengan benar.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.subtitle),
            ),
            const SizedBox(height: 40),
  
            // Retry
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(colors: [AppTheme.primary, AppTheme.primaryDark]),
              ),
              child: ElevatedButton(
                onPressed: () => _fetchQuiz(force: true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Coba Kuis Baru', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 12),
  
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primary,
                side: const BorderSide(color: AppTheme.border),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Kembali ke Dashboard', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
