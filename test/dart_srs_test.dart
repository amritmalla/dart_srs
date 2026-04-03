import 'package:dart_srs/dart_srs.dart';
import 'package:test/test.dart';

void main() {
  test('public API smoke test', () {
    final algorithm = FSRS6Algorithm(config: FSRS6Config());
    expect(algorithm.getInitialCardState('card').cardId, 'card');
  });
}
