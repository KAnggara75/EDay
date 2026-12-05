# Project TODO & Technical Debt

## 1. Immediate Tasks
- [ ] Ensure `.env` with valid `GITHUB_PAT` is present before building/running, as it is bundled as a Flutter asset in [pubspec.yaml](pubspec.yaml).

## 2. Existing Code Annotations (TODO / FIXME)
_No `TODO`, `FIXME`, `HACK`, `BUG`, or `DEPRECATED` annotations found in `lib/` or `test/`._

## 3. Technical Debt & Structural Improvements
- [ ] Consider securing `GITHUB_PAT` via secure storage or runtime configuration instead of bundling `.env` as an app asset.
