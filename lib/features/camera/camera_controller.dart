import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import '../../services/face_alignment_service.dart';
import 'camera_model.dart';

class CameraControllerHolder extends ChangeNotifier {
  final CameraModel _model;
  final FaceAlignmentService _faceAlignmentService;

  CameraControllerHolder(this._model, {FaceAlignmentService? faceAlignmentService})
    : _faceAlignmentService = faceAlignmentService ?? FaceAlignmentService();

  CameraController? _controller;
  bool _isInit = false;
  bool _isProcessing = false;
  bool _showGuideline = true;
  String? _previewImagePath;
  Uint8List? _guidelineBytes;
  bool _isLoadingGuideline = false;
  bool _isFaceAligned = false;
  String _alignmentMessage = 'Arahkan wajah ke guideline';
  DateTime _lastAlignmentCheck = DateTime.fromMillisecondsSinceEpoch(0);

  // Getters
  CameraController? get controller => _controller;
  bool get isInit => _isInit;
  bool get isProcessing => _isProcessing;
  bool get showGuideline => _showGuideline;
  String? get previewImagePath => _previewImagePath;
  Uint8List? get guidelineBytes => _guidelineBytes;
  bool get isLoadingGuideline => _isLoadingGuideline;
  bool get isFaceAligned => _isFaceAligned;
  String get alignmentMessage => _alignmentMessage;

  Future<void> initCamera(List<CameraDescription> cameras) async {
    if (cameras.isEmpty) {
      debugPrint('No cameras available');
      return;
    }

    // Find front camera
    CameraDescription? frontCamera;
    for (var camera in cameras) {
      if (camera.lensDirection == CameraLensDirection.front) {
        frontCamera = camera;
        break;
      }
    }

    // Fallback to first camera if no front camera found
    frontCamera ??= cameras.first;

    _controller = CameraController(frontCamera, ResolutionPreset.veryHigh, enableAudio: false);

    try {
      await _controller!.initialize();
      // Kunci orientasi tangkapan ke mode lanskap agar preview dan hasil tidak menjadi potret
      try {
        await _controller!.lockCaptureOrientation(DeviceOrientation.landscapeRight);
      } catch (_) {} // Ignore if locking fails on some devices

      _isInit = true;
      notifyListeners();
      _startAlignmentStream(frontCamera);
    } catch (e) {
      debugPrint('Error initializing camera: $e');
    }
  }

  void _startAlignmentStream(CameraDescription camera) {
    if (_controller == null || !_controller!.value.isInitialized) return;
    _controller!.startImageStream((CameraImage image) async {
      final now = DateTime.now();
      if (now.difference(_lastAlignmentCheck).inMilliseconds < 300) return;
      _lastAlignmentCheck = now;

      final result = await _faceAlignmentService.processCameraImage(image, camera);
      if (result == null) return;

      if (result.isAligned != _isFaceAligned || result.message != _alignmentMessage) {
        _isFaceAligned = result.isAligned;
        _alignmentMessage = result.message;
        notifyListeners();
      }
    });
  }

  Future<void> fetchGuideline({required String? token, required String owner, required String repo}) async {
    if (token == null || token.isEmpty) {
      debugPrint('fetchGuideline skipped: GITHUB_PAT is null or empty');
      return;
    }

    _isLoadingGuideline = true;
    notifyListeners();

    try {
      final bytes = await _model.fetchGuideline(token: token, owner: owner, repo: repo);
      if (bytes != null) {
        _guidelineBytes = bytes;
        await _faceAlignmentService.setGuidelineImage(bytes);
      }
    } catch (e) {
      debugPrint('Error fetching guideline: $e');
    } finally {
      _isLoadingGuideline = false;
      notifyListeners();
    }
  }

  void toggleGuideline() {
    _showGuideline = !_showGuideline;
    notifyListeners();
  }

  Future<void> takePicture({required Function(String path) onSuccess, required Function(String error) onError}) async {
    if (_controller == null || !_controller!.value.isInitialized || _isProcessing) {
      return;
    }

    _isProcessing = true;
    notifyListeners();

    try {
      // 1. Capture the image
      final XFile imageFile = await _controller!.takePicture();

      // 2. Process and save
      final savePath = await _model.processAndSaveImage(
        rawFile: imageFile,
        lensDirection: _controller!.description.lensDirection,
      );

      _previewImagePath = savePath;
      notifyListeners();

      onSuccess(savePath);

      // Clear preview after 1 second
      Future.delayed(const Duration(seconds: 1), () {
        _previewImagePath = null;
        notifyListeners();
      });
    } catch (e) {
      onError(e.toString());
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  double getCameraVisualRatio(double mediaQueryAspectRatio, bool isLandscape) {
    if (_controller == null || !_controller!.value.isInitialized) return 1.0;
    double ratio = _controller!.value.aspectRatio;
    if (isLandscape && ratio < 1) return 1 / ratio;
    if (!isLandscape && ratio > 1) return 1 / ratio;
    return ratio;
  }

  @override
  void dispose() {
    _controller?.stopImageStream().catchError((_) {});
    _controller?.dispose();
    _faceAlignmentService.dispose();
    super.dispose();
  }
}
