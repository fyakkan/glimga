import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ml_kit_smile_service.dart';

enum SmileStartResult { started, permissionDenied, noFrontCamera, error }

/// One analysed camera frame. Only these two numbers ever leave the
/// detector: no image is kept, saved or logged.
class SmileReading {
  const SmileReading({required this.faceFound, this.smile = 0});

  const SmileReading.noFace()
      : faceFound = false,
        smile = 0;

  final bool faceFound;

  /// 0..1 smiling probability of the largest face.
  final double smile;
}

/// Camera + smile detector behind an interface so the UI can be tested
/// with fakes (permission denied, no camera, throwing camera, ...).
abstract class SmileService {
  /// Requests permission, opens the front camera and starts analysing.
  /// Must never throw: failures are reported as a [SmileStartResult].
  Future<SmileStartResult> start(void Function(SmileReading reading) onReading);

  /// Live preview; only meaningful after a successful [start].
  Widget buildPreview();

  /// Stops analysing and releases the camera. Safe to call repeatedly.
  Future<void> stop();
}

/// Creates a fresh service per camera session (overridden in tests).
final smileServiceFactoryProvider = Provider<SmileService Function()>((ref) => MlKitSmileService.new);
