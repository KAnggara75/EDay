# Architecture

## 1. Component Architecture
Feature-based MVC/ChangeNotifier architecture (`CONFIRMED` from `lib/features/*` and `lib/services/*`):

```mermaid
graph TD
    Main["lib/main.dart (MyApp)"] --> CameraScreen["CameraScreen"]
    CameraScreen --> CameraCtrl["CameraControllerHolder (ChangeNotifier)"]
    CameraCtrl --> CameraModel["CameraModel"]
    CameraScreen --> GalleryScreen["GalleryScreen"]
    GalleryScreen --> GalleryCtrl["GalleryController (ChangeNotifier)"]
    GalleryCtrl --> GalleryModel["GalleryModel"]
    GalleryModel --> GithubSync["GithubSyncService"]
    GithubSync --> GitHubAPI["GitHub Contents REST API"]
```

## 2. Request & Data Flow
1. **Startup**: `main()` loads `.env` via `flutter_dotenv`, locks orientation to `landscapeRight`, discovers `availableCameras()`, and launches `CameraScreen` ([lib/main.dart](lib/main.dart)).
2. **Capture**: `CameraControllerHolder` initializes the front camera (fallback to first available) at `ResolutionPreset.veryHigh` with audio disabled ([lib/features/camera/camera_controller.dart](lib/features/camera/camera_controller.dart)).
3. **Sync**: `GalleryController.syncToGithub()` validates `GITHUB_PAT`, delegates to `GalleryModel` -> `GithubSyncService.syncFiles()`, uploads `.jpg` files sequentially to GitHub (`20<yy>/<filename>`), and deletes local files after successful upload ([lib/services/github_sync_service.dart](lib/services/github_sync_service.dart)).

## 3. Concurrency & Resource Management
- Asynchronous `Future`/`async-await` on the Dart main isolate (`CONFIRMED`).
- `GithubSyncService.syncFiles()` processes files sequentially with a `500ms` delay between uploads to avoid GitHub API abuse rate limits ([lib/services/github_sync_service.dart](lib/services/github_sync_service.dart)).

## 4. Error Handling & Fault Tolerance
- Startup errors (`.env` load, `availableCameras()`) are caught and logged via `debugPrint` without crashing the app ([lib/main.dart](lib/main.dart)).
- Sync errors in `GalleryController.syncToGithub()` are surfaced via `onError` callback, and `finally` ensures `_isSyncing` is reset and local images are reloaded ([lib/features/gallery/gallery_controller.dart](lib/features/gallery/gallery_controller.dart)).
- `GithubSyncService` skips re-uploading if the target file already exists on GitHub (`statusCode == 200` and `forceOverwrite == false`) ([lib/services/github_sync_service.dart](lib/services/github_sync_service.dart)).

## 5. Observability & Telemetry
- `debugPrint` for runtime diagnostics (`CONFIRMED`). No external crashlytics or metrics SDKs configured.
