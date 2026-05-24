import 'dart:collection';

import '../core/srs_algorithm.dart';
import '../core/srs_rating.dart';
import '../exceptions/srs_exceptions.dart';
import '../models/review_log.dart';
import '../models/session_result.dart';
import '../models/session_stats.dart';
import '../models/srs_card_state.dart';
import '../storage/card_state_store.dart';
import '../storage/review_logger.dart';
import 'requeuing_strategy.dart';

enum SessionState { notStarted, active, paused, completed }

class StudySession {
  final List<String> _cardIds;
  final SRSAlgorithm _algorithm;
  final CardStateStore _store;
  final RequeuingStrategy _requeueingStrategy;
  final ReviewLogger? _reviewLogger;

  final Queue<SRSCardState> _queue = Queue();
  final Set<String> _reviewedCardIds = {};

  SessionState _state = SessionState.notStarted;
  SessionStats _stats = const SessionStats();
  DateTime? _startedAt;
  DateTime? _cardShownAt;
  bool _isSubmitting = false;

  StudySession({
    required List<String> cardIds,
    required SRSAlgorithm algorithm,
    required CardStateStore store,
    required RequeuingStrategy requeueingStrategy,
    ReviewLogger? reviewLogger,
  }) : _cardIds = cardIds,
       _algorithm = algorithm,
       _store = store,
       _requeueingStrategy = requeueingStrategy,
       _reviewLogger = reviewLogger;

  SessionState get state => _state;
  SRSCardState? get currentCard => _queue.isNotEmpty ? _queue.first : null;
  SessionStats get stats => _stats;
  int get remainingCards => _queue.length;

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

  Future<void> start() async {
    if (_state != SessionState.notStarted) {
      throw const SessionStateException(
        'Session can only be started from notStarted state.',
      );
    }
    if (_cardIds.isEmpty) {
      _startedAt = DateTime.now();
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
    _startedAt = DateTime.now();
    _cardShownAt = _startedAt;
    _stats = _stats.copyWith(
      totalCards: cards.length,
      newCards: newCount,
      reviewCards: reviewCount,
      startedAt: _startedAt,
    );
    _state = SessionState.active;
  }

  Future<void> submitReview(SRSRating rating) async {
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
    if (_isSubmitting) return;
    _isSubmitting = true;
    try {
      final currentCard = _queue.removeFirst();
      final now = DateTime.now();
      final cardTimeSeconds = _cardShownAt != null
          ? now.difference(_cardShownAt!).inSeconds
          : 0;
      final previousState = currentCard;
      final updatedState = _algorithm.calculateNextReview(
        currentState: currentCard,
        rating: rating,
      );
      await _store.saveCardState(updatedState);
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
          responseTimeMs: cardTimeSeconds * 1000,
        );
        try {
          await logger.logReview(log);
        } catch (_) {}
      }
      _reviewedCardIds.add(currentCard.cardId);
      _stats = _stats.copyWith(
        againCount: _stats.againCount + (rating == SRSRating.again ? 1 : 0),
        hardCount: _stats.hardCount + (rating == SRSRating.hard ? 1 : 0),
        goodCount: _stats.goodCount + (rating == SRSRating.good ? 1 : 0),
        easyCount: _stats.easyCount + (rating == SRSRating.easy ? 1 : 0),
        totalTimeSeconds: _stats.totalTimeSeconds + cardTimeSeconds,
      );
      if (_requeueingStrategy.shouldRequeue(updatedState, rating)) {
        _queue.addLast(updatedState);
      }
      if (_queue.isEmpty) {
        _state = SessionState.completed;
        _stats = _stats.copyWith(endedAt: DateTime.now());
      } else {
        _cardShownAt = DateTime.now();
      }
    } finally {
      _isSubmitting = false;
    }
  }

  void pause() {
    if (_state != SessionState.active) {
      throw const SessionStateException('Can only pause an active session.');
    }
    _state = SessionState.paused;
  }

  void resume() {
    if (_state != SessionState.paused) {
      throw const SessionStateException('Can only resume a paused session.');
    }
    _state = SessionState.active;
    _cardShownAt = DateTime.now();
  }
}
