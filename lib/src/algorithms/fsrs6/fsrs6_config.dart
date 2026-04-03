import '../../exceptions/srs_exceptions.dart';
import 'fsrs6_constants.dart';

class FSRS6Config {
  final List<double> weights;
  final double desiredRetention;
  final int maximumInterval;
  final List<int> learningSteps;
  final List<int> relearningSteps;
  final int graduatingInterval;
  final int easyInterval;
  final bool enableFuzzing;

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
