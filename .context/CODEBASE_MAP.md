# Codebase Navigation Map

## `lib/main.dart`
- **Responsibility**: Application bootstrap, `.env` loading, landscape orientation lock, camera discovery, and root `MaterialApp` initialization.
- **Entry / Key Files**:
  - [lib/main.dart](lib/main.dart) — `main()` and `MyApp` widget.
- **Dependencies**: `flutter/material.dart`, `flutter/services.dart`, `camera`, `flutter_dotenv`.
- **Consumers**: Flutter runtime entrypoint.
- **Key Notes**: Locks preferred orientation to `DeviceOrientation.landscapeRight` (`CONFIRMED`).

## `lib/features/camera/`
- **Responsibility**: Front-camera initialization, landscape capture orientation lock, guideline overlay fetching, photo capture, and preview state.
- **Entry / Key Files**:
  - [lib/features/camera/camera_screen.dart](lib/features/camera/camera_screen.dart) — Camera UI screen.
  - [lib/features/camera/camera_controller.dart](lib/features/camera/camera_controller.dart) — `CameraControllerHolder` (`ChangeNotifier`) managing camera lifecycle and guideline state.
  - [lib/features/camera/camera_model.dart](lib/features/camera/camera_model.dart) — Data/model layer for camera operations and guideline fetching.
- **Dependencies**: `camera`, `flutter/services.dart`.
- **Consumers**: `MyApp` in [lib/main.dart](lib/main.dart).

## `lib/features/gallery/`
- **Responsibility**: Local image listing, sync progress tracking, and triggering GitHub synchronization.
- **Entry / Key Files**:
  - [lib/features/gallery/gallery_screen.dart](lib/features/gallery/gallery_screen.dart) — Gallery UI screen.
  - [lib/features/gallery/gallery_controller.dart](lib/features/gallery/gallery_controller.dart) — `GalleryController` (`ChangeNotifier`) managing loading and GitHub sync state.
  - [lib/features/gallery/gallery_model.dart](lib/features/gallery/gallery_model.dart) — Local file retrieval and sync delegation.
- **Dependencies**: `dart:io`, `flutter/foundation.dart`.
- **Consumers**: Navigated from camera feature (`INFERRED`).

## `lib/services/`
- **Responsibility**: External GitHub REST API integration and native on-device face alignment verification.
- **Entry / Key Files**:
  - [lib/services/github_sync_service.dart](lib/services/github_sync_service.dart) — `GithubSyncService` targeting `https://api.github.com/repos/$owner/$repo/contents/$targetPath` using a shared `http.Client`.
  - [lib/services/face_alignment_service.dart](lib/services/face_alignment_service.dart) — `FaceAlignmentService` communicating via `MethodChannel('id.my.kanggara.eday/face_alignment')` to compare live eye, nose, and ear (`faceContour`) landmarks against the guideline image.
- **Dependencies**: `http`, `intl`, `path`, `camera`, `flutter/services.dart`, `dart:convert`, `dart:io`.
- **External Integrations**: GitHub Contents API (authenticated via `GITHUB_PAT` from `.env`), iOS Apple Vision framework (`VNDetectFaceLandmarksRequest`).
- **Key Notes**: Files are organized by year prefix (`20<yy>/<yyMMddHHmmss>.jpg`) and throttled with a 500ms delay between uploads (`CONFIRMED`).

## `ios/Runner/`
- **Responsibility**: iOS native host and Apple Vision landmark detection bridge.
- **Entry / Key Files**:
  - [ios/Runner/AppDelegate.swift](ios/Runner/AppDelegate.swift) — Registers `id.my.kanggara.eday/face_alignment` `MethodChannel` and runs `VNDetectFaceLandmarksRequest` on camera buffers and encoded guideline images.

## `test/`
- **Responsibility**: Unit and widget tests for controllers and UI.
- **Entry / Key Files**:
  - [test/camera_controller_test.dart](test/camera_controller_test.dart)
  - [test/gallery_controller_test.dart](test/gallery_controller_test.dart)
  - [test/widget_test.dart](test/widget_test.dart)
- **Dependencies**: `flutter_test`, `mocktail`, `file_testing`.
