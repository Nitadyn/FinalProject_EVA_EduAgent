import 'package:flutter/material.dart';
import '../../models/flashcard.dart';
import '../../models/material_item.dart';
import '../../services/api_service.dart';
import '../../utils/theme.dart';

class FlashcardScreen extends StatefulWidget {
  final MaterialItem material;
  const FlashcardScreen({super.key, required this.material});

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  final ApiService _apiService = ApiService();

  List<Flashcard> _flashcards = [];
  bool _isLoading = true;
  String? _error;
  int _currentIndex = 0;
  bool _isFlipped = false;

  @override
  void initState() {
    super.initState();
    _fetchFlashcards();
  }

  Future<void> _fetchFlashcards({bool force = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
      _currentIndex = 0;
      _isFlipped = false;
    });

    try {
      final cards = await _apiService.getFlashcards(widget.material.id, forceGenerate: force);
      await _apiService.logActivity('flashcard', widget.material.id);
      setState(() {
        _flashcards = cards;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _flipCard() {
    setState(() => _isFlipped = !_isFlipped);
  }

  void _nextCard() {
    setState(() {
      _currentIndex++;
      _isFlipped = false;
    });
  }

  void _prevCard() {
    setState(() {
      _currentIndex--;
      _isFlipped = false;
    });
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
        title: const Text('Flashcard'),
        actions: [
          if (!_isLoading && _error == null && _flashcards.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: AppTheme.primary),
              tooltip: 'Generate Ulang',
              onPressed: () => _fetchFlashcards(force: true),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : _error != null
              ? _buildErrorState()
              : _flashcards.isEmpty
                  ? _buildEmptyState()
                  : _buildFlashcardState(),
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
                onPressed: () => _fetchFlashcards(),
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
            Icon(Icons.style_outlined, size: 64, color: AppTheme.subtitleLight),
            const SizedBox(height: 16),
            const Text('Belum ada Flashcard', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textDark)),
            const SizedBox(height: 8),
            const Text('Flashcard belum dibuat untuk materi ini.', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.subtitle)),
          ],
        ),
      ),
    );
  }

  Widget _buildFlashcardState() {
    final currentCard = _flashcards[_currentIndex];

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Counter
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.evaBadgeBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Kartu ${_currentIndex + 1} dari ${_flashcards.length}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.primaryDark),
              ),
            ),
          ),
          const SizedBox(height: 20),
          
          // 3D Flip Card
          Expanded(
            child: GestureDetector(
              onTap: _flipCard,
              child: TweenAnimationBuilder(
                tween: Tween<double>(begin: 0, end: _isFlipped ? 180 : 0),
                duration: const Duration(milliseconds: 300),
                builder: (context, double val, _) {
                  final isBack = val >= 90;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(val * 3.14159265 / 180),
                    child: isBack
                        ? Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()..rotateY(3.14159265),
                            child: _buildBackCard(currentCard.back),
                          )
                        : _buildFrontCard(currentCard.front),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.border),
                ),
                child: IconButton(
                  onPressed: _currentIndex > 0 ? _prevCard : null,
                  icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: _currentIndex > 0 ? AppTheme.textDark : AppTheme.subtitleLight),
                ),
              ),
              const Text('Ketuk kartu untuk melihat jawaban', style: TextStyle(color: AppTheme.subtitle, fontSize: 11)),
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _currentIndex < _flashcards.length - 1 ? AppTheme.primary : AppTheme.surface,
                ),
                child: IconButton(
                  onPressed: _currentIndex < _flashcards.length - 1 ? _nextCard : null,
                  icon: Icon(Icons.arrow_forward_ios_rounded, size: 20, color: _currentIndex < _flashcards.length - 1 ? Colors.white : AppTheme.subtitleLight),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFrontCard(String text) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(color: AppTheme.primary.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      padding: const EdgeInsets.all(32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppTheme.evaBadgeBg, shape: BoxShape.circle),
            child: const Icon(Icons.help_center_rounded, size: 36, color: AppTheme.primary),
          ),
          const SizedBox(height: 24),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, height: 1.4, color: AppTheme.textDark),
          ),
          const SizedBox(height: 36),
          const Text('TANYA', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: AppTheme.subtitleLight, letterSpacing: 1.5)),
        ],
      ),
    );
  }

  Widget _buildBackCard(String text) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.success.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(color: AppTheme.success.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      padding: const EdgeInsets.all(32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppTheme.quizCorrect, shape: BoxShape.circle),
            child: const Icon(Icons.check_circle_rounded, size: 36, color: AppTheme.success),
          ),
          const SizedBox(height: 24),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, height: 1.5, color: AppTheme.textDark),
          ),
          const SizedBox(height: 36),
          const Text('JAWABAN', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: AppTheme.success, letterSpacing: 1.5)),
        ],
      ),
    );
  }
}
