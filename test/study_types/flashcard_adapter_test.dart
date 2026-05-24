import 'package:test/test.dart';
import 'package:dart_srs/src/study_types/flashcard_adapter.dart';
import 'package:dart_srs/src/models/outcomes.dart';
import 'package:dart_srs/src/core/srs_rating.dart';

void main() {
  final adapter = FlashcardAdapter();
  group('FlashcardAdapter', () {
    test('passes through again', () {
      expect(
        adapter.mapOutcome(FlashcardOutcome(rating: SRSRating.again)),
        SRSRating.again,
      );
    });
    test('passes through hard', () {
      expect(
        adapter.mapOutcome(FlashcardOutcome(rating: SRSRating.hard)),
        SRSRating.hard,
      );
    });
    test('passes through good', () {
      expect(
        adapter.mapOutcome(FlashcardOutcome(rating: SRSRating.good)),
        SRSRating.good,
      );
    });
    test('passes through easy', () {
      expect(
        adapter.mapOutcome(FlashcardOutcome(rating: SRSRating.easy)),
        SRSRating.easy,
      );
    });
  });
}
