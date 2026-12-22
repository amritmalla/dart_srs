import 'dart:collection';

import '../algorithms/fsrs6/fsrs6_algorithm.dart';
import '../core/srs_algorithm.dart';
import '../core/srs_rating.dart';
import '../exceptions/srs_exceptions.dart';
import '../models/outcomes.dart';
import '../models/review_log.dart';
import '../models/session_result.dart';
import '../models/session_stats.dart';
import '../models/srs_card_state.dart';
import '../storage/card_state_store.dart';
import '../storage/review_logger.dart';
import '../study_types/study_type_adapter.dart';
import 'requeuing_strategy.dart';

/// The states of a study session.
enum SessionState {
  /// The session is created but has not been started.
  notStarted,

  /// The session is active and cards can be reviewed.
  active,

  /// The session timer and activities are temporarily paused.
  paused,

  /// The session is finished and statistics are locked.
  completed,
}

/// A stateful helper managing linear card review flows in a study session.
///
/// It handles card queuing, timings, requeuing policies, logs, and accumulates
/// live statistics until completion. [T] is the outcome type its adapter accepts.
class StudySession<T> {
  final List<String> _cardIds;
  final SRSAlgorithm _algorithm;
  final CardStateStore _store;
  final RequeuingStrategy _requeueingStrategy;
  final ReviewLogger? _reviewLogger;
  final void Function(Object error, StackTrace stackTrace)? _onLogError;
  final StudyTypeAdapter<T>? _adapter;
  final DateTime Function() _clock;

  final Queue<SRSCardState> _queue = Queue();
  final Set<String> _reviewedCardIds = {};

  SessionState _state = SessionState.notStarted;
  SessionStats _stats = const SessionStats();
  DateTime? _startedAt;
  DateTime? _cardShownAt;
  bool _isSubmitting = false;

  /// Creates a [StudySession] with card identifiers, an algorithm, store, and strategies.
  ///
  /// [onLogError] is called when [reviewLogger] throws; the review is still
  /// saved. [adapter] is needed only for [submitOutcome]. [clock] defaults to
  /// [DateTime.now].
  StudySession({
    required List<String> cardIds,
    required SRSAlgorithm algorithm,
    required CardStateStore store,
    required RequeuingStrategy requeueingStrategy,
    ReviewLogger? reviewLogger,
    void Function(Object error, StackTrace stackTrace)? onLogError,
    StudyTypeAdapter<T>? adapter,
    DateTime Function()? clock,
  }) : _cardIds = cardIds,
       _algorithm = algorithm,
       _store = store,
       _requeueingStrategy = requeueingStrategy,
       _reviewLogger = reviewLogger,
       _onLogError = onLogError,
       _adapter = adapter,
       _clock = clock ?? DateTime.now;

  /// The current state of the session.
  SessionState get state => _state;

  /// The current card at the front of the study queue.
  SRSCardState? get currentCard => _queue.isNotEmpty ? _queue.first : null;

  /// The accumulated study stats.
  SessionStats get stats => _stats;

  /// The number of remaining reviews left in the queue.
  int get remainingCards => _queue.length;

  /// The final [SessionResult] if the session is completed, otherwise `null`.
  SessionResult? get result {
    if (_state != SessionState.completed) return null;
    return SessionResult(
      stats: _stats,
      duration: _stats.endedAt != null && _stats.startedAt != null
          ? _stats.endedAt!.difference(_stats.startedAt!)
          : Duration.zero,
      cardsReviewed: _reviewedCardIds.length,
    );
  }

  /// Starts the session, loads card states from the store, and transitions state to active.
  ///
  /// Throws [SessionStateException] if the session has already been started.
  Future<void> start() async {
    if (_state != SessionState.notStarted) {
      throw const SessionStateException(
        'Session can only be started from notStarted state.',
      );
    }
    if (_cardIds.isEmpty) {
      _startedAt = _clock();
      _stats = _stats.copyWith(startedAt: _startedAt, endedAt: _startedAt);
      _state = SessionState.completed;
      return;
    }
    final cards = await _store.getCardsByIds(_cardIds);
    int newCount = 0;
    int reviewCount = 0;
    for (final card in cards) {
      _queue.add(card);
      if (card.isNew) {
        newCount++;
      } else {
        reviewCount++;
      }
    }
    _startedAt = _clock();
    _cardShownAt = _startedAt;
    _stats = _stats.copyWith(
      totalCards: cards.length,
      newCards: newCount,
      reviewCards: reviewCount,
      startedAt: _startedAt,
    );
    _state = SessionState.active;
  }

  /// Submits the user's review [rating] for the [currentCard], updates state, and advances.
  ///
  /// Requeues the card if dictated by the [RequeuingStrategy].
  /// Throws [SessionStateException] if the session is not active.
  /// If saving fails, the card stays current so the review can be retried.
  Future<void> submitReview(SRSRating rating) async {
    _checkActive();
    await _submit(rating);
  }

  /// Rates [outcome] with the session's adapter, then submits it like [submitReview].
  ///
  /// The log records the outcome's study type and response time when it is a
  /// [StudyOutcome]. Without a response time, the session's own timer is used.
  /// Throws [SessionStateException] if the session is not active or has no adapter.
  Future<void> submitOutcome(T outcome) async {
    _checkActive();
    final adapter = _adapter;
    if (adapter == null) {
      throw const SessionStateException(
        'Session needs an adapter to submit outcomes.',
      );
    }
    await _submit(
      adapter.mapOutcome(outcome),
      outcome is StudyOutcome ? outcome : null,
    );
  }

  void _checkActive() {
    if (_state == SessionState.completed) {
      throw const SessionStateException(
        'Cannot submit review on a completed session.',
      );
    }
    if (_state != SessionState.active) {
      throw const SessionStateException(
        'Session must be active to submit reviews.',
      );
    }
  }

  Future<void> _submit(SRSRating rating, [StudyOutcome? outcome]) async {
    if (_isSubmitting) return;
    _isSubmitting = true;
    try {
      final currentCard = _queue.first;
      final now = _clock();
      final cardTime = _cardShownAt != null
          ? now.difference(_cardShownAt!)
          : Duration.zero;
      final previousState = currentCard;
      final updatedState = _algorithm.calculateNextReview(
        currentState: currentCard,
        rating: rating,
      );
      await _store.saveCardState(updatedState);
      _queue.removeFirst();
      final logger = _reviewLogger;
      if (logger != null) {
        final log = ReviewLog(
          cardId: currentCard.cardId,
          rating: rating,
          reviewedAt: now,
          previousStability: previousState.stability,
          previousDifficulty: previousState.difficulty,
          previousPhase: previousState.cardPhase,
          newStability: updatedState.stability,
          newDifficulty: updatedState.difficulty,
          newPhase: updatedState.cardPhase,
          newScheduledDays: updatedState.scheduledDays,
          responseTimeMs: outcome?.responseTimeMs ?? cardTime.inMilliseconds,
          studyType: outcome?.studyType,
        );
        try {
          await logger.logReview(log);
        } catch (error, stackTrace) {
          _onLogError?.call(error, stackTrace);
        }
      }
      _reviewedCardIds.add(currentCard.cardId);
      _stats = _stats.copyWith(
        againCount: _stats.againCount + (rating == SRSRating.again ? 1 : 0),
        hardCount: _stats.hardCount + (rating == SRSRating.hard ? 1 : 0),
        goodCount: _stats.goodCount + (rating == SRSRating.good ? 1 : 0),
        easyCount: _stats.easyCount + (rating == SRSRating.easy ? 1 : 0),
        totalTimeSeconds: _stats.totalTimeSeconds + cardTime.inSeconds,
      );
      if (_shouldRequeue(updatedState, rating)) {
        _queue.addLast(updatedState);
      }
      if (_queue.isEmpty) {
        _state = SessionState.completed;
        _stats = _stats.copyWith(endedAt: _clock());
      } else {
        _cardShownAt = _clock();
      }
    } finally {
      _isSubmitting = false;
    }
  }

  bool _shouldRequeue(SRSCardState updatedState, SRSRating rating) {
    final algorithm = _algorithm;
    // Only FSRS has configurable steps; otherwise the strategy's default applies.
    return algorithm is FSRS6Algorithm
        ? _requeueingStrategy.shouldRequeue(
            updatedState,
            rating,
            totalLearningSteps: algorithm.config.learningSteps.length,
          )
        : _requeueingStrategy.shouldRequeue(updatedState, rating);
  }

  /// Pauses the session, halting study activities.
  ///
  /// Throws [SessionStateException] if the session is not active.
  void pause() {
    if (_state != SessionState.active) {
      throw const SessionStateException('Can only pause an active session.');
    }
    _state = SessionState.paused;
  }

  /// Resumes a paused session, restarting timers.
  ///
  /// Throws [SessionStateException] if the session is not paused.
  void resume() {
    if (_state != SessionState.paused) {
      throw const SessionStateException('Can only resume a paused session.');
    }
    _state = SessionState.active;
    _cardShownAt = _clock();
  }
}
