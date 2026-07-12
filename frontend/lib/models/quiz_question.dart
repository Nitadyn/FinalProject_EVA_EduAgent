class QuizQuestion {
  final int? id;
  final String question;
  final List<String> options;
  final String correctAnswer;

  QuizQuestion({
    this.id,
    required this.question,
    required this.options,
    required this.correctAnswer,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    var rawOptions = json['options'];
    List<String> parsedOptions = [];
    if (rawOptions is List) {
      parsedOptions = rawOptions.map((o) => o.toString()).toList();
    } else if (rawOptions is String) {
      // Sometimes it might come as a comma-separated or raw string
      parsedOptions = [rawOptions];
    }
    
    return QuizQuestion(
      id: json['id'] as int?,
      question: json['question'] as String,
      options: parsedOptions,
      correctAnswer: json['correctAnswer'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'question': question,
      'options': options,
      'correctAnswer': correctAnswer,
    };
  }
}
