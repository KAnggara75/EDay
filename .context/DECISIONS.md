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
