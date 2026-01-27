import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:path_provider/path_provider.dart';
import '../models/face_data.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceStorageService {
  static const String _fileName = 'enrolled_faces.json';

  Future<String> _getFilePath() async {
    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/$_fileName';
  }

  Future<List<FaceData>> loadEnrolledFaces() async {
    try {
      final filePath = await _getFilePath();
      final file = File(filePath);
      
      if (!await file.exists()) {
        return [];
      }

      final jsonString = await file.readAsString();
      final List<dynamic> jsonList = json.decode(jsonString);
      
      return jsonList.map((json) => FaceData.fromJson(json)).toList();
    } catch (e) {
      print('Error loading enrolled faces: $e');
      return [];
    }
  }

  Future<void> saveEnrolledFaces(List<FaceData> faces) async {
    try {
      final filePath = await _getFilePath();
      final file = File(filePath);
      
      final jsonList = faces.map((face) => face.toJson()).toList();
      final jsonString = json.encode(jsonList);
      
      await file.writeAsString(jsonString);
    } catch (e) {
      print('Error saving enrolled faces: $e');
      throw Exception('Failed to save face data');
    }
  }

  Future<void> enrollFace(String userName, Face face) async {
    final faceEmbedding = _extractFaceEmbedding(face);
    
    final faceData = FaceData(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      faceEmbedding: faceEmbedding,
      enrolledAt: DateTime.now(),
      userName: userName,
    );

    final enrolledFaces = await loadEnrolledFaces();
    enrolledFaces.add(faceData);
    await saveEnrolledFaces(enrolledFaces);
  }

  List<double> _extractFaceEmbedding(Face face) {
    final embedding = <double>[];
    
    embedding.add(face.boundingBox.width.toDouble());
    embedding.add(face.boundingBox.height.toDouble());
    
    if (face.landmarks.isNotEmpty) {
      for (final landmark in face.landmarks.values) {
        if (landmark != null) {
          embedding.add(landmark.position.x.toDouble());
          embedding.add(landmark.position.y.toDouble());
        }
      }
    }
    
    embedding.add(face.headEulerAngleY ?? 0.0);
    embedding.add(face.headEulerAngleZ ?? 0.0);
    embedding.add(face.headEulerAngleX ?? 0.0);
    
    if (face.contours.isNotEmpty) {
      for (final contour in face.contours.values) {
        if (contour != null && contour.points.isNotEmpty) {
          embedding.add(contour.points.first.x.toDouble());
          embedding.add(contour.points.first.y.toDouble());
        }
      }
    }
    
    while (embedding.length < 128) {
      embedding.add(0.0);
    }
    
    return embedding.take(128).toList();
  }

  double compareFaces(Face face1, List<double> embedding2) {
    final embedding1 = _extractFaceEmbedding(face1);
    
    double dotProduct = 0.0;
    double norm1 = 0.0;
    double norm2 = 0.0;
    
    for (int i = 0; i < embedding1.length && i < embedding2.length; i++) {
      dotProduct += embedding1[i] * embedding2[i];
      norm1 += embedding1[i] * embedding1[i];
      norm2 += embedding2[i] * embedding2[i];
    }
    
    if (norm1 == 0 || norm2 == 0) return 0.0;
    
    return dotProduct / (sqrt(norm1) * sqrt(norm2));
  }

  Future<void> deleteAllFaces() async {
    await saveEnrolledFaces([]);
  }
}
