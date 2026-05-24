# Installation

## Requirements

- **Dart SDK** as specified in the package’s `pubspec.yaml` (currently **^3.10.7**).

No Flutter installation is required unless your *application* is a Flutter project.

## Add the dependency

### Local path (development)

```yaml
dependencies:
  dart_srs:
    path: ../dart_srs
```

### Git (before or instead of pub.dev)

```yaml
dependencies:
  dart_srs:
    git:
      url: https://github.com/AmritMalla/dart_srs.git
      ref: main   # or a tag / commit SHA
```

### pub.dev (when published)

```yaml
dependencies:
  dart_srs: ^1.0.0
```

Use the version shown on [pub.dev](https://pub.dev/packages/dart_srs) when available.

## Fetch packages

```bash
dart pub get
```

## Imports

```dart
import 'package:dart_srs/dart_srs.dart';
```

For tests and demos only:

```dart
import 'package:dart_srs/testing.dart';
```

## Verify

```bash
dart analyze
dart test
dart run example/example.dart
```

See also the [repository README](../README.md) for a compact quick start.
