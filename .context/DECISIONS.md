# Architecture Decision Records

## ADR-001: Feature-Based ChangeNotifier Architecture
- **Status**: Accepted
- **Date**: 2026-12-06
- **Source**: Codebase evidence ([lib/features/camera/camera_controller.dart](lib/features/camera/camera_controller.dart), [lib/features/gallery/gallery_controller.dart](lib/features/gallery/gallery_controller.dart))
- **Context**: The app needs lightweight state management for camera lifecycle, guideline overlay, and GitHub sync progress without heavy third-party state management dependencies.
- **Decision**: Use Flutter's built-in `ChangeNotifier` controllers paired with feature-scoped `*Model` and `*Screen` classes under `lib/features/`.
- **Consequences**: Minimal dependencies and straightforward unit testing with `mocktail`.

## ADR-002: Direct GitHub Contents API Sync with Local Cleanup
- **Status**: Accepted
- **Date**: 2026-12-06
- **Source**: Codebase evidence ([lib/services/github_sync_service.dart](lib/services/github_sync_service.dart))
- **Context**: Captured daily photos need to be backed up to a GitHub repository (`KAnggara75/everyday`) without maintaining a custom backend server.
- **Decision**: Upload `.jpg` files directly to GitHub Contents API (`20<yy>/<yyMMddHHmmss>.jpg`) with a 500ms delay between requests, and delete the local file after a successful upload.
- **Consequences**: Zero backend infrastructure required; requires `GITHUB_PAT` in `.env` and assumes sequential upload rate is sufficient.


## ADR-003: Native Apple Vision for On-Device Face & Landmark Alignment
- **Status**: Accepted
- **Date**: 2026-12-06
- **Source**: Codebase evidence ([ios/Runner/AppDelegate.swift](ios/Runner/AppDelegate.swift), [lib/services/face_alignment_service.dart](lib/services/face_alignment_service.dart))
- **Context**: `google_mlkit_face_detection` failed to detect faces on iOS `bgra8888` camera streams (`faces=0`) and introduced heavy SwiftPM/CocoaPods dependencies and `-ObjC` linker requirements.
- **Decision**: Use Apple's native `Vision` framework (`VNDetectFaceLandmarksRequest`) via `MethodChannel('id.my.kanggara.eday/face_alignment')` to compare live eye, nose, and ear (`faceContour`) coordinates against the guideline image's landmarks.
- **Consequences**: Zero external ML dependencies, zero cost, offline execution, and reliable detection on iOS; Android landmark detection is currently a no-op until a platform implementation is added.

## ADR-004: Background Isolate Image Processing
- **Status**: Accepted
- **Date**: 2026-12-06
- **Source**: Codebase evidence ([lib/features/camera/camera_model.dart](lib/features/camera/camera_model.dart))
- **Context**: Decoding, rotating, flipping, cropping, and JPEG-encoding `ResolutionPreset.veryHigh` photos on the main UI isolate risks frame drops during capture.
- **Decision**: Offload `_processImageBytes` to a background isolate via `Isolate.run`.
- **Consequences**: Smooth UI during capture; requires passing raw `Uint8List` and primitive flags across isolate boundaries.