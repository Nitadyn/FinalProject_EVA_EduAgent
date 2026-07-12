import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import '../utils/constants.dart';
import '../models/material_item.dart';
import '../models/chat_message.dart';
import '../models/flashcard.dart';
import '../models/quiz_question.dart';
import '../models/study_stats.dart';

class HiveHelper {
  // Singleton Pattern
  static final HiveHelper _instance = HiveHelper._internal();
  factory HiveHelper() => _instance;
  HiveHelper._internal();

  // Box getters
  Box get _userBox => Hive.box(AppConstants.userDataBox);
  Box get _statsBox => Hive.box(AppConstants.studyStatsBox);
  Box get _materialsBox => Hive.box(AppConstants.materialsBox);

  // ═══════════════════════════════════════════
  // 1. User Authentication Data Caching
  // ═══════════════════════════════════════════
  
  void saveUserSession({
    required String token,
    required int id,
    required String name,
    required String email,
  }) {
    _userBox.put(AppConstants.keyToken, token);
    _userBox.put(AppConstants.keyUserId, id);
    _userBox.put(AppConstants.keyUserName, name);
    _userBox.put(AppConstants.keyUserEmail, email);
  }

  void clearUserSession() {
    _userBox.clear();
    _materialsBox.clear();
    // Keep studyStats cached locally even if logged out, or clear it if it's user-specific.
    // For safety, clear it to prevent leak.
    _statsBox.clear();
  }

  String? getToken() => _userBox.get(AppConstants.keyToken) as String?;
  int? getUserId() => _userBox.get(AppConstants.keyUserId) as int?;
  String? getUserName() => _userBox.get(AppConstants.keyUserName) as String?;
  String? getUserEmail() => _userBox.get(AppConstants.keyUserEmail) as String?;
  bool get isLoggedIn => getToken() != null;

  // ═══════════════════════════════════════════
  // 2. Study Statistics and Streak
  // ═══════════════════════════════════════════
  
  void saveStudyStats(StudyStats stats) {
    _statsBox.put('currentStreak', stats.currentStreak);
    _statsBox.put('lastActivityDate', stats.lastActivityDate);
    _statsBox.put('quizzesCompleted', stats.quizzesCompleted);
    _statsBox.put('flashcardsReviewed', stats.flashcardsReviewed);
    _statsBox.put('totalActivities', stats.totalActivities);
  }

  StudyStats getStudyStats() {
    return StudyStats(
      currentStreak: _statsBox.get('currentStreak', defaultValue: 0) as int,
      lastActivityDate: _statsBox.get('lastActivityDate') as String?,
      quizzesCompleted: _statsBox.get('quizzesCompleted', defaultValue: 0) as int,
      flashcardsReviewed: _statsBox.get('flashcardsReviewed', defaultValue: 0) as int,
      totalActivities: _statsBox.get('totalActivities', defaultValue: 0) as int,
    );
  }

  // ═══════════════════════════════════════════
  // 3. Materials List Cache
  // ═══════════════════════════════════════════
  
  void saveMaterials(List<MaterialItem> materials) {
    final List<String> jsonList = materials.map((m) => jsonEncode(m.toJson())).toList();
    _materialsBox.put('list', jsonList);
  }

  List<MaterialItem> getMaterials() {
    final List<dynamic>? rawList = _materialsBox.get('list') as List<dynamic>?;
    if (rawList == null) return [];
    
    return rawList.map((item) {
      final Map<String, dynamic> map = jsonDecode(item as String) as Map<String, dynamic>;
      return MaterialItem.fromJson(map);
    }).toList();
  }

  // ═══════════════════════════════════════════
  // 4. Chat History Offline Cache
  // ═══════════════════════════════════════════
  
  void saveChatHistory(int materialId, List<ChatMessage> messages) {
    final List<String> jsonList = messages.map((m) => jsonEncode(m.toJson())).toList();
    _materialsBox.put('chat_$materialId', jsonList);
  }

  List<ChatMessage> getChatHistory(int materialId) {
    final List<dynamic>? rawList = _materialsBox.get('chat_$materialId') as List<dynamic>?;
    if (rawList == null) return [];
    
    return rawList.map((item) {
      final Map<String, dynamic> map = jsonDecode(item as String) as Map<String, dynamic>;
      return ChatMessage.fromJson(map);
    }).toList();
  }

  // ═══════════════════════════════════════════
  // 5. Summary, Flashcards, and Quizzes Cache
  // ═══════════════════════════════════════════
  
  void saveSummary(int materialId, String content) {
    _materialsBox.put('summary_$materialId', content);
  }

  String? getSummary(int materialId) {
    return _materialsBox.get('summary_$materialId') as String?;
  }

  void saveFlashcards(int materialId, List<Flashcard> cards) {
    final List<String> jsonList = cards.map((c) => jsonEncode(c.toJson())).toList();
    _materialsBox.put('flashcards_$materialId', jsonList);
  }

  List<Flashcard> getFlashcards(int materialId) {
    final List<dynamic>? rawList = _materialsBox.get('flashcards_$materialId') as List<dynamic>?;
    if (rawList == null) return [];
    
    return rawList.map((item) {
      final Map<String, dynamic> map = jsonDecode(item as String) as Map<String, dynamic>;
      return Flashcard.fromJson(map);
    }).toList();
  }

  void saveQuiz(int materialId, List<QuizQuestion> questions) {
    final List<String> jsonList = questions.map((q) => jsonEncode(q.toJson())).toList();
    _materialsBox.put('quiz_$materialId', jsonList);
  }

  List<QuizQuestion> getQuiz(int materialId) {
    final List<dynamic>? rawList = _materialsBox.get('quiz_$materialId') as List<dynamic>?;
    if (rawList == null) return [];
    
    return rawList.map((item) {
      final Map<String, dynamic> map = jsonDecode(item as String) as Map<String, dynamic>;
      return QuizQuestion.fromJson(map);
    }).toList();
  }
}
