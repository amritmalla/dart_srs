/// Constants representing the default configuration parameters for the FSRS-6 algorithm.
class FSRS6Constants {
  FSRS6Constants._();

  /// The default set of 21 weights used by the FSRS-6 model.
  static const List<double> defaultWeights = [
    0.212,
    1.2931,
    2.3065,
    8.2956,
    6.4133,
    0.8334,
    3.0194,
    0.001,
    1.8722,
    0.1666,
    0.796,
    1.4835,
    0.0614,
    0.2629,
    1.6483,
    0.6014,
    1.8729,
    0.5425,
    0.0912,
    0.0658,
    0.1542,
  ];

  /// The default target desired retention rate (e.g. 0.9 for 90% target retention).
  static const double defaultDesiredRetention = 0.9;

  /// The default maximum schedule interval in days (approx. 100 years).
  static const int defaultMaximumInterval = 36500;

  /// The default learning queue steps in seconds.
  static const List<int> defaultLearningSteps = [60, 600];

  /// The default relearning queue steps in seconds.
  static const List<int> defaultRelearningSteps = [600];

  /// The default minimum interval in days when a card transitions from learning to review.
  /// At `1`, FSRS alone decides the interval.
  static const int defaultGraduatingInterval = 1;

  /// The default minimum interval in days when a card is graded Easy before
  /// reaching review. At `1`, FSRS alone decides the interval.
  static const int defaultEasyInterval = 1;

  /// The default setting for whether interval fuzzing (random variance) is enabled.
  static const bool defaultEnableFuzzing = true;
}
