import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../models/face_data.dart';
import 'face_storage_service.dart';

class FaceAuthService {
  final FaceStorageService _storageService = FaceStorageService();
  static const double matchThreshold = 0.6;

  Future<FaceData?> authenticate(Face face) async {
    final enrolledFaces = await _storageService.loadEnrolledFaces();
    
    if (enrolledFaces.isEmpty) {
      return null;
    }

    FaceData? bestMatch;
    double highestSimilarity = 0.0;

    for (final enrolledFace in enrolledFaces) {
      final similarity = _storageService.compareFaces(
        face,
        enrolledFace.faceEmbedding,
      );

      if (similarity > highestSimilarity) {
        highestSimilarity = similarity;
        bestMatch = enrolledFace;
      }
    }

    if (highestSimilarity >= matchThreshold) {
      return bestMatch;
    }

    return null;
  }

  Future<void> enrollUser(String userName, Face face) async {
    await _storageService.enrollFace(userName, face);
  }

  Future<List<FaceData>> getEnrolledUsers() async {
    return await _storageService.loadEnrolledFaces();
  }

  Future<void> deleteAllUsers() async {
    await _storageService.deleteAllFaces();
  }
}
