# Architecture

## 1. Component Architecture
Feature-based MVC/ChangeNotifier architecture (`CONFIRMED` from `lib/features/*` and `lib/services/*`):

```mermaid
graph TD
    Main["lib/main.dart (MyApp)"] --> CameraScreen["CameraScreen"]
    CameraScreen --> CameraCtrl["CameraControllerHolder (ChangeNotifier)"]
    CameraCtrl --> CameraModel["CameraModel"]
    CameraCtrl --> FaceAlign["FaceAlignmentService"]
    FaceAlign --> VisionBridge["iOS AppDelegate (Apple Vision)"]
    CameraScreen --> GalleryScreen["GalleryScreen"]
    GalleryScreen --> GalleryCtrl["GalleryController (ChangeNotifier)"]
    GalleryCtrl --> GalleryModel["GalleryModel"]
    GalleryModel --> GithubSync["GithubSyncService"]
    GithubSync --> GitHubAPI["GitHub Contents REST API"]
```

## 2. Request & Data Flow
1. **Startup**: `main()` loads `.env` via `flutter_dotenv`, locks orientation to `landscapeRight`, discovers `availableCameras()`, and launches `CameraScreen` ([lib/main.dart](lib/main.dart)).
2. **Capture & Alignment**: `CameraControllerHolder` initializes the front camera (fallback to first available) at `ResolutionPreset.veryHigh` with audio disabled, locks capture orientation to `landscapeRight`, and streams throttled frames (300ms) to `FaceAlignmentService` -> Apple Vision (`VNDetectFaceLandmarksRequest`) to compare live eye, nose, and ear landmarks against the fetched guideline image ([lib/features/camera/camera_controller.dart](lib/features/camera/camera_controller.dart), [ios/Runner/AppDelegate.swift](ios/Runner/AppDelegate.swift)).
3. **Sync**: `GalleryController.syncToGithub()` validates `GITHUB_PAT`, delegates to `GalleryModel` -> `GithubSyncService.syncFiles()`, uploads `.jpg` files sequentially using a reused `http.Client` to GitHub (`20<yy>/<filename>`), and deletes local files after successful upload ([lib/services/github_sync_service.dart](lib/services/github_sync_service.dart)).

## 3. Concurrency & Resource Management
- CPU-intensive image decoding, orientation baking, rotation, horizontal flipping, 3:2 cropping, and JPEG encoding run in a background isolate via `Isolate.run` ([lib/features/camera/camera_model.dart](lib/features/camera/camera_model.dart)).
- Native Apple Vision landmark detection runs on `DispatchQueue.global(qos: .userInitiated)` on iOS ([ios/Runner/AppDelegate.swift](ios/Runner/AppDelegate.swift)).
- `GithubSyncService.syncFiles()` reuses a single `http.Client` closed in `finally` and processes files sequentially with a `500ms` delay between uploads to avoid GitHub API abuse rate limits ([lib/services/github_sync_service.dart](lib/services/github_sync_service.dart)).

## 4. Error Handling & Fault Tolerance
- Startup errors (`.env` load, `availableCameras()`) are caught and logged via `debugPrint` without crashing the app ([lib/main.dart](lib/main.dart)).
- Sync errors in `GalleryController.syncToGithub()` are surfaced via `onError` callback, and `finally` ensures `_isSyncing` is reset and local images are reloaded ([lib/features/gallery/gallery_controller.dart](lib/features/gallery/gallery_controller.dart)).
- `GithubSyncService` skips re-uploading if the target file already exists on GitHub (`statusCode == 200` and `forceOverwrite == false`) ([lib/services/github_sync_service.dart](lib/services/github_sync_service.dart)).

## 5. Observability & Telemetry
- `debugPrint` for runtime diagnostics (`CONFIRMED`). No external crashlytics or metrics SDKs configured.
