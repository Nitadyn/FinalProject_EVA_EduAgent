class StudyStats {
  final int currentStreak;
  final String? lastActivityDate;
  final int quizzesCompleted;
  final int flashcardsReviewed;
  final int totalActivities;

  StudyStats({
    required this.currentStreak,
    this.lastActivityDate,
    required this.quizzesCompleted,
    required this.flashcardsReviewed,
    required this.totalActivities,
  });

  factory StudyStats.fromJson(Map<String, dynamic> json) {
    return StudyStats(
      currentStreak: json['currentStreak'] as int? ?? 0,
      lastActivityDate: json['lastActivityDate'] as String?,
      quizzesCompleted: json['quizzesCompleted'] as int? ?? 0,
      flashcardsReviewed: json['flashcardsReviewed'] as int? ?? 0,
      totalActivities: json['totalActivities'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'currentStreak': currentStreak,
      'lastActivityDate': lastActivityDate,
      'quizzesCompleted': quizzesCompleted,
      'flashcardsReviewed': flashcardsReviewed,
      'totalActivities': totalActivities,
    };
  }
}
