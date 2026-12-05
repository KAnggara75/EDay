import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class FaceAlignmentResult {
  final bool isAligned;
  final String message;

  const FaceAlignmentResult({required this.isAligned, required this.message});
}

class FaceAlignmentService {
  static const MethodChannel _channel = MethodChannel('id.my.kanggara.eday/face_alignment');

  bool _isProcessing = false;

  Future<FaceAlignmentResult?> processCameraImage(
    CameraImage image,
    CameraDescription camera,
  ) async {
    if (!Platform.isIOS || image.planes.isEmpty) return null;
    if (_isProcessing) return null;
    _isProcessing = true;

    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('detectFaceLandmarks', {
        'bytes': image.planes.first.bytes,
        'width': image.width,
        'height': image.height,
        'bytesPerRow': image.planes.first.bytesPerRow,
      });

      if (result == null || result['detected'] != true) {
        return const FaceAlignmentResult(isAligned: false, message: 'Wajah tidak terdeteksi');
      }

      final leftEyeY = (result['leftEyeY'] as num).toDouble();
      final rightEyeY = (result['rightEyeY'] as num).toDouble();
      final noseX = (result['noseX'] as num).toDouble();

      return evaluateNormalizedLandmarks(
        leftEyeY: leftEyeY,
        rightEyeY: rightEyeY,
        noseX: noseX,
      );
    } catch (e) {
      debugPrint('FaceAlignmentService error: $e');
      return null;
    } finally {
      _isProcessing = false;
    }
  }

  FaceAlignmentResult evaluateNormalizedLandmarks({
    required double leftEyeY,
    required double rightEyeY,
    required double noseX,
  }) {
    final avgEyeY = (leftEyeY + rightEyeY) / 2;
    final eyeTilt = (leftEyeY - rightEyeY).abs();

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

  Future<void> dispose() async {}
}
