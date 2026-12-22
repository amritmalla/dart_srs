import 'package:test/test.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_config.dart';
import 'package:dart_srs/src/algorithms/fsrs6/fsrs6_constants.dart';
import 'package:dart_srs/src/exceptions/srs_exceptions.dart';

void main() {
  group('FSRS6Config', () {
    test('creates with defaults successfully', () {
      final config = FSRS6Config();
      expect(config.desiredRetention, 0.9);
      expect(config.maximumInterval, 36500);
      expect(config.weights.length, 21);
      expect(config.learningSteps, [60, 600]);
      expect(config.relearningSteps, [600]);
      expect(config.graduatingInterval, 1);
      expect(config.easyInterval, 1);
      expect(config.enableFuzzing, true);
    });

    test('default weights match FSRS6Constants', () {
      final config = FSRS6Config();
      expect(config.weights, FSRS6Constants.defaultWeights);
    });

    test('accepts custom weights of length 21', () {
      final customWeights = List<double>.generate(21, (i) => i * 0.1);
      final config = FSRS6Config(weights: customWeights);
      expect(config.weights, customWeights);
    });

    test('throws on weights with wrong length', () {
      expect(
        () => FSRS6Config(weights: [1.0, 2.0]),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on desiredRetention <= 0', () {
      expect(
        () => FSRS6Config(desiredRetention: 0.0),
        throwsA(isA<InvalidConfigurationException>()),
      );
      expect(
        () => FSRS6Config(desiredRetention: -0.1),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on desiredRetention >= 1', () {
      expect(
        () => FSRS6Config(desiredRetention: 1.0),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on maximumInterval <= 0', () {
      expect(
        () => FSRS6Config(maximumInterval: 0),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on empty learningSteps', () {
      expect(
        () => FSRS6Config(learningSteps: []),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on empty relearningSteps', () {
      expect(
        () => FSRS6Config(relearningSteps: []),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on negative learning step value', () {
      expect(
        () => FSRS6Config(learningSteps: [60, -10]),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on graduatingInterval <= 0', () {
      expect(
        () => FSRS6Config(graduatingInterval: 0),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });

    test('throws on easyInterval <= 0', () {
      expect(
        () => FSRS6Config(easyInterval: 0),
        throwsA(isA<InvalidConfigurationException>()),
      );
    });
  });
}
