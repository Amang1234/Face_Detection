// // import 'dart:math';
// // import 'package:camera/camera.dart';
// // import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
// // import 'package:image/image.dart' as img;
// // import '../models/liveness_result.dart';

// // class LivenessDetectionService {
// //   final List<Face> _faceHistory = [];
// //   final List<CameraImage> _imageHistory = [];
// //   final int historyLength = 10;

// //   LivenessResult analyzeLiveness(Face face, CameraImage cameraImage) {
// //     _faceHistory.add(face);
// //     _imageHistory.add(cameraImage);

// //     if (_faceHistory.length > historyLength) {
// //       _faceHistory.removeAt(0);
// //       _imageHistory.removeAt(0);
// //     }

// //     if (_faceHistory.length < 5) {
// //       return LivenessResult(
// //         status: LivenessStatus.unknown,
// //         confidence: 0.0,
// //         metrics: {},
// //         message: 'Analyzing...',
// //       );
// //     }

// //     final metrics = <String, double>{};

// //     final textureScore = _analyzeTexture(cameraImage);
// //     metrics['texture'] = textureScore;

// //     final motionScore = _analyzeMotion();
// //     metrics['motion'] = motionScore;

// //     final depthScore = _analyzeDepth(face);
// //     metrics['depth'] = depthScore;

// //     final reflectionScore = _analyzeReflection(cameraImage);
// //     metrics['reflection'] = reflectionScore;

// //     final microExpressionScore = _analyzeMicroExpressions();
// //     metrics['microExpression'] = microExpressionScore;

// //     final averageScore = (textureScore + motionScore + depthScore +
// //                           reflectionScore + microExpressionScore) / 5;

// //     LivenessStatus status;
// //     SpoofType? spoofType;

// //     if (averageScore > 0.7) {
// //       status = LivenessStatus.live;
// //     } else if (averageScore < 0.4) {
// //       status = LivenessStatus.spoof;
// //       spoofType = _detectSpoofType(metrics);
// //     } else {
// //       status = LivenessStatus.unknown;
// //     }

// //     return LivenessResult(
// //       status: status,
// //       confidence: averageScore,
// //       spoofType: spoofType,
// //       metrics: metrics,
// //       message: _generateMessage(status, averageScore, spoofType),
// //     );
// //   }

// //   double _analyzeTexture(CameraImage image) {
// //     try {
// //       final bytes = image.planes[0].bytes;
// //       final width = image.width;
// //       final height = image.height;

// //       double totalVariance = 0;
// //       int samples = 0;

// //       for (int y = 1; y < height - 1; y += 4) {
// //         for (int x = 1; x < width - 1; x += 4) {
// //           int index = y * width + x;
// //           if (index + 1 < bytes.length && index - 1 >= 0) {
// //             int dx = (bytes[index + 1] - bytes[index - 1]).abs();
// //             int dy = (bytes[index + width] - bytes[index - width]).abs();
// //             totalVariance += (dx + dy);
// //             samples++;
// //           }
// //         }
// //       }

// //       double avgVariance = samples > 0 ? totalVariance / samples : 0;

// //       double textureScore = (avgVariance / 100).clamp(0.0, 1.0);

// //       if (avgVariance < 10) {
// //         return 0.2;
// //       } else if (avgVariance > 50) {
// //         return 0.9;
// //       }

// //       return textureScore;
// //     } catch (e) {
// //       return 0.5;
// //     }
// //   }

// //   double _analyzeMotion() {
// //     if (_faceHistory.length < 3) return 0.5;

// //     double totalMovement = 0;
// //     for (int i = 1; i < _faceHistory.length; i++) {
// //       final prev = _faceHistory[i - 1].boundingBox;
// //       final curr = _faceHistory[i].boundingBox;

// //       double dx = (curr.left - prev.left).abs();
// //       double dy = (curr.top - prev.top).abs();
// //       totalMovement += sqrt(dx * dx + dy * dy);
// //     }

// //     double avgMovement = totalMovement / (_faceHistory.length - 1);

// //     if (avgMovement < 2) {
// //       return 0.3;
// //     } else if (avgMovement > 5 && avgMovement < 30) {
// //       return 0.9;
// //     } else if (avgMovement > 50) {
// //       return 0.4;
// //     }

// //     return 0.7;
// //   }

// //   double _analyzeDepth(Face face) {
// //     final headEulerAngleY = face.headEulerAngleY ?? 0;
// //     final headEulerAngleZ = face.headEulerAngleZ ?? 0;

// //     double angleVariation = (headEulerAngleY.abs() + headEulerAngleZ.abs()) / 2;

// //     if (angleVariation < 5) {
// //       return 0.3;
// //     } else if (angleVariation > 10) {
// //       return 0.8;
// //     }

// //     return 0.6;
// //   }

// //   double _analyzeReflection(CameraImage image) {
// //     try {
// //       final bytes = image.planes[0].bytes;
// //       int brightPixels = 0;
// //       int totalSampled = 0;

// //       for (int i = 0; i < bytes.length; i += 50) {
// //         if (bytes[i] > 200) brightPixels++;
// //         totalSampled++;
// //       }

// //       double brightRatio = brightPixels / totalSampled;

// //       if (brightRatio > 0.3) {
// //         return 0.3;
// //       }

// //       return 0.8;
// //     } catch (e) {
// //       return 0.5;
// //     }
// //   }

// //   double _analyzeMicroExpressions() {
// //     if (_faceHistory.length < 5) return 0.5;

// //     double smileProbChange = 0;
// //     double eyeOpenProbChange = 0;

// //     for (int i = 1; i < _faceHistory.length; i++) {
// //       final prev = _faceHistory[i - 1];
// //       final curr = _faceHistory[i];

// //       if (prev.smilingProbability != null && curr.smilingProbability != null) {
// //         smileProbChange += (curr.smilingProbability! - prev.smilingProbability!).abs();
// //       }

// //       if (prev.leftEyeOpenProbability != null && curr.leftEyeOpenProbability != null) {
// //         eyeOpenProbChange += (curr.leftEyeOpenProbability! - prev.leftEyeOpenProbability!).abs();
// //       }
// //     }

// //     double avgChange = (smileProbChange + eyeOpenProbChange) /
// //                        ((_faceHistory.length - 1) * 2);

// //     if (avgChange < 0.05) {
// //       return 0.3;
// //     } else if (avgChange > 0.1) {
// //       return 0.9;
// //     }

// //     return 0.6;
// //   }

// //   SpoofType _detectSpoofType(Map<String, double> metrics) {
// //     if (metrics['texture']! < 0.3 && metrics['reflection']! < 0.4) {
// //       return SpoofType.printedPhoto;
// //     } else if (metrics['reflection']! < 0.3) {
// //       return SpoofType.screenDisplay;
// //     } else if (metrics['motion']! < 0.3 && metrics['microExpression']! < 0.3) {
// //       return SpoofType.videoReplay;
// //     } else if (metrics['depth']! < 0.3) {
// //       return SpoofType.mask3D;
// //     }
// //     return SpoofType.unknown;
// //   }

// //   String _generateMessage(LivenessStatus status, double confidence, SpoofType? spoofType) {
// //     if (status == LivenessStatus.live) {
// //       return 'Live person detected';
// //     } else if (status == LivenessStatus.spoof) {
// //       switch (spoofType) {
// //         case SpoofType.printedPhoto:
// //           return 'Printed photo detected - Not a live person';
// //         case SpoofType.screenDisplay:
// //           return 'Screen display detected - Not a live person';
// //         case SpoofType.videoReplay:
// //           return 'Video replay detected - Not a live person';
// //         case SpoofType.mask3D:
// //           return '3D mask detected - Not a live person';
// //         default:
// //           return 'Spoof attempt detected - Not a live person';
// //       }
// //     }
// //     return 'Unable to verify liveness';
// //   }

// //   void reset() {
// //     _faceHistory.clear();
// //     _imageHistory.clear();
// //   }
// // }
// // ++++++++++++++++++++
// import 'dart:math';
// import 'package:camera/camera.dart';
// import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
// import 'package:image/image.dart' as img;
// import '../models/liveness_result.dart';

// class LivenessDetectionService {
//   final List<Face> _faceHistory = [];
//   final List<CameraImage> _imageHistory = [];
//   final int historyLength = 10;

//   LivenessResult analyzeLiveness(Face face, CameraImage cameraImage) {
//     _faceHistory.add(face);
//     _imageHistory.add(cameraImage);

//     if (_faceHistory.length > historyLength) {
//       _faceHistory.removeAt(0);
//       _imageHistory.removeAt(0);
//     }

//     if (_faceHistory.length < 5) {
//       return LivenessResult(
//         status: LivenessStatus.unknown,
//         confidence: 0.0,
//         metrics: {},
//         message: 'Analyzing...',
//       );
//     }

//     final metrics = <String, double>{};

//     final textureScore = _analyzeTexture(cameraImage);
//     metrics['texture'] = textureScore;

//     final motionScore = _analyzeMotion();
//     metrics['motion'] = motionScore;

//     final depthScore = _analyzeDepth(face);
//     metrics['depth'] = depthScore;

//     final reflectionScore = _analyzeReflection(cameraImage);
//     metrics['reflection'] = reflectionScore;

//     final microExpressionScore = _analyzeMicroExpressions();
//     metrics['microExpression'] = microExpressionScore;

//     final averageScore =
//         (textureScore +
//             motionScore +
//             depthScore +
//             reflectionScore +
//             microExpressionScore) /
//         5;

//     // ✅ Blink detection
//     final blinkDetected = _hasBlinkedRecently();
//     metrics['blink'] = blinkDetected ? 1.0 : 0.0;

//     // ✅ Check for very stable frames (video replay clue)
//     final stableFrame = _isFrameTooStable();

//     LivenessStatus status;
//     SpoofType? spoofType;

//     // ✅ Blink boosts confidence, but stable frames reduce it
//     double finalConfidence = averageScore;
//     if (blinkDetected) {
//       finalConfidence = max(finalConfidence, 0.8);
//     }
//     if (stableFrame) {
//       finalConfidence = min(finalConfidence, 0.5);
//     }

//     // ✅ Detect spoof type early
//     spoofType = _detectSpoofType(metrics);

//     // ✅ Extra condition for replay video detection
//     if (stableFrame && blinkDetected) {
//       spoofType = SpoofType.videoReplay;
//     }

//     if (spoofType == SpoofType.videoReplay) {
//       status = LivenessStatus.spoof;
//       finalConfidence = 0.3;
//     } else if (finalConfidence > 0.7 || blinkDetected) {
//       status = LivenessStatus.live;
//     } else if (finalConfidence < 0.4) {
//       status = LivenessStatus.spoof;
//     } else {
//       status = LivenessStatus.unknown;
//     }

//     return LivenessResult(
//       status: status,
//       confidence: finalConfidence,
//       spoofType: spoofType,
//       metrics: metrics,
//       message: _generateMessage(
//         status,
//         finalConfidence,
//         spoofType,
//         blinkDetected,
//       ),
//     );
//   }

//   // ✅ Blink detection helper
//   bool _hasBlinkedRecently() {
//     if (_faceHistory.length < 3) return false;

//     const double closedThreshold = 0.3;
//     const double openThreshold = 0.7;

//     bool wasOpen = false;
//     bool closedDetected = false;
//     bool reopened = false;

//     for (final face in _faceHistory) {
//       final left = face.leftEyeOpenProbability ?? 0.5;
//       final right = face.rightEyeOpenProbability ?? 0.5;
//       final eyeAvg = (left + right) / 2;

//       if (eyeAvg > openThreshold) {
//         if (closedDetected) reopened = true;
//         wasOpen = true;
//       } else if (eyeAvg < closedThreshold && wasOpen) {
//         closedDetected = true;
//       }
//     }

//     return wasOpen && closedDetected && reopened;
//   }

//   // ✅ Detect very low head movement (video playback clue)
//   bool _isFrameTooStable() {
//     if (_faceHistory.length < 5) return false;

//     double totalMovement = 0;
//     for (int i = 1; i < _faceHistory.length; i++) {
//       final prev = _faceHistory[i - 1].boundingBox;
//       final curr = _faceHistory[i].boundingBox;
//       totalMovement += sqrt(
//         pow(curr.left - prev.left, 2) + pow(curr.top - prev.top, 2),
//       );
//     }

//     double avgMovement = totalMovement / (_faceHistory.length - 1);
//     return avgMovement < 1.5; // almost no motion = replayed video
//   }

//   double _analyzeTexture(CameraImage image) {
//     try {
//       final bytes = image.planes[0].bytes;
//       final width = image.width;
//       final height = image.height;

//       double totalVariance = 0;
//       int samples = 0;

//       for (int y = 1; y < height - 1; y += 4) {
//         for (int x = 1; x < width - 1; x += 4) {
//           int index = y * width + x;
//           if (index + 1 < bytes.length && index - 1 >= 0) {
//             int dx = (bytes[index + 1] - bytes[index - 1]).abs();
//             int dy = (bytes[index + width] - bytes[index - width]).abs();
//             totalVariance += (dx + dy);
//             samples++;
//           }
//         }
//       }

//       double avgVariance = samples > 0 ? totalVariance / samples : 0;
//       double textureScore = (avgVariance / 100).clamp(0.0, 1.0);

//       if (avgVariance < 10) return 0.2;
//       if (avgVariance > 50) return 0.9;
//       return textureScore;
//     } catch (e) {
//       return 0.5;
//     }
//   }

//   double _analyzeMotion() {
//     if (_faceHistory.length < 3) return 0.5;

//     double totalMovement = 0;
//     for (int i = 1; i < _faceHistory.length; i++) {
//       final prev = _faceHistory[i - 1].boundingBox;
//       final curr = _faceHistory[i].boundingBox;

//       double dx = (curr.left - prev.left).abs();
//       double dy = (curr.top - prev.top).abs();
//       totalMovement += sqrt(dx * dx + dy * dy);
//     }

//     double avgMovement = totalMovement / (_faceHistory.length - 1);

//     if (avgMovement < 2) return 0.3;
//     if (avgMovement > 5 && avgMovement < 30) return 0.9;
//     if (avgMovement > 50) return 0.4;

//     return 0.7;
//   }

//   double _analyzeDepth(Face face) {
//     final headEulerAngleY = face.headEulerAngleY ?? 0;
//     final headEulerAngleZ = face.headEulerAngleZ ?? 0;

//     double angleVariation = (headEulerAngleY.abs() + headEulerAngleZ.abs()) / 2;

//     if (angleVariation < 5) return 0.3;
//     if (angleVariation > 10) return 0.8;
//     return 0.6;
//   }

//   double _analyzeReflection(CameraImage image) {
//     try {
//       final bytes = image.planes[0].bytes;
//       int brightPixels = 0;
//       int totalSampled = 0;

//       for (int i = 0; i < bytes.length; i += 50) {
//         if (bytes[i] > 200) brightPixels++;
//         totalSampled++;
//       }

//       double brightRatio = brightPixels / totalSampled;
//       if (brightRatio > 0.3) return 0.3;
//       return 0.8;
//     } catch (e) {
//       return 0.5;
//     }
//   }

//   double _analyzeMicroExpressions() {
//     if (_faceHistory.length < 5) return 0.5;

//     double smileProbChange = 0;
//     double eyeOpenProbChange = 0;

//     for (int i = 1; i < _faceHistory.length; i++) {
//       final prev = _faceHistory[i - 1];
//       final curr = _faceHistory[i];

//       if (prev.smilingProbability != null && curr.smilingProbability != null) {
//         smileProbChange += (curr.smilingProbability! - prev.smilingProbability!)
//             .abs();
//       }

//       if (prev.leftEyeOpenProbability != null &&
//           curr.leftEyeOpenProbability != null) {
//         eyeOpenProbChange +=
//             (curr.leftEyeOpenProbability! - prev.leftEyeOpenProbability!).abs();
//       }
//     }

//     double avgChange =
//         (smileProbChange + eyeOpenProbChange) / ((_faceHistory.length - 1) * 2);

//     if (avgChange < 0.05) return 0.3;
//     if (avgChange > 0.1) return 0.9;
//     return 0.6;
//   }

//   // ✅ Enhanced spoof type detection
//   SpoofType _detectSpoofType(Map<String, double> metrics) {
//     final motion = metrics['motion'] ?? 0.5;
//     final micro = metrics['microExpression'] ?? 0.5;
//     final reflection = metrics['reflection'] ?? 0.5;
//     final texture = metrics['texture'] ?? 0.5;
//     final blink = metrics['blink'] ?? 0.0;

//     if (texture < 0.3 && reflection < 0.4) {
//       return SpoofType.printedPhoto;
//     }
//     if (reflection < 0.3 && texture > 0.5) {
//       return SpoofType.screenDisplay;
//     }
//     if (motion > 0.2 &&
//         motion < 0.6 &&
//         micro > 0.3 &&
//         micro < 0.7 &&
//         blink > 0.0) {
//       return SpoofType.videoReplay;
//     }
//     if (metrics['depth']! > 0.5 && micro < 0.3) {
//       return SpoofType.mask3D;
//     }
//     return SpoofType.unknown;
//   }

//   String _generateMessage(
//     LivenessStatus status,
//     double confidence,
//     SpoofType? spoofType,
//     bool blinkDetected,
//   ) {
//     if (status == LivenessStatus.live && blinkDetected) {
//       return '✅ Blink detected - Live person confirmed';
//     } else if (status == LivenessStatus.live) {
//       return '✅ Live person detected';
//     } else if (status == LivenessStatus.spoof) {
//       switch (spoofType) {
//         case SpoofType.printedPhoto:
//           return '🖼️ Printed photo detected - Not a live person';
//         case SpoofType.screenDisplay:
//           return '💻 Screen display detected - Not a live person';
//         case SpoofType.videoReplay:
//           return '📹 Video replay detected - Not a live person';
//         case SpoofType.mask3D:
//           return '🎭 3D mask detected - Not a live person';
//         default:
//           return '⚠️ Spoof attempt detected - Not a live person';
//       }
//     }
//     return '❓ Unable to verify liveness';
//   }

//   void reset() {
//     _faceHistory.clear();
//     _imageHistory.clear();
//   }
// }
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../models/liveness_result.dart';

class LivenessDetectionService {
  final List<Face> _faceHistory = [];
  final List<CameraImage> _imageHistory = [];
  final int historyLength = 10;

  LivenessResult analyzeLiveness(Face face, CameraImage cameraImage) {
    _faceHistory.add(face);
    _imageHistory.add(cameraImage);

    if (_faceHistory.length > historyLength) {
      _faceHistory.removeAt(0);
      _imageHistory.removeAt(0);
    }

    if (_faceHistory.length < 5) {
      return LivenessResult(
        status: LivenessStatus.unknown,
        confidence: 0.0,
        metrics: {},
        message: 'Analyzing...',
      );
    }

    final metrics = <String, double>{};

    // ------------------ Basic metrics ------------------
    final textureScore = _analyzeTexture(cameraImage);
    final motionScore = _analyzeMotion();
    final depthScore = _analyzeDepth(face);
    final reflectionScore = _analyzeReflection(cameraImage);
    final microExpressionScore = _analyzeMicroExpressions();
    final brightnessScore = _analyzeBrightness(cameraImage);

    metrics['texture'] = textureScore;
    metrics['motion'] = motionScore;
    metrics['depth'] = depthScore;
    metrics['reflection'] = reflectionScore;
    metrics['microExpression'] = microExpressionScore;
    metrics['brightness'] = brightnessScore;

    // ------------------ Average score ------------------
    double averageScore =
        (textureScore +
            motionScore +
            depthScore +
            reflectionScore +
            microExpressionScore) /
        5;

    // ------------------ Blink detection ------------------
    final blinkDetected = _hasBlinkedRecently();
    metrics['blink'] = blinkDetected ? 1.0 : 0.0;

    // ------------------ Stable frame detection ------------------
    final stableFrame = _isFrameTooStable();

    // ------------------ Adjust confidence for brightness ------------------
    double confidenceModifier = 1.0;
    String brightnessMsg = '';
    if (brightnessScore < 0.25) {
      confidenceModifier = 0.5;
      brightnessMsg = '⚠️ Low lighting, liveness may be inaccurate';
    } else if (brightnessScore > 0.85) {
      confidenceModifier = 0.7;
      brightnessMsg = '⚠️ Too bright, avoid direct light';
    }

    double finalConfidence = averageScore * confidenceModifier;

    if (blinkDetected) finalConfidence = max(finalConfidence, 0.8);
    if (stableFrame) finalConfidence = min(finalConfidence, 0.5);

    // ------------------ Detect spoof type ------------------
    SpoofType? spoofType = _detectSpoofType(metrics);

    if (stableFrame && blinkDetected) spoofType = SpoofType.videoReplay;

    // ------------------ Determine status ------------------
    LivenessStatus status;
    if (spoofType == SpoofType.videoReplay) {
      status = LivenessStatus.spoof;
      finalConfidence = 0.3;
    } else if (finalConfidence > 0.7 || blinkDetected) {
      status = LivenessStatus.live;
    } else if (finalConfidence < 0.4) {
      status = LivenessStatus.spoof;
    } else {
      status = LivenessStatus.unknown;
    }

    // ------------------ Generate message ------------------
    String finalMessage = _generateMessage(
      status,
      finalConfidence,
      spoofType,
      blinkDetected,
    );
    if (brightnessMsg.isNotEmpty) finalMessage += '\n$brightnessMsg';

    return LivenessResult(
      status: status,
      confidence: finalConfidence,
      spoofType: spoofType,
      metrics: metrics,
      message: finalMessage,
    );
  }

  // ------------------ Helpers ------------------

  bool _hasBlinkedRecently() {
    if (_faceHistory.length < 3) return false;

    const double closedThreshold = 0.3;
    const double openThreshold = 0.7;

    bool wasOpen = false;
    bool closedDetected = false;
    bool reopened = false;

    for (final face in _faceHistory) {
      final left = face.leftEyeOpenProbability ?? 0.5;
      final right = face.rightEyeOpenProbability ?? 0.5;
      final eyeAvg = (left + right) / 2;

      if (eyeAvg > openThreshold) {
        if (closedDetected) reopened = true;
        wasOpen = true;
      } else if (eyeAvg < closedThreshold && wasOpen) {
        closedDetected = true;
      }
    }

    return wasOpen && closedDetected && reopened;
  }

  bool _isFrameTooStable() {
    if (_faceHistory.length < 5) return false;

    double totalMovement = 0;
    for (int i = 1; i < _faceHistory.length; i++) {
      final prev = _faceHistory[i - 1].boundingBox;
      final curr = _faceHistory[i].boundingBox;
      totalMovement += sqrt(
        pow(curr.left - prev.left, 2) + pow(curr.top - prev.top, 2),
      );
    }

    double avgMovement = totalMovement / (_faceHistory.length - 1);
    return avgMovement < 1.5;
  }

  double _analyzeTexture(CameraImage image) {
    try {
      final bytes = image.planes[0].bytes;
      final width = image.width;
      final height = image.height;

      double totalVariance = 0;
      int samples = 0;

      for (int y = 1; y < height - 1; y += 4) {
        for (int x = 1; x < width - 1; x += 4) {
          int index = y * width + x;
          if (index + 1 < bytes.length && index - 1 >= 0) {
            int dx = (bytes[index + 1] - bytes[index - 1]).abs();
            int dy = (bytes[index + width] - bytes[index - width]).abs();
            totalVariance += (dx + dy);
            samples++;
          }
        }
      }

      double avgVariance = samples > 0 ? totalVariance / samples : 0;
      double textureScore = (avgVariance / 100).clamp(0.0, 1.0);

      if (avgVariance < 10) return 0.2;
      if (avgVariance > 50) return 0.9;
      return textureScore;
    } catch (e) {
      return 0.5;
    }
  }

  double _analyzeMotion() {
    if (_faceHistory.length < 3) return 0.5;

    double totalMovement = 0;
    for (int i = 1; i < _faceHistory.length; i++) {
      final prev = _faceHistory[i - 1].boundingBox;
      final curr = _faceHistory[i].boundingBox;

      double dx = (curr.left - prev.left).abs();
      double dy = (curr.top - prev.top).abs();
      totalMovement += sqrt(dx * dx + dy * dy);
    }

    double avgMovement = totalMovement / (_faceHistory.length - 1);

    if (avgMovement < 2) return 0.3;
    if (avgMovement > 5 && avgMovement < 30) return 0.9;
    if (avgMovement > 50) return 0.4;

    return 0.7;
  }

  double _analyzeDepth(Face face) {
    final headEulerAngleY = face.headEulerAngleY ?? 0;
    final headEulerAngleZ = face.headEulerAngleZ ?? 0;

    double angleVariation = (headEulerAngleY.abs() + headEulerAngleZ.abs()) / 2;

    if (angleVariation < 5) return 0.3;
    if (angleVariation > 10) return 0.8;
    return 0.6;
  }

  double _analyzeReflection(CameraImage image) {
    try {
      final bytes = image.planes[0].bytes;
      int brightPixels = 0;
      int totalSampled = 0;

      for (int i = 0; i < bytes.length; i += 50) {
        if (bytes[i] > 200) brightPixels++;
        totalSampled++;
      }

      double brightRatio = brightPixels / totalSampled;
      if (brightRatio > 0.3) return 0.3;
      return 0.8;
    } catch (e) {
      return 0.5;
    }
  }

  double _analyzeMicroExpressions() {
    if (_faceHistory.length < 5) return 0.5;

    double smileProbChange = 0;
    double eyeOpenProbChange = 0;

    for (int i = 1; i < _faceHistory.length; i++) {
      final prev = _faceHistory[i - 1];
      final curr = _faceHistory[i];

      if (prev.smilingProbability != null && curr.smilingProbability != null) {
        smileProbChange += (curr.smilingProbability! - prev.smilingProbability!)
            .abs();
      }

      if (prev.leftEyeOpenProbability != null &&
          curr.leftEyeOpenProbability != null) {
        eyeOpenProbChange +=
            (curr.leftEyeOpenProbability! - prev.leftEyeOpenProbability!).abs();
      }
    }

    double avgChange =
        (smileProbChange + eyeOpenProbChange) / ((_faceHistory.length - 1) * 2);

    if (avgChange < 0.05) return 0.3;
    if (avgChange > 0.1) return 0.9;
    return 0.6;
  }

  double _analyzeBrightness(CameraImage image) {
    try {
      final yPlane = image.planes[0].bytes;
      int sum = 0;
      for (int i = 0; i < yPlane.length; i += 10) {
        sum += yPlane[i];
      }
      double avg = sum / (yPlane.length / 10);
      return (avg / 255).clamp(0.0, 1.0);
    } catch (e) {
      return 0.5;
    }
  }

  SpoofType _detectSpoofType(Map<String, double> metrics) {
    final motion = metrics['motion'] ?? 0.5;
    final micro = metrics['microExpression'] ?? 0.5;
    final reflection = metrics['reflection'] ?? 0.5;
    final texture = metrics['texture'] ?? 0.5;
    final blink = metrics['blink'] ?? 0.0;

    if (texture < 0.3 && reflection < 0.4) return SpoofType.printedPhoto;
    if (reflection < 0.3 && texture > 0.5) return SpoofType.screenDisplay;
    if (motion > 0.2 &&
        motion < 0.6 &&
        micro > 0.3 &&
        micro < 0.7 &&
        blink > 0.0)
      return SpoofType.videoReplay;
    if (metrics['depth']! > 0.5 && micro < 0.3) return SpoofType.mask3D;

    return SpoofType.unknown;
  }

  String _generateMessage(
    LivenessStatus status,
    double confidence,
    SpoofType? spoofType,
    bool blink,
  ) {
    if (status == LivenessStatus.live && blink) {
      return '✅ Blink detected - Live person confirmed';
    } else if (status == LivenessStatus.live) {
      return '✅ Live person detected';
    } else if (status == LivenessStatus.spoof) {
      switch (spoofType) {
        case SpoofType.printedPhoto:
          return '🖼️ Printed photo detected - Not a live person';
        case SpoofType.screenDisplay:
          return '💻 Screen display detected - Not a live person';
        case SpoofType.videoReplay:
          return '📹 Video replay detected - Not a live person';
        case SpoofType.mask3D:
          return '🎭 3D mask detected - Not a live person';
        default:
          return '⚠️ Spoof attempt detected - Not a live person';
      }
    }
    return '❓ Unable to verify liveness';
  }

  void reset() {
    _faceHistory.clear();
    _imageHistory.clear();
  }
}
