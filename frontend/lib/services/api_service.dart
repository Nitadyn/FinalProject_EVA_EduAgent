import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../utils/constants.dart';
import '../database/hive_helper.dart';
import '../models/material_item.dart';
import '../models/chat_message.dart';
import '../models/flashcard.dart';
import '../models/quiz_question.dart';
import '../models/study_stats.dart';

class ApiService {
  final HiveHelper _hiveHelper = HiveHelper();
  
  // Custom headers with Authorization token attached if logged in
  Map<String, String> _getHeaders() {
    final token = _hiveHelper.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // Helper to handle offline/online wrapper
  Future<T> _requestWrapper<T>({
    required Future<http.Response> Function() request,
    required T Function(Map<String, dynamic> json) onOnlineSuccess,
    required T Function() onOffline,
  }) async {
    try {
      final response = await request();
      final body = jsonDecode(response.body);
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return onOnlineSuccess(body);
      } else {
        throw Exception(body['error'] ?? 'Server error ${response.statusCode}');
      }
    } on SocketException {
      // Offline mode!
      debugPrint('🌐 [ApiService] Offline detected. Loading from Hive Cache.');
      return onOffline();
    } catch (e) {
      debugPrint('❌ [ApiService] Error: $e');
      rethrow;
    }
  }

  // ═══════════════════════════════════════════
  // 1. Auth Service Calls
  // ═══════════════════════════════════════════

  Future<Map<String, dynamic>> register(String name, String email, String password) async {
    final url = Uri.parse('${AppConstants.baseUrl}/auth/register');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'email': email, 'password': password}),
    );
    
    final body = jsonDecode(response.body);
    if (response.statusCode == 201) {
      return body;
    } else {
      throw Exception(body['error'] ?? 'Registration failed');
    }
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final url = Uri.parse('${AppConstants.baseUrl}/auth/login');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    
    final body = jsonDecode(response.body);
    if (response.statusCode == 200) {
      final token = body['token'] as String;
      final user = body['user'];
      
      // Cache user details to Hive Helper
      _hiveHelper.saveUserSession(
        token: token,
        id: user['id'] as int,
        name: user['name'] as String,
        email: user['email'] as String,
      );
      
      return body;
    } else {
      throw Exception(body['error'] ?? 'Login failed');
    }
  }

  // ═══════════════════════════════════════════
  // 2. Materials Management
  // ═══════════════════════════════════════════

  Future<List<MaterialItem>> getMaterials() async {
    return _requestWrapper<List<MaterialItem>>(
      request: () => http.get(
        Uri.parse('${AppConstants.baseUrl}/materi/list'),
        headers: _getHeaders(),
      ),
      onOnlineSuccess: (body) {
        final List<dynamic> list = body['materials'] as List<dynamic>;
        final materials = list.map((m) => MaterialItem.fromJson(m as Map<String, dynamic>)).toList();
        // Update local Cache
        _hiveHelper.saveMaterials(materials);
        return materials;
      },
      onOffline: () {
        return _hiveHelper.getMaterials();
      },
    );
  }

  Future<MaterialItem> uploadMaterial({
    String? filePath,
    List<int>? fileBytes,
    required String originalName,
  }) async {
    try {
      final url = Uri.parse('${AppConstants.baseUrl}/materi/upload');
      final request = http.MultipartRequest('POST', url);
      
      final token = _hiveHelper.getToken();
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      
      if (fileBytes != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            fileBytes,
            filename: originalName,
          ),
        );
      } else if (filePath != null) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'file',
            filePath,
            filename: originalName,
          ),
        );
      } else {
        throw Exception('Data file tidak ditemukan.');
      }
      
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final body = jsonDecode(response.body);
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final material = MaterialItem.fromJson(body['material'] as Map<String, dynamic>);
        
        // Append newly uploaded material to local cache list
        final list = _hiveHelper.getMaterials();
        list.insert(0, material);
        _hiveHelper.saveMaterials(list);
        
        return material;
      } else {
        throw Exception(body['error'] ?? 'Upload failed');
      }
    } on SocketException {
      throw Exception('Koneksi internet mati. Upload materi hanya dapat dilakukan saat online.');
    }
  }

  Future<bool> deleteMaterial(int materialId) async {
    try {
      final response = await http.delete(
        Uri.parse('${AppConstants.baseUrl}/materi/$materialId'),
        headers: _getHeaders(),
      );
      
      if (response.statusCode == 200) {
        // Remove from local cache list
        final list = _hiveHelper.getMaterials().where((m) => m.id != materialId).toList();
        _hiveHelper.saveMaterials(list);
        return true;
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['error'] ?? 'Delete failed');
      }
    } on SocketException {
      throw Exception('Koneksi internet mati. Hapus materi hanya dapat dilakukan saat online.');
    }
  }

  // ═══════════════════════════════════════════
  // 3. Chat RAG Endpoints
  // ═══════════════════════════════════════════

  Future<Map<String, dynamic>> sendChatMessage(int materialId, String message, int? sessionId) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConstants.baseUrl}/chat/send'),
        headers: _getHeaders(),
        body: jsonEncode({
          'materialId': materialId,
          'message': message,
          'sessionId': sessionId,
        }),
      );
      
      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        // Append message to cached chat history list
        final chatHistory = _hiveHelper.getChatHistory(materialId);
        chatHistory.add(ChatMessage(role: 'user', content: message, createdAt: DateTime.now().toIso8601String()));
        chatHistory.add(ChatMessage(role: 'assistant', content: body['reply'] as String, createdAt: DateTime.now().toIso8601String()));
        _hiveHelper.saveChatHistory(materialId, chatHistory);
        
        return body; // contains { reply, sessionId }
      } else {
        throw Exception(body['error'] ?? 'Failed to send message');
      }
    } on SocketException {
      throw Exception('Koneksi internet mati. Anda hanya bisa mengirim pesan AI saat online.');
    }
  }

  Future<List<ChatMessage>> getChatHistory(int materialId) async {
    return _requestWrapper<List<ChatMessage>>(
      request: () => http.get(
        Uri.parse('${AppConstants.baseUrl}/chat/history/$materialId'),
        headers: _getHeaders(),
      ),
      onOnlineSuccess: (body) {
        final List<dynamic> sessions = body['sessions'] as List<dynamic>;
        List<ChatMessage> allMessages = [];
        
        if (sessions.isNotEmpty) {
          // Merge messages from all sessions for simplicity on frontend
          for (final session in sessions) {
            final List<dynamic> msgs = session['messages'] as List<dynamic>;
            allMessages.addAll(msgs.map((m) => ChatMessage.fromJson(m as Map<String, dynamic>)));
          }
        }
        
        // Cache to Hive Helper
        _hiveHelper.saveChatHistory(materialId, allMessages);
        return allMessages;
      },
      onOffline: () {
        return _hiveHelper.getChatHistory(materialId);
      },
    );
  }

  // ═══════════════════════════════════════════
  // 4. Content Generation (Summary, Flashcard, Quiz)
  // ═══════════════════════════════════════════

  // Summary
  Future<String> getSummary(int materialId, {bool forceGenerate = false}) async {
    if (!forceGenerate) {
      // Try to load online saved summary, fallback to local cache
      return _requestWrapper<String>(
        request: () => http.get(
          Uri.parse('${AppConstants.baseUrl}/content/saved/summary/$materialId'),
          headers: _getHeaders(),
        ),
        onOnlineSuccess: (body) {
          final content = body['summary']['content'] as String;
          _hiveHelper.saveSummary(materialId, content);
          return content;
        },
        onOffline: () {
          return _hiveHelper.getSummary(materialId) ?? 'Materi belum diringkas. Harap ringkas saat online.';
        },
      ).catchError((_) {
        // If not found in saved, generate it!
        return generateSummary(materialId);
      });
    } else {
      return generateSummary(materialId);
    }
  }

  Future<String> generateSummary(int materialId) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConstants.baseUrl}/content/generate/summary'),
        headers: _getHeaders(),
        body: jsonEncode({'materialId': materialId}),
      );
      
      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final content = body['summary'] as String;
        _hiveHelper.saveSummary(materialId, content);
        return content;
      } else {
        throw Exception(body['error'] ?? 'Summary generation failed');
      }
    } on SocketException {
      throw Exception('Koneksi internet mati. Ringkasan hanya dapat dibuat saat online.');
    }
  }

  // Flashcards
  Future<List<Flashcard>> getFlashcards(int materialId, {bool forceGenerate = false}) async {
    if (!forceGenerate) {
      return _requestWrapper<List<Flashcard>>(
        request: () => http.get(
          Uri.parse('${AppConstants.baseUrl}/content/saved/flashcards/$materialId'),
          headers: _getHeaders(),
        ),
        onOnlineSuccess: (body) {
          final List<dynamic> list = body['flashcards'] as List<dynamic>;
          final cards = list.map((c) => Flashcard.fromJson(c as Map<String, dynamic>)).toList();
          _hiveHelper.saveFlashcards(materialId, cards);
          return cards;
        },
        onOffline: () {
          return _hiveHelper.getFlashcards(materialId);
        },
      ).catchError((_) {
        return generateFlashcards(materialId);
      });
    } else {
      return generateFlashcards(materialId);
    }
  }

  Future<List<Flashcard>> generateFlashcards(int materialId) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConstants.baseUrl}/content/generate/flashcards'),
        headers: _getHeaders(),
        body: jsonEncode({'materialId': materialId, 'count': 10}),
      );
      
      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final List<dynamic> list = body['flashcards'] as List<dynamic>;
        final cards = list.map((c) => Flashcard.fromJson(c as Map<String, dynamic>)).toList();
        _hiveHelper.saveFlashcards(materialId, cards);
        return cards;
      } else {
        throw Exception(body['error'] ?? 'Flashcard generation failed');
      }
    } on SocketException {
      throw Exception('Koneksi internet mati. Flashcard hanya dapat dibuat saat online.');
    }
  }

  // Quizzes
  Future<List<QuizQuestion>> getQuiz(int materialId, {bool forceGenerate = false}) async {
    if (!forceGenerate) {
      return _requestWrapper<List<QuizQuestion>>(
        request: () => http.get(
          Uri.parse('${AppConstants.baseUrl}/content/saved/quizzes/$materialId'),
          headers: _getHeaders(),
        ),
        onOnlineSuccess: (body) {
          final List<dynamic> list = body['questions'] as List<dynamic>;
          final questions = list.map((q) => QuizQuestion.fromJson(q as Map<String, dynamic>)).toList();
          _hiveHelper.saveQuiz(materialId, questions);
          return questions;
        },
        onOffline: () {
          return _hiveHelper.getQuiz(materialId);
        },
      ).catchError((_) {
        return generateQuiz(materialId);
      });
    } else {
      return generateQuiz(materialId);
    }
  }

  Future<List<QuizQuestion>> generateQuiz(int materialId) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConstants.baseUrl}/content/generate/quiz'),
        headers: _getHeaders(),
        body: jsonEncode({'materialId': materialId, 'count': 5}),
      );
      
      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        final List<dynamic> list = body['questions'] as List<dynamic>;
        final questions = list.map((q) => QuizQuestion.fromJson(q as Map<String, dynamic>)).toList();
        _hiveHelper.saveQuiz(materialId, questions);
        return questions;
      } else {
        throw Exception(body['error'] ?? 'Quiz generation failed');
      }
    } on SocketException {
      throw Exception('Koneksi internet mati. Kuis hanya dapat dibuat saat online.');
    }
  }

  // ═══════════════════════════════════════════
  // 5. Stats and Streak Tracking
  // ═══════════════════════════════════════════

  Future<StudyStats> getStudyStats() async {
    return _requestWrapper<StudyStats>(
      request: () => http.get(
        Uri.parse('${AppConstants.baseUrl}/stats'),
        headers: _getHeaders(),
      ),
      onOnlineSuccess: (body) {
        final stats = StudyStats.fromJson(body['stats'] as Map<String, dynamic>);
        _hiveHelper.saveStudyStats(stats);
        return stats;
      },
      onOffline: () {
        return _hiveHelper.getStudyStats();
      },
    );
  }

  Future<void> logActivity(String activityType, int? materialId) async {
    try {
      await http.post(
        Uri.parse('${AppConstants.baseUrl}/stats/activity'),
        headers: _getHeaders(),
        body: jsonEncode({
          'activityType': activityType,
          'materialId': materialId,
        }),
      );
      
      // Optimistically update local statistics in Hive Helper
      final stats = _hiveHelper.getStudyStats();
      final todayStr = DateTime.now().toIso8601String().split('T')[0];
      
      int currentStreak = stats.currentStreak;
      if (stats.lastActivityDate != todayStr) {
        if (stats.lastActivityDate == null) {
          currentStreak = 1;
        } else {
          final lastDate = DateTime.parse(stats.lastActivityDate!);
          final diff = DateTime.now().difference(lastDate).inDays;
          if (diff == 1) {
            currentStreak += 1;
          } else if (diff > 1) {
            currentStreak = 1;
          }
        }
      }
      
      final updatedStats = StudyStats(
        currentStreak: currentStreak,
        lastActivityDate: todayStr,
        quizzesCompleted: stats.quizzesCompleted + (activityType == 'quiz' ? 1 : 0),
        flashcardsReviewed: stats.flashcardsReviewed + (activityType == 'flashcard' ? 1 : 0),
        totalActivities: stats.totalActivities + 1,
      );
      
      _hiveHelper.saveStudyStats(updatedStats);
    } catch (e) {
      // Silently fail if offline or database write fails
      debugPrint('⚠️ [ApiService] Failed to log activity to backend: $e');
    }
  }
}
