import 'package:test/test.dart';
import 'package:dart_srs/src/study_types/typing_adapter.dart';
import 'package:dart_srs/src/models/outcomes.dart';
import 'package:dart_srs/src/core/srs_rating.dart';

void main() {
  group('TypingAdapter', () {
    final adapter = TypingAdapter();
    test('wrong → again', () {
      expect(
        adapter.mapOutcome(TypingOutcome(accuracy: TypingAccuracy.wrong)),
        SRSRating.again,
      );
    });
    test('close → hard', () {
      expect(
        adapter.mapOutcome(TypingOutcome(accuracy: TypingAccuracy.close)),
        SRSRating.hard,
      );
    });
    test('exact without response time → good', () {
      expect(
        adapter.mapOutcome(TypingOutcome(accuracy: TypingAccuracy.exact)),
        SRSRating.good,
      );
    });
    test('exact + slow → good', () {
      expect(
        adapter.mapOutcome(
          TypingOutcome(accuracy: TypingAccuracy.exact, responseTimeMs: 5000),
        ),
        SRSRating.good,
      );
    });
    test('exact + fast → easy', () {
      expect(
        adapter.mapOutcome(
          TypingOutcome(accuracy: TypingAccuracy.exact, responseTimeMs: 2000),
        ),
        SRSRating.easy,
      );
    });
    test('custom fastThresholdMs', () {
      final customAdapter = TypingAdapter(fastThresholdMs: 5000);
      expect(
        customAdapter.mapOutcome(
          TypingOutcome(accuracy: TypingAccuracy.exact, responseTimeMs: 4000),
        ),
        SRSRating.easy,
      );
    });
  });
}
