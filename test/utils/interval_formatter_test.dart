import 'package:test/test.dart';
import 'package:dart_srs/src/utils/interval_formatter.dart';

void main() {
  group('IntervalFormatter.format', () {
    test('formats seconds for intervals < 1 minute', () {
      expect(IntervalFormatter.format(0.0005), '43s'); // 0.0005 days = 43.2s
      expect(
        IntervalFormatter.format(0.0007),
        '1m',
      ); // 0.0007 days = 60.48s rounds to 1m
    });

    test('formats minutes for intervals < 1 hour', () {
      expect(IntervalFormatter.format(1.0 / 1440), '1m');
      expect(IntervalFormatter.format(10.0 / 1440), '10m');
      expect(IntervalFormatter.format(30.0 / 1440), '30m');
    });

    test('formats hours for intervals < 1 day', () {
      expect(IntervalFormatter.format(1.0 / 24), '1h');
      expect(IntervalFormatter.format(3.0 / 24), '3h');
      expect(IntervalFormatter.format(0.5), '12h');
    });

    test('formats days for intervals < 30 days', () {
      expect(IntervalFormatter.format(1.0), '1d');
      expect(IntervalFormatter.format(5.0), '5d');
      expect(IntervalFormatter.format(29.0), '29d');
    });

    test('formats months for intervals < 365 days', () {
      expect(IntervalFormatter.format(30.0), '1mo');
      expect(IntervalFormatter.format(60.0), '2mo');
      expect(IntervalFormatter.format(180.0), '6mo');
    });

    test('formats years for intervals >= 365 days', () {
      expect(IntervalFormatter.format(365.0), '1y');
      expect(IntervalFormatter.format(547.5), '1.5y');
      expect(IntervalFormatter.format(730.0), '2y');
    });

    test('handles zero', () {
      expect(IntervalFormatter.format(0.0), '0s');
    });
  });
}
