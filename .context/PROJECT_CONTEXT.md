# Project Context

## Project Purpose
**Everyday (`eday`)** is a Flutter mobile/desktop application for capturing daily landscape front-camera photos with an optional guideline overlay and syncing them to a GitHub repository (`KAnggara75/everyday`).

## System Boundary
- **In-Scope**: Camera capture (`camera`), local photo storage (`path_provider`, `file`), gallery preview, and GitHub Contents API upload (`http`).
- **External Services**: GitHub REST API (`https://api.github.com/repos/KAnggara75/everyday/contents/...`) authenticated via `GITHUB_PAT`.

## Main Actors
- **User**: Captures daily photos in landscape mode and triggers sync to GitHub from the gallery.

## Runtime Environment & Constraints
- **SDK**: Dart `^3.12.0` / Flutter (`CONFIRMED` in [pubspec.yaml](pubspec.yaml)).
- **Orientation**: Locked to landscape (`DeviceOrientation.landscapeRight` in [lib/main.dart](lib/main.dart)).
- **iOS Deployment**: Requires Apple Developer account & provisioning profile for physical device release builds (`./install.sh` uses `flutter build ios --release` + `ios-deploy`).

## Coding Conventions & Standards
- Linting via `flutter_lints: ^6.0.0` ([analysis_options.yaml](analysis_options.yaml)).
- Conventional Commits (`feat`, `fix`, `refactor`, `docs`, `test`, `chore`, `perf`, `ci`).
