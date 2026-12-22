# dart_srs documentation

Guides for using **dart_srs** in your project. The package is **plain Dart**: it does not depend on the Flutter SDK. You can embed it in **Flutter** apps, **Dart** servers, CLIs, or tests the same way.

## Guides

| Document | What it covers |
|----------|----------------|
| [Overview](overview.md) | What the library does, stack (Dart vs Flutter), terminology |
| [Installation](installation.md) | `pubspec` (path, git, pub.dev), verifying the setup |
| [Architecture](architecture.md) | Main types, ratings, card phases, data flow |
| [Storage](storage.md) | Implementing `CardStateStore`, due/new cards, sessions |
| [Engine and session](engine-and-session.md) | `SRSEngine` vs `StudySession`, requeuing, review logging |
| [Adapters](adapters.md) | Built-in study adapters, custom `StudyTypeAdapter` |
| [FSRS-6 configuration](fsrs6-configuration.md) | `FSRS6Config`, optional custom `SRSAlgorithm`, time in tests |
| [SM-2](sm2.md) | `SM2Algorithm`, storing ease, switching algorithms |
| [Testing](testing.md) | `InMemoryCardStateStore`, `package:dart_srs/testing.dart` |
| [Exceptions](exceptions.md) | Thrown types and when they appear |

## Quick links

- [Repository README](../README.md) — install snippet, feature list, short examples
- [Runnable example](../example/example.dart) — end-to-end demo

## API reference

From the package root:

```bash
dart doc
```

HTML is written to `doc/api/` (often gitignored). Use this for class- and method-level details.

## Other files in this folder

- [plans/2026-04-02-dart-srs-implementation.md](plans/2026-04-02-dart-srs-implementation.md) — implementation plan (historical / internal)
