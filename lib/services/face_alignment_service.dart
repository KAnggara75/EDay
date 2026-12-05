import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceAlignmentResult {
  final bool isAligned;
  final String message;

  const FaceAlignmentResult({required this.isAligned, required this.message});
}

class FaceAlignmentService {
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true,
      performanceMode: FaceDetectorMode.fast,
    ),
  );

  bool _isProcessing = false;

  Future<FaceAlignmentResult?> processCameraImage(
    CameraImage image,
    CameraDescription camera,
  ) async {
    if (_isProcessing) return null;
    _isProcessing = true;

    try {
      final inputImage = _inputImageFromCameraImage(image, camera);
      if (inputImage == null) return null;

      final faces = await _faceDetector.processImage(inputImage);
      debugPrint(
        '[FaceAlign] size=${image.width}x${image.height} '
        'sensor=${camera.sensorOrientation} rot=${inputImage.metadata?.rotation.name} '
        'faces=${faces.length}',
      );
      if (faces.isEmpty) {
        return const FaceAlignmentResult(isAligned: false, message: 'Wajah tidak terdeteksi');
      }

      final face = faces.first;
      return evaluateFaceAlignment(
        face: face,
        imageWidth: image.width.toDouble(),
        imageHeight: image.height.toDouble(),
      );
    } catch (e) {
      debugPrint('FaceAlignmentService error: $e');
      return null;
    } finally {
      _isProcessing = false;
    }
  }

  FaceAlignmentResult evaluateFaceAlignment({
    required Face face,
    required double imageWidth,
    required double imageHeight,
  }) {
    final leftEye = face.landmarks[FaceLandmarkType.leftEye];
    final rightEye = face.landmarks[FaceLandmarkType.rightEye];
    final noseBase = face.landmarks[FaceLandmarkType.noseBase];

    if (leftEye == null || rightEye == null || noseBase == null) {
      return const FaceAlignmentResult(isAligned: false, message: 'Mata & hidung belum terlihat jelas');
    }

    final noseX = noseBase.position.x / imageWidth;
    final avgEyeY = ((leftEye.position.y + rightEye.position.y) / 2) / imageHeight;
    final eyeTilt = (leftEye.position.y - rightEye.position.y).abs() / imageHeight;

    if (eyeTilt > 0.05) {
      return const FaceAlignmentResult(isAligned: false, message: 'Luruskan posisi kepala');
    }
    if ((noseX - 0.5).abs() > 0.12) {
      final hint = noseX < 0.5 ? 'Geser wajah sedikit ke kanan' : 'Geser wajah sedikit ke kiri';
      return FaceAlignmentResult(isAligned: false, message: hint);
    }
    if ((avgEyeY - 0.42).abs() > 0.15) {
      final hint = avgEyeY < 0.42 ? 'Turunkan posisi wajah sedikit' : 'Naikkan posisi wajah sedikit';
      return FaceAlignmentResult(isAligned: false, message: hint);
    }

    return const FaceAlignmentResult(isAligned: true, message: 'Posisi wajah sesuai guideline');
  }

  InputImage? _inputImageFromCameraImage(CameraImage image, CameraDescription camera) {
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null ||
        (Platform.isIOS && format != InputImageFormat.bgra8888) ||
        (Platform.isAndroid && format != InputImageFormat.nv21 && format != InputImageFormat.yuv_420_888)) {
      debugPrint('[FaceAlign] Unsupported format: raw=${image.format.raw}, parsed=$format');
      return null;
    }

    if (image.planes.isEmpty) return null;

    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    final rotation = Platform.isIOS
        ? InputImageRotation.rotation0deg
        : (InputImageRotationValue.fromRawValue(camera.sensorOrientation) ?? InputImageRotation.rotation0deg);

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  Future<void> dispose() async {
    await _faceDetector.close();
  }
}
