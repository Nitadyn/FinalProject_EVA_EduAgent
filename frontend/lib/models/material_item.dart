class MaterialItem {
  final int id;
  final int userId;
  final String filename;
  final String originalName;
  final String fileType;
  final int chunkCount;
  final String uploadedAt;

  MaterialItem({
    required this.id,
    required this.userId,
    required this.filename,
    required this.originalName,
    required this.fileType,
    required this.chunkCount,
    required this.uploadedAt,
  });

  factory MaterialItem.fromJson(Map<String, dynamic> json) {
    return MaterialItem(
      id: json['id'] as int,
      userId: json['user_id'] as int,
      filename: json['filename'] as String,
      originalName: json['original_name'] as String,
      fileType: json['file_type'] as String,
      chunkCount: json['chunk_count'] as int,
      uploadedAt: json['uploaded_at'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'filename': filename,
      'original_name': originalName,
      'file_type': fileType,
      'chunk_count': chunkCount,
      'uploaded_at': uploadedAt,
    };
  }
}
