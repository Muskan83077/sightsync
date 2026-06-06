import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:camera/camera.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:google_mlkit_commons/google_mlkit_commons.dart';
import 'package:flutter_vision/flutter_vision.dart';

List<CameraDescription> cameras = [];
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  cameras = await availableCameras();

  runApp(const SightSyncApp());
}

class SightSyncApp extends StatelessWidget {
  const SightSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "SightSync",
      theme: ThemeData.dark(),
      home: const VoiceHomePage(),
    );
  }
}

class VoiceHomePage extends StatefulWidget {
  const VoiceHomePage({super.key});

  @override
  State<VoiceHomePage> createState() => _VoiceHomePageState();
}

class _VoiceHomePageState extends State<VoiceHomePage> {
  final FlutterTts tts = FlutterTts();
  final stt.SpeechToText speech = stt.SpeechToText();

  String spokenText = "Listening...";

  @override
  void initState() {
    super.initState();
    startApp();
  }

  Future<void> startApp() async {
    await tts.setLanguage("en-US");
    await tts.setSpeechRate(0.5);

    await tts.speak(
      "Welcome to SightSync. Say Detect, Currency, Help or Emergency",
    );

    await Future.delayed(const Duration(seconds: 6));

    startListening();
  }

  Future<void> startListening() async {
    bool available = await speech.initialize(
      onStatus: (status) {
        print("STATUS: $status");
      },
      onError: (error) {
        print("ERROR: $error");
      },
    );

    if (available) {
      await speech.listen(
        onResult: (result) async {
          setState(() {
            spokenText = result.recognizedWords;
          });

          String command = result.recognizedWords.toLowerCase();

          if (command.contains("help")) {
            await tts.speak(
              "Available commands are Detect, Currency and Emergency",
            );

            await Future.delayed(const Duration(seconds: 3));
            startListening();
          }

          if (command.contains("detect")) {
            await tts.speak("Object detection mode will start");

            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DetectScreen()),
            );
          }

          if (command.contains("currency")) {
            await tts.speak("Currency detection mode will start");

            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CurrencyScreen()),
            );
          }

          if (command.contains("emergency")) {
            await tts.speak("Emergency mode activated");

            await Future.delayed(const Duration(seconds: 3));
            startListening();
          }
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.mic, color: Colors.white, size: 100),
            const SizedBox(height: 20),
            const Text(
              "SightSync Listening...",
              style: TextStyle(color: Colors.white, fontSize: 24),
            ),
            const SizedBox(height: 20),
            Text(
              spokenText,
              style: const TextStyle(color: Colors.green, fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }
}

class DetectScreen extends StatefulWidget {
  const DetectScreen({super.key});

  @override
  State<DetectScreen> createState() => _DetectScreenState();
}

class _DetectScreenState extends State<DetectScreen> {
  CameraController? controller;
  final FlutterTts tts = FlutterTts();

  late final ImageLabeler imageLabeler;
  late FlutterVision vision;

  bool isDetecting = false;

  String detectedObject = "No object detected";
  String lastSpokenObject = "";

  @override
  void initState() {
    super.initState();

    imageLabeler = ImageLabeler(
      options: ImageLabelerOptions(confidenceThreshold: 0.7),
    );

    vision = FlutterVision();

    initCamera();
  }

  Future<void> initCamera() async {
    controller = CameraController(
      cameras.first,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    await controller!.initialize();

    await controller!.startImageStream((CameraImage image) async {
      if (isDetecting) return;

      isDetecting = true;

      try {
        final allBytes = <int>[];

        for (final plane in image.planes) {
          allBytes.addAll(plane.bytes);
        }

        final bytes = Uint8List.fromList(allBytes);

        final rotation =
            InputImageRotationValue.fromRawValue(
              cameras.first.sensorOrientation,
            ) ??
            InputImageRotation.rotation0deg;

        final metadata = InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: image.planes.first.bytesPerRow,
        );

        final inputImage = InputImage.fromBytes(
          bytes: bytes,
          metadata: metadata,
        );

        final labels = await imageLabeler.processImage(inputImage);

        if (labels.isNotEmpty) {
          detectedObject = labels.first.label;

          if (detectedObject != lastSpokenObject) {
            lastSpokenObject = detectedObject;
            await tts.speak(detectedObject);
          }
        } else {
          detectedObject = "No object detected";
        }

        if (mounted) setState(() {});
      } catch (e) {
        print(e);
      }

      isDetecting = false;
    });

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    imageLabeler.close();
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (controller == null || !controller!.value.isInitialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Object Detection")),
      body: CameraPreview(controller!),
    );
  }
}

class CurrencyScreen extends StatelessWidget {
  const CurrencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Currency Detection")),
      body: const Center(
        child: Text(
          "Currency Detection Screen",
          style: TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}
