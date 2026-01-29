import 'dart:io';

import 'package:flutter/material.dart';
import 'camera_screen.dart';
import '../services/face_auth_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FaceAuthService _authService = FaceAuthService();
  int _enrolledCount = 0;
  String? _lastEnrolledImagePath;

  @override
  void initState() {
    super.initState();
    _loadEnrolledCount();
  }

  Future<void> _loadEnrolledCount() async {
    final users = await _authService.getEnrolledUsers();
    setState(() {
      _enrolledCount = users.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Face Authentication'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.face, size: 100, color: Colors.blue),
              const SizedBox(height: 30),
              Text(
                'Secure Face Authentication',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Advanced liveness detection prevents spoofing',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    //////////
                    final imagePath = await Navigator.push<String>(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const CameraScreen(mode: AuthMode.enroll),
                      ),
                    );

                    if (imagePath != null) {
                      setState(() {
                        _lastEnrolledImagePath = imagePath;
                      });
                      // _loadEnrolledCount();
                    }
                  },
                  // icon: const Icon(Icons.person_add),
                  label: const Text('Face Detection'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    textStyle: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              if (_lastEnrolledImagePath != null) ...[
                const SizedBox(height: 10),
                ClipOval(
                  child: Image.file(
                    File(_lastEnrolledImagePath!),
                    width: 120,
                    height: 120,
                    fit: BoxFit.cover,
                  ),
                ),
              ],

              // SizedBox(
              //   width: double.infinity,
              //   height: 56,
              //   child: ElevatedButton.icon(
              //     onPressed: () async {
              //       await Navigator.push(
              //         context,
              //         MaterialPageRoute(
              //           builder: (context) => const CameraScreen(
              //             mode: AuthMode.enroll,
              //           ),
              //         ),
              //       );
              //       _loadEnrolledCount();
              //     },
              //     icon: const Icon(Icons.person_add),
              //     label: const Text('Enroll New User'),
              //     style: ElevatedButton.styleFrom(
              //       backgroundColor: Colors.blue,
              //       foregroundColor: Colors.white,
              //       textStyle: const TextStyle(
              //         fontSize: 18,
              //         fontWeight: FontWeight.w600,
              //       ),
              //     ),
              //   ),
              // ),
            ],
          ),
        ),
      ),
    );
  }
}
