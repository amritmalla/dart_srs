import '../models/srs_card_state.dart';

/// Storage abstraction for loading, saving, and querying [SRSCardState] entities.
///
/// Consumers implement this interface using their database of choice (e.g. Hive, SQLite, or REST API).
abstract class CardStateStore {
  /// Loads the scheduling state for a card by [cardId], or returns `null` if not found.
  Future<SRSCardState?> getCardState(String cardId);

  /// Saves or updates the scheduling [state] for a single card.
  Future<void> saveCardState(SRSCardState state);

  /// Saves or updates the scheduling [states] for multiple cards in bulk.
  Future<void> saveCardStates(List<SRSCardState> states);

  /// Retrieves all cards whose review `dueDate` is at or before [now] (excluding new cards).
  Future<List<SRSCardState>> getDueCards(DateTime now);

  /// Retrieves up to [limit] cards in the `newCard` phase.
  Future<List<SRSCardState>> getNewCards(int limit);

  /// Loads card states matching the list of [cardIds], maintaining order where possible.
  Future<List<SRSCardState>> getCardsByIds(List<String> cardIds);

  /// Deletes the persistent card state for [cardId].
  Future<void> deleteCardState(String cardId);
}
