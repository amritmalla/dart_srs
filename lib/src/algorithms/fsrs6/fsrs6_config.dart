import '../../exceptions/srs_exceptions.dart';
import 'fsrs6_constants.dart';

/// Configuration settings for the FSRS-6 scheduler algorithm.
///
/// Contains weights, desired retention target, learning queue steps, intervals,
/// and flags for enabling fuzzing. Validates config parameter boundaries on construction.
class FSRS6Config {
  /// The 21 weights used by the FSRS-6 formula to calculate stability, difficulty, and intervals.
  final List<double> weights;

  /// The target memory retention rate, in the range `(0.0, 1.0)`. Defaults to `0.9`.
  final double desiredRetention;

  /// The absolute maximum schedule interval in days. Defaults to `36500` (about 100 years).
  final int maximumInterval;

  /// The learning step durations in seconds for cards in the learning phase.
  final List<int> learningSteps;

  /// The learning step durations in seconds for cards in the relearning phase.
  final List<int> relearningSteps;

  /// The minimum interval in days when a card graduates from learning to review.
  ///
  /// FSRS sets the interval; this only raises shorter ones. Defaults to `1`.
  final int graduatingInterval;

  /// The minimum interval in days when a new, learning or relearning card is graded Easy.
  ///
  /// FSRS sets the interval; this only raises shorter ones. Defaults to `1`.
  final int easyInterval;

  /// Whether to apply slight random variation (fuzzing) to intervals to smooth out review load.
  final bool enableFuzzing;

  /// Creates a configuration instance for FSRS-6 with optional custom settings.
  ///
  /// Throws [InvalidConfigurationException] if boundary validation fails.
  FSRS6Config({
    List<double>? weights,
    this.desiredRetention = FSRS6Constants.defaultDesiredRetention,
    this.maximumInterval = FSRS6Constants.defaultMaximumInterval,
    this.learningSteps = FSRS6Constants.defaultLearningSteps,
    this.relearningSteps = FSRS6Constants.defaultRelearningSteps,
    this.graduatingInterval = FSRS6Constants.defaultGraduatingInterval,
    this.easyInterval = FSRS6Constants.defaultEasyInterval,
    this.enableFuzzing = FSRS6Constants.defaultEnableFuzzing,
  }) : weights = weights ?? FSRS6Constants.defaultWeights {
    _validate();
  }

  void _validate() {
    if (weights.length != 21) {
      throw InvalidConfigurationException(
        'weights must have exactly 21 elements, got ${weights.length}.',
      );
    }
    if (desiredRetention <= 0.0 || desiredRetention >= 1.0) {
      throw InvalidConfigurationException(
        'desiredRetention must be in range (0.0, 1.0), got $desiredRetention.',
      );
    }
    if (maximumInterval <= 0) {
      throw InvalidConfigurationException(
        'maximumInterval must be > 0, got $maximumInterval.',
      );
    }
    if (learningSteps.isEmpty) {
      throw const InvalidConfigurationException(
        'learningSteps must not be empty.',
      );
    }
    if (learningSteps.any((s) => s <= 0)) {
      throw const InvalidConfigurationException(
        'All learningSteps values must be > 0.',
      );
    }
    if (relearningSteps.isEmpty) {
      throw const InvalidConfigurationException(
        'relearningSteps must not be empty.',
      );
    }
    if (relearningSteps.any((s) => s <= 0)) {
      throw const InvalidConfigurationException(
        'All relearningSteps values must be > 0.',
      );
    }
    if (graduatingInterval <= 0) {
      throw InvalidConfigurationException(
        'graduatingInterval must be > 0, got $graduatingInterval.',
      );
    }
    if (easyInterval <= 0) {
      throw InvalidConfigurationException(
        'easyInterval must be > 0, got $easyInterval.',
      );
    }
  }
}
