class FSRS6Constants {
  FSRS6Constants._();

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

  static const double defaultDesiredRetention = 0.9;
  static const int defaultMaximumInterval = 36500;
  static const List<int> defaultLearningSteps = [60, 600];
  static const List<int> defaultRelearningSteps = [600];
  static const int defaultGraduatingInterval = 1;
  static const int defaultEasyInterval = 4;
  static const bool defaultEnableFuzzing = true;
}
