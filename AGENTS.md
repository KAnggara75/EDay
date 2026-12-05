# AGENTS.md

## Project Overview
**Everyday (`eday`)** — Flutter application for landscape front-camera capture and GitHub repository synchronization.

## Context & Architecture Docs
- [.context/PROJECT_CONTEXT.md](.context/PROJECT_CONTEXT.md) — Purpose, boundaries, runtime constraints, and conventions.
- [.context/CODEBASE_MAP.md](.context/CODEBASE_MAP.md) — Module responsibilities and key files.
- [.context/ARCHITECTURE.md](.context/ARCHITECTURE.md) — Component diagram, data flow, and error handling.
- [.context/DECISIONS.md](.context/DECISIONS.md) — Architecture Decision Records (append-only).
- [.context/TODO.md](.context/TODO.md) — Technical debt and immediate tasks.

## Local Skills, Rules & Agents
Project-scoped Flutter/Dart skills, rules, and agents are stored in `.agents/` (`skills/`, `rules/`, `agents/`).

## Build, Test & Deploy Commands
- Run tests: `flutter test`
- Static analysis: `flutter analyze`
- iOS release deploy to connected device: `./install.sh`

## Delivery Standards
- Follow Conventional Commits (`feat`, `fix`, `refactor`, `docs`, `test`, `chore`, `perf`, `ci`).
- Never commit secrets; `.env` is used locally for `GITHUB_PAT`.
