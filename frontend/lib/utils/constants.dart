import 'package:flutter/foundation.dart';

class AppConstants {
  static String get baseUrl {
    if (kIsWeb) {
      final host = Uri.base.host;
      return 'http://$host:8000';
    }
    return defaultTargetPlatform == TargetPlatform.android
        ? 'http://192.168.1.102:8000'
        : 'http://localhost:8000';
  }
  
  // Hive Box Names
  static const String userDataBox = 'userData';
  static const String studyStatsBox = 'studyStats';
  static const String materialsBox = 'materials';
  
  // Hive Keys
  static const String keyToken = 'token';
  static const String keyUserName = 'name';
  static const String keyUserEmail = 'email';
  static const String keyUserId = 'userId';
}
