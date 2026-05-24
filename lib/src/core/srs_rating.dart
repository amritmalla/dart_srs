/// The grading rating assigned by a user (or derived by an adapter) for an SRS review.
enum SRSRating {
  /// Incorrect response; the card is forgotten or must be relearned.
  again(1),

  /// Correct response but required significant effort; sets a shorter interval.
  hard(2),

  /// Correct response with normal recall effort; the standard interval progression.
  good(3),

  /// Correct response with effortless recall; sets a longer interval.
  easy(4);

  /// Creates an [SRSRating] with a corresponding integer value.
  const SRSRating(this.value);

  /// The integer value representing the rating.
  final int value;
}

/// The lifecycle phase of a spaced repetition card.
enum CardPhase {
  /// A brand new card that has never been reviewed.
  newCard(0),

  /// A card currently in the learning steps queue.
  learning(1),

  /// A graduated card undergoing standard spaced review.
  review(2),

  /// A previously graduated card that was forgotten and is in relearning steps.
  relearning(3);

  /// Creates a [CardPhase] with a corresponding integer value.
  const CardPhase(this.value);

  /// The integer value representing the card phase.
  final int value;
}
