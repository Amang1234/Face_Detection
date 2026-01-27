class FaceData {
  final String id;
  final List<double> faceEmbedding;
  final DateTime enrolledAt;
  final String userName;

  FaceData({
    required this.id,
    required this.faceEmbedding,
    required this.enrolledAt,
    required this.userName,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'faceEmbedding': faceEmbedding,
        'enrolledAt': enrolledAt.toIso8601String(),
        'userName': userName,
      };

  factory FaceData.fromJson(Map<String, dynamic> json) => FaceData(
        id: json['id'],
        faceEmbedding: List<double>.from(json['faceEmbedding']),
        enrolledAt: DateTime.parse(json['enrolledAt']),
        userName: json['userName'],
      );
}
