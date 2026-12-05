import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class FaceAlignmentResult {
  final bool isAligned;
  final String message;

  const FaceAlignmentResult({required this.isAligned, required this.message});
}

class FaceLandmarksData {
  final double leftEyeX;
  final double leftEyeY;
  final double rightEyeX;
  final double rightEyeY;
  final double noseX;
  final double noseY;
  final double leftEarX;
  final double rightEarX;

  const FaceLandmarksData({
    required this.leftEyeX,
    required this.leftEyeY,
    required this.rightEyeX,
    required this.rightEyeY,
    required this.noseX,
    required this.noseY,
    required this.leftEarX,
    required this.rightEarX,
  });

  factory FaceLandmarksData.fromMap(Map<String, dynamic> map) {
    return FaceLandmarksData(
      leftEyeX: (map['leftEyeX'] as num).toDouble(),
      leftEyeY: (map['leftEyeY'] as num).toDouble(),
      rightEyeX: (map['rightEyeX'] as num).toDouble(),
      rightEyeY: (map['rightEyeY'] as num).toDouble(),
      noseX: (map['noseX'] as num).toDouble(),
      noseY: (map['noseY'] as num).toDouble(),
      leftEarX: (map['leftEarX'] as num).toDouble(),
      rightEarX: (map['rightEarX'] as num).toDouble(),
    );
  }
}

class FaceAlignmentService {
  static const MethodChannel _channel = MethodChannel('id.my.kanggara.eday/face_alignment');

  bool _isProcessing = false;
  FaceLandmarksData? _guidelineLandmarks;

  Future<void> setGuidelineImage(Uint8List bytes) async {
    if (!Platform.isIOS) return;
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('detectImageFaceBounds', {
        'bytes': bytes,
      });
      if (result != null && result['detected'] == true) {
        _guidelineLandmarks = FaceLandmarksData.fromMap(result);
        debugPrint('[FaceAlign] Guideline landmarks loaded');
      }
    } catch (e) {
      debugPrint('FaceAlignmentService guideline landmarks error: $e');
    }
  }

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

      final live = FaceLandmarksData.fromMap(result);
      if (_guidelineLandmarks != null) {
        return evaluateLandmarkMatch(live: live, guideline: _guidelineLandmarks!);
      }

      return evaluateNormalizedLandmarks(
        leftEyeY: live.leftEyeY,
        rightEyeY: live.rightEyeY,
        noseX: live.noseX,
      );
    } catch (e) {
      debugPrint('FaceAlignmentService error: $e');
      return null;
    } finally {
      _isProcessing = false;
    }
  }

  FaceAlignmentResult evaluateLandmarkMatch({
    required FaceLandmarksData live,
    required FaceLandmarksData guideline,
    double tolerance = 0.05,
  }) {
    final leftEyeDiff = (live.leftEyeX - guideline.leftEyeX).abs() + (live.leftEyeY - guideline.leftEyeY).abs();
    final rightEyeDiff = (live.rightEyeX - guideline.rightEyeX).abs() + (live.rightEyeY - guideline.rightEyeY).abs();
    if (leftEyeDiff > tolerance * 2 || rightEyeDiff > tolerance * 2) {
      return const FaceAlignmentResult(isAligned: false, message: 'Sejajarkan mata dengan guideline');
    }

    final noseDiff = (live.noseX - guideline.noseX).abs() + (live.noseY - guideline.noseY).abs();
    if (noseDiff > tolerance * 2) {
      return const FaceAlignmentResult(isAligned: false, message: 'Sejajarkan hidung dengan guideline');
    }

    final leftEarDiff = (live.leftEarX - guideline.leftEarX).abs();
    final rightEarDiff = (live.rightEarX - guideline.rightEarX).abs();
    if (leftEarDiff > tolerance || rightEarDiff > tolerance) {
      return const FaceAlignmentResult(isAligned: false, message: 'Sejajarkan kuping dengan guideline');
    }

    return const FaceAlignmentResult(isAligned: true, message: 'Kuping, mata & hidung sesuai guideline');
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
