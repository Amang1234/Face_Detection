import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../services/camera_service.dart';
import '../services/liveness_detection_service.dart';
import '../services/face_auth_service.dart';
import '../models/liveness_result.dart';

enum AuthMode { enroll, authenticate }

class CameraScreen extends StatefulWidget {
  final AuthMode mode;

  const CameraScreen({Key? key, required this.mode}) : super(key: key);

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final CameraService _cameraService = CameraService();
  final LivenessDetectionService _livenessService = LivenessDetectionService();
  final FaceAuthService _authService = FaceAuthService();

  bool _isInitialized = false;
  bool _isProcessing = false;
  bool _autoCaptured = false;
  int _liveFrameCount = 0;

  static const int _requiredLiveFrames = 6; // ~0.6 sec

  LivenessResult? _livenessResult;
  Face? _detectedFace;

  String _statusMessage = 'Initializing...';
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      await _cameraService.initialize();
      setState(() {
        _isInitialized = true;
        _statusMessage = 'Position your face inside the circle';
      });
      _startImageStream();
    } catch (e) {
      setState(() {
        _statusMessage = 'Camera initialization failed: $e';
      });
    }
  }

  void _startImageStream() {
    _cameraService.controller?.startImageStream((CameraImage image) async {
      if (!mounted || _autoCaptured) return;
      if (_isProcessing) return;

      _isProcessing = true;

      try {
        final faces = await _cameraService.detectFaces(image);

        if (faces.isEmpty) {
          _liveFrameCount = 0;
          _isProcessing = false;
          return;
        }

        final face = faces.first;
        final result = _livenessService.analyzeLiveness(face, image);

        if (!mounted) return;

        setState(() {
          _detectedFace = face;
          _livenessResult = result;
          _statusMessage = "${result.message}\n${result.displayMessage}";
        });

        // 🟢 GREEN → AUTO CAPTURE
        if (result.isLive) {
          _liveFrameCount++;

          if (_liveFrameCount >= _requiredLiveFrames) {
            _autoCaptured = true;

            // VERY IMPORTANT
            await _cameraService.controller?.stopImageStream();

            await _captureAndProcess();
          }
        } else {
          _liveFrameCount = 0;
        }
      } catch (e) {
        debugPrint("Auto capture error: $e");
      }

      _isProcessing = false;
    });
  }

  Future<void> _captureAndProcess() async {
    try {
      if (widget.mode == AuthMode.enroll) {
        final file = await _cameraService.controller!.takePicture();
        await _authService.enrollUser("User", _detectedFace!);
        Navigator.pop(context, file.path);
      } else {
        final user = await _authService.authenticate(_detectedFace!);
        Navigator.pop(context);
      }
    } catch (e) {
      _autoCaptured = false;
      _liveFrameCount = 0;
      _startImageStream();
    }
  }

  // Future<void> _captureAndProcess() async {
  //   if (_detectedFace == null) {
  //     _showMessage("No face detected");
  //     return;
  //   }

  //   if (_livenessResult == null || !_livenessResult!.isLive) {
  //     _showMessage("Please blink or move to confirm liveness");
  //     return;
  //   }

  //   await _cameraService.controller?.stopImageStream();

  //   if (widget.mode == AuthMode.enroll) {
  //     _showEnrollDialog();
  //   } else {
  //     _performAuthentication();
  //   }
  // }

  Future<void> _showEnrollDialog() async {
    try {
      final imagePath = await _captureImage();

      await _authService.enrollUser(
        _nameController.text.trim(),
        _detectedFace!,
      );

      Navigator.pop(context, imagePath); // 🔥 RETURN IMAGE TO HOME
    } catch (e) {
      Navigator.pop(context);
      _showMessage("Enrollment failed: $e");
      _startImageStream();
    }
  }

  Future<void> _performAuthentication() async {
    try {
      final matchedUser = await _authService.authenticate(_detectedFace!);

      if (matchedUser != null) {
        _showSuccessDialog(
          "Authentication Successful!\nWelcome ${matchedUser.userName}",
        );
      } else {
        _showErrorDialog("Authentication Failed!\nUser not recognized");
      }
    } catch (e) {
      _showMessage("Authentication error: $e");
      _startImageStream();
    }
  }

  void _showSuccessDialog(String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.check_circle, color: Colors.green, size: 30),
            SizedBox(width: 10),
            Text("Success"),
          ],
        ),
        content: Text(msg),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.error, color: Colors.red, size: 30),
            SizedBox(width: 10),
            Text("Failed"),
          ],
        ),
        content: Text(msg),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void dispose() {
    _cameraService.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.mode == AuthMode.enroll ? "Face Detection" : "Authenticate",
        ),
        backgroundColor: widget.mode == AuthMode.enroll
            ? Colors.blue
            : Colors.green,
        foregroundColor: Colors.white,
      ),
      body: _isInitialized
          ? Stack(
              children: [
                /// Background camera (blurred look)
                // Positioned.fill(
                //   child: CameraPreview(_cameraService.controller!),
                // ),

                /// Aadhaar-style circular camera window
                Positioned(
                  top: 200,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          width: 5,
                          color: _livenessResult?.isLive == true
                              ? Colors.green
                              : Colors.red,
                        ),
                      ),

                      child: ClipOval(
                        child: FittedBox(
                          fit: BoxFit
                              .cover, // <--- FIX: camera now fills circle properly
                          child: SizedBox(
                            width: _cameraService
                                .controller!
                                .value
                                .previewSize!
                                .height,
                            height: _cameraService
                                .controller!
                                .value
                                .previewSize!
                                .width,
                            child: CameraPreview(_cameraService.controller!),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                /// Status message
                Positioned(
                  top: 50,
                  left: 0,
                  right: 0,
                  child: Text(
                    _statusMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                /// Capture / Verify button
                // Positioned(
                //   bottom: 140,
                //   left: 0,
                //   right: 0,
                //   child: Center(
                //     child: FloatingActionButton.extended(
                //       onPressed: (_livenessResult?.isLive ?? false)
                //           ? _captureAndProcess
                //           : null,
                //       backgroundColor: (_livenessResult?.isLive ?? false)
                //           ? Colors.green
                //           : Colors.grey,
                //       icon: const Icon(Icons.camera_alt),
                //       label: Text(
                //         widget.mode == AuthMode.enroll ? "Capture" : "Verify",
                //       ),
                //     ),
                //   ),
                // ),
              ],
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }

  Future<String> _captureImage() async {
    final XFile file = await _cameraService.controller!.takePicture();
    return file.path;
  }
}
