/// Exception thrown when the SRS Engine is not properly initialized before use.
class SRSEngineNotInitializedException implements Exception {
  /// The descriptive error message.
  final String message;

  /// Creates a constant [SRSEngineNotInitializedException] with an optional custom message.
  const SRSEngineNotInitializedException([
    this.message = 'SRSEngine is not properly initialized.',
  ]);

  @override
  String toString() => 'SRSEngineNotInitializedException: $message';
}

/// Exception thrown when a card lookup fails in the store.
class CardNotFoundException implements Exception {
  /// The identifier of the card that could not be found.
  final String cardId;

  /// The descriptive error message.
  final String message;

  /// Creates a [CardNotFoundException] with the missing [cardId] and optional custom message.
  CardNotFoundException(this.cardId, [String? message])
    : message = message ?? 'Card not found: $cardId';

  @override
  String toString() => 'CardNotFoundException: $message';
}

/// Exception thrown when attempting an invalid operation on a study session.
class SessionStateException implements Exception {
  /// The descriptive error message.
  final String message;

  /// Creates a constant [SessionStateException] with a descriptive message.
  const SessionStateException(this.message);

  @override
  String toString() => 'SessionStateException: $message';
}

/// Exception thrown when FSRS-6 config parameters fall outside valid boundary ranges.
class InvalidConfigurationException implements Exception {
  /// The descriptive error message.
  final String message;

  /// Creates a constant [InvalidConfigurationException] with a descriptive message.
  const InvalidConfigurationException(this.message);

  @override
  String toString() => 'InvalidConfigurationException: $message';
}
