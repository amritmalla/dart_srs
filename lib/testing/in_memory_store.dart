import '../src/models/srs_card_state.dart';
import '../src/core/srs_rating.dart';
import '../src/storage/card_state_store.dart';

/// A simple, thread-safe, in-memory implementation of [CardStateStore].
///
/// Intended solely for unit testing and demo code. Do not use for production persistence.
class InMemoryCardStateStore implements CardStateStore {
  final Map<String, SRSCardState> _store = {};

  /// Returns an unmodifiable view of the underlying map store.
  Map<String, SRSCardState> get store => Map.unmodifiable(_store);

  /// Clears all card states in the store.
  void clear() => _store.clear();

  /// Pre-seeds the store with a list of card [states].
  void seed(List<SRSCardState> states) {
    for (final state in states) {
      _store[state.cardId] = state;
    }
  }

  @override
  Future<SRSCardState?> getCardState(String cardId) async => _store[cardId];

  @override
  Future<void> saveCardState(SRSCardState state) async {
    _store[state.cardId] = state;
  }

  @override
  Future<void> saveCardStates(List<SRSCardState> states) async {
    for (final state in states) {
      _store[state.cardId] = state;
    }
  }

  @override
  Future<List<SRSCardState>> getDueCards(DateTime now) async {
    return _store.values
        .where(
          (s) => s.cardPhase != CardPhase.newCard && s.dueDate.isBefore(now),
        )
        .toList();
  }

  @override
  Future<List<SRSCardState>> getNewCards(int limit) async {
    return _store.values
        .where((s) => s.cardPhase == CardPhase.newCard)
        .take(limit)
        .toList();
  }

  @override
  Future<List<SRSCardState>> getCardsByIds(List<String> cardIds) async {
    return cardIds
        .map((id) => _store[id])
        .where((s) => s != null)
        .cast<SRSCardState>()
        .toList();
  }

  @override
  Future<void> deleteCardState(String cardId) async {
    _store.remove(cardId);
  }
}
