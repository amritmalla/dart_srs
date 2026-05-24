class SRSEngineNotInitializedException implements Exception {
  final String message;
  const SRSEngineNotInitializedException([
    this.message = 'SRSEngine is not properly initialized.',
  ]);
  @override
  String toString() => 'SRSEngineNotInitializedException: $message';
}

class CardNotFoundException implements Exception {
  final String cardId;
  final String message;
  CardNotFoundException(this.cardId, [String? message])
    : message = message ?? 'Card not found: $cardId';
  @override
  String toString() => 'CardNotFoundException: $message';
}

class SessionStateException implements Exception {
  final String message;
  const SessionStateException(this.message);
  @override
  String toString() => 'SessionStateException: $message';
}

class InvalidConfigurationException implements Exception {
  final String message;
  const InvalidConfigurationException(this.message);
  @override
  String toString() => 'InvalidConfigurationException: $message';
}
