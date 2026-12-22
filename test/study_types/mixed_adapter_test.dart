import 'package:dart_srs/dart_srs.dart';
import 'package:test/test.dart';

class _LongTypingOutcome extends TypingOutcome {
  const _LongTypingOutcome() : super(accuracy: TypingAccuracy.wrong);
}

class _AlwaysEasy implements StudyTypeAdapter<_LongTypingOutcome> {
  const _AlwaysEasy();

  @override
  SRSRating mapOutcome(_LongTypingOutcome outcome) => SRSRating.easy;
}

void main() {
  const typed = TypingOutcome(accuracy: TypingAccuracy.close);
  const wrongChoice = MCQOutcome(
    isCorrect: false,
    responseTimeMs: 1000,
    optionsCount: 4,
  );

  test('uses the adapter added for each outcome type', () {
    final adapter = MixedAdapter()
      ..add(const MCQAdapter())
      ..add(const TypingAdapter());
    expect(adapter.mapOutcome(wrongChoice), SRSRating.again);
    expect(adapter.mapOutcome(typed), SRSRating.hard);
  });

  test('throws when no adapter accepts the outcome', () {
    expect(() => MixedAdapter().mapOutcome(typed), throwsArgumentError);
    final adapter = MixedAdapter()..add(const MCQAdapter());
    expect(
      () => adapter.mapOutcome(typed),
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('TypingOutcome'),
        ),
      ),
    );
  });

  test('the first matching adapter wins', () {
    const outcome = _LongTypingOutcome();
    final specificFirst = MixedAdapter()
      ..add(const _AlwaysEasy())
      ..add(const TypingAdapter());
    expect(specificFirst.mapOutcome(outcome), SRSRating.easy);
    final generalFirst = MixedAdapter()
      ..add(const TypingAdapter())
      ..add(const _AlwaysEasy());
    expect(generalFirst.mapOutcome(outcome), SRSRating.again);
  });
}
