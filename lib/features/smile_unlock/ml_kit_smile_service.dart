import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/log.dart';
import 'smile_service.dart';

/// Front camera + on-device ML Kit face detection with classification.
/// Frames are analysed in memory and dropped; nothing is saved or sent.
class MlKitSmileService implements SmileService {
  CameraController? _camera;
  FaceDetector? _detector;
  bool _busy = false;
  bool _stopped = false;

  static const _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  @override
  Future<SmileStartResult> start(void Function(SmileReading reading) onReading) async {
    try {
      final status = await Permission.camera.request();
      if (!(status.isGranted || status.isLimited)) return SmileStartResult.permissionDenied;

      final cameras = await availableCameras();
      CameraDescription? front;
      for (final c in cameras) {
        if (c.lensDirection == CameraLensDirection.front) {
          front = c;
          break;
        }
      }
      if (front == null) return SmileStartResult.noFrontCamera;
      if (_stopped) return SmileStartResult.error;

      final camera = CameraController(
        front,
        ResolutionPreset.low,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
      );
      _camera = camera;
      await camera.initialize();
      if (_stopped) {
        await _release();
        return SmileStartResult.error;
      }
      _detector = FaceDetector(
        options: FaceDetectorOptions(
          enableClassification: true,
          performanceMode: FaceDetectorMode.fast,
          minFaceSize: 0.15,
        ),
      );
      final description = front;
      await camera.startImageStream((image) => _onImage(image, description, onReading));
      return SmileStartResult.started;
    } on CameraException catch (e) {
      logWarn('camera failed: ${e.code}');
      await _release();
      final denied = e.code.contains('AccessDenied') || e.code.contains('Restricted');
      return denied ? SmileStartResult.permissionDenied : SmileStartResult.error;
    } on Object catch (e) {
      logWarn('smile start failed: ${e.runtimeType}');
      await _release();
      return SmileStartResult.error;
    }
  }

  Future<void> _onImage(
    CameraImage image,
    CameraDescription description,
    void Function(SmileReading reading) onReading,
  ) async {
    final detector = _detector;
    final camera = _camera;
    if (_busy || _stopped || detector == null || camera == null) return;
    _busy = true;
    try {
      final input = _toInputImage(image, description, camera.value.deviceOrientation);
      if (input == null) return;
      final faces = await detector.processImage(input);
      if (_stopped) return;
      if (faces.isEmpty) {
        onReading(const SmileReading.noFace());
        return;
      }
      Face largest = faces.first;
      for (final f in faces) {
        final a = f.boundingBox.width * f.boundingBox.height;
        if (a > largest.boundingBox.width * largest.boundingBox.height) largest = f;
      }
      onReading(SmileReading(faceFound: true, smile: largest.smilingProbability ?? 0));
    } on Object catch (e) {
      // Never log frame contents, only that something went wrong.
      logWarn('smile frame skipped: ${e.runtimeType}');
    } finally {
      _busy = false;
    }
  }

  InputImage? _toInputImage(CameraImage image, CameraDescription camera, DeviceOrientation orientation) {
    final sensor = camera.sensorOrientation;
    InputImageRotation? rotation;
    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(sensor);
    } else {
      final deviceDegrees = _orientations[orientation];
      if (deviceDegrees == null) return null;
      final compensation = camera.lensDirection == CameraLensDirection.front
          ? (sensor + deviceDegrees) % 360
          : (sensor - deviceDegrees + 360) % 360;
      rotation = InputImageRotationValue.fromRawValue(compensation);
    }
    if (rotation == null) return null;

    final raw = image.format.raw;
    if (raw is! int) return null;
    final format = InputImageFormatValue.fromRawValue(raw);
    if (format == null) return null;
    if (Platform.isAndroid && format != InputImageFormat.nv21) return null;
    if (Platform.isIOS && format != InputImageFormat.bgra8888) return null;
    if (image.planes.length != 1) return null;
    final plane = image.planes.first;

    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  @override
  Widget buildPreview() {
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized) return const SizedBox.shrink();
    return CameraPreview(camera);
  }

  @override
  Future<void> stop() async {
    _stopped = true;
    await _release();
  }

  Future<void> _release() async {
    final camera = _camera;
    _camera = null;
    final detector = _detector;
    _detector = null;
    try {
      if (camera != null) {
        if (camera.value.isStreamingImages) await camera.stopImageStream();
        await camera.dispose();
      }
    } on Object catch (e) {
      logWarn('camera release failed: ${e.runtimeType}');
    }
    try {
      await detector?.close();
    } on Object catch (e) {
      logWarn('detector close failed: ${e.runtimeType}');
    }
  }
}
