enum SRSRating {
  again(1),
  hard(2),
  good(3),
  easy(4);

  const SRSRating(this.value);
  final int value;
}

enum CardPhase {
  newCard(0),
  learning(1),
  review(2),
  relearning(3);

  const CardPhase(this.value);
  final int value;
}
