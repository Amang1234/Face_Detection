import 'dart:developer';
import 'dart:ui' as ui;
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_commons/google_mlkit_commons.dart';

/// --------------------
/// ENUMS AND MODELS
/// --------------------

enum LivenessStatus { live, spoof, unknown }

enum SpoofType { printedPhoto, screenDisplay, videoReplay, mask3D, unknown }

class LivenessResult {
  final LivenessStatus status;
  final double confidence;
  final SpoofType? spoofType;
  final Map<String, double> metrics;
  final String message;

  LivenessResult({
    required this.status,
    required this.confidence,
    this.spoofType,
    required this.metrics,
    required this.message,
  });

  bool get isLive => status == LivenessStatus.live && confidence > 0.5;

  String get displayMessage {
    log(confidence.toString());
    log(isLive.toString());
    if (isLive) {
      log(confidence.toString());
      return '✅ Live Person Detected (${(confidence * 100).toStringAsFixed(1)}%)';
    } else if (status == LivenessStatus.spoof) {
      String spoofMsg = '⚠️ Spoof Detected';
      if (spoofType != null && spoofType != SpoofType.unknown) {
        spoofMsg += ' - ${_spoofTypeToString(spoofType!)}';
      }
      return '$spoofMsg (${(confidence * 100).toStringAsFixed(1)}%)';
    }
    return '❓ Unable to determine liveness';
  }

  String _spoofTypeToString(SpoofType type) {
    switch (type) {
      case SpoofType.printedPhoto:
        return 'Printed Photo';
      case SpoofType.screenDisplay:
        return 'Screen Display';
      case SpoofType.videoReplay:
        return 'Video Replay';
      case SpoofType.mask3D:
        return '3D Mask';
      case SpoofType.unknown:
        return 'Unknown';
    }
  }
}
