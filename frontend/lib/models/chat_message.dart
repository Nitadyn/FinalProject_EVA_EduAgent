class ChatMessage {
  final String role;
  final String content;
  final String? createdAt;

  ChatMessage({
    required this.role,
    required this.content,
    this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      role: json['role'] as String,
      content: json['content'] as String,
      createdAt: json['created_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'role': role,
      'content': content,
      'created_at': createdAt,
    };
  }

  bool get isUser => role == 'user';
}
