class Flashcard {
  final int? id;
  final String front;
  final String back;

  Flashcard({
    this.id,
    required this.front,
    required this.back,
  });

  factory Flashcard.fromJson(Map<String, dynamic> json) {
    return Flashcard(
      id: json['id'] as int?,
      front: json['front'] as String,
      back: json['back'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'front': front,
      'back': back,
    };
  }
}
