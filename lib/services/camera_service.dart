import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:face_auth_app/models/liveness_result.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_commons/google_mlkit_commons.dart';
import 'package:flutter/material.dart';
import 'camera_service.dart';

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_commons/google_mlkit_commons.dart';

class CameraService {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  CameraDescription? _activeCamera;

  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true,
      enableClassification: true,
      enableTracking: true,
      enableContours: true,
      performanceMode: FaceDetectorMode.fast,
    ),
  );

  bool _isDetecting = false;

  /// Initialize the camera
  Future<void> initialize() async {
    _cameras = await availableCameras();

    if (_cameras == null || _cameras!.isEmpty) {
      throw Exception('No cameras available');
    }

    _activeCamera = _cameras!.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.front,
      orElse: () => _cameras!.first,
    );

    _cameraController = CameraController(
      _activeCamera!,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: defaultTargetPlatform == TargetPlatform.iOS
          ? ImageFormatGroup.bgra8888
          : ImageFormatGroup.yuv420,
    );

    await _cameraController!.initialize();
  }

  CameraController? get controller => _cameraController;

  /// Convert Android sensor orientation to InputImageRotation
  InputImageRotation _getRotation() {
    if (_activeCamera == null) return InputImageRotation.rotation0deg;
    final sensorOrientation = _activeCamera!.sensorOrientation;

    switch (sensorOrientation) {
      case 0:
        return InputImageRotation.rotation0deg;
      case 90:
        return InputImageRotation.rotation90deg;
      case 180:
        return InputImageRotation.rotation180deg;
      case 270:
        return InputImageRotation.rotation270deg;
      default:
        return InputImageRotation.rotation0deg;
    }
  }

  /// Detect faces from the camera stream
  Future<List<Face>> detectFaces(CameraImage image) async {
    if (_isDetecting) return [];
    _isDetecting = true;

    try {
      InputImage inputImage;

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // iOS uses BGRA8888 directly
        final WriteBuffer allBytes = WriteBuffer();
        for (final Plane plane in image.planes) {
          allBytes.putUint8List(plane.bytes);
        }
        final bytes = allBytes.done().buffer.asUint8List();

        inputImage = InputImage.fromBytes(
          bytes: bytes,
          metadata: InputImageMetadata(
            size: Size(image.width.toDouble(), image.height.toDouble()),
            rotation: _getRotation(),
            format: InputImageFormat.bgra8888,
            bytesPerRow: image.planes.first.bytesPerRow,
          ),
        );
      } else {
        // Android uses YUV_420_888 → convert to NV21
        final bytes = _convertYUV420ToNV21(image);
        inputImage = InputImage.fromBytes(
          bytes: bytes,
          metadata: InputImageMetadata(
            size: Size(image.width.toDouble(), image.height.toDouble()),
            rotation: _getRotation(),
            format: InputImageFormat.nv21,
            bytesPerRow: image.width,
          ),
        );
      }

      final faces = await _faceDetector.processImage(inputImage);
      if (faces.length == 1) {
        return faces; // return the single face
      } else if (faces.isEmpty) {
        return []; // no face detected
      } else {
        // multiple faces detected, ignore this frame
        print('Multiple faces detected: ignoring frame');
        return [];
      }
      // return faces;
    } catch (e) {
      print('Face detection error: $e');
      return [];
    } finally {
      _isDetecting = false;
    }
  }

  /// Convert YUV420_888 image to NV21 (Android only)
  Uint8List _convertYUV420ToNV21(CameraImage image) {
    final int width = image.width;
    final int height = image.height;
    final int ySize = width * height;
    final int uvSize = width * height ~/ 2;

    final nv21 = Uint8List(ySize + uvSize);
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    int uvIndex = ySize;

    // Copy Y plane
    for (int i = 0; i < height; i++) {
      final int yRow = i * yPlane.bytesPerRow;
      nv21.setRange(i * width, i * width + width, yPlane.bytes, yRow);
    }

    // Copy interleaved VU
    for (int i = 0; i < height ~/ 2; i++) {
      int uRow = i * uPlane.bytesPerRow;
      int vRow = i * vPlane.bytesPerRow;
      for (int j = 0; j < width ~/ 2; j++) {
        nv21[uvIndex++] = vPlane.bytes[vRow + j * vPlane.bytesPerPixel!];
        nv21[uvIndex++] = uPlane.bytes[uRow + j * uPlane.bytesPerPixel!];
      }
    }

    return nv21;
  }

  /// Dispose resources
  Future<void> dispose() async {
    await _cameraController?.dispose();
    await _faceDetector.close();
  }
}
