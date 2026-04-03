import '../models/srs_card_state.dart';

abstract class CardStateStore {
  Future<SRSCardState?> getCardState(String cardId);
  Future<void> saveCardState(SRSCardState state);
  Future<void> saveCardStates(List<SRSCardState> states);
  Future<List<SRSCardState>> getDueCards(DateTime now);
  Future<List<SRSCardState>> getNewCards(int limit);
  Future<List<SRSCardState>> getCardsByIds(List<String> cardIds);
  Future<void> deleteCardState(String cardId);
}
