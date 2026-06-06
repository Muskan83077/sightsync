import 'package:flutter/material.dart';

class CameraScreen extends StatelessWidget {
  const CameraScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Object Detection")),
      body: const Center(
        child: Text("Camera Opened", style: TextStyle(fontSize: 24)),
      ),
    );
  }
}
