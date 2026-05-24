import 'package:dart_srs/dart_srs.dart';

void main() {
  final algorithm = FSRS6Algorithm(config: FSRS6Config());
  final card = algorithm.getInitialCardState('demo');
  print(
    'New card ${card.cardId}: phase=${card.cardPhase}, due=${card.dueDate}',
  );
}
