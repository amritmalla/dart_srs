import 'package:dart_srs/dart_srs.dart';
import 'package:test/test.dart';

void main() {
  const exact = TypingAccuracy.exact;
  const close = TypingAccuracy.close;
  const wrong = TypingAccuracy.wrong;
  const checker = TypedAnswerChecker();

  void expectAll(
    Map<(String, String), TypingAccuracy> cases, [
    TypedAnswerChecker checker = checker,
  ]) {
    cases.forEach((words, expected) {
      final (typed, answer) = words;
      expect(
        checker.check(typed, accepted: [answer]),
        expected,
        reason: '"$typed" for "$answer"',
      );
    });
  }

  test('ignores capitals, spaces, punctuation and hyphens', () {
    expectAll({
      ('ephemeral', 'ephemeral'): exact,
      ('  Ephemeral ', 'ephemeral'): exact,
      ('new   york', 'New York'): exact,
      ('well being', 'well-being'): exact,
      ('dont', 'don\u2019t'): exact,
      ('como estas', '\u00bfComo estas?'): exact,
      ('Dr Who', 'Dr. Who'): exact,
      ('istanbul', '\u0130stanbul'): exact, // same on the VM and the web
    });
  });

  test('counts typos, with a swap of neighbours as one', () {
    expectAll({
      ('recieve', 'receive'): close, // swapped
      ('receve', 'receive'): close, // removed
      ('recceive', 'receive'): close, // added
      ('receave', 'receive'): close, // replaced
      ('raceave', 'receive'): wrong, // two in 7 letters
      ('ephemerel', 'ephemeral'): close, // one in 9
      ('ephmerl', 'ephemeral'): close, // two in 9
      ('efemural', 'ephemeral'): wrong, // three in 9
      ('unhappy', 'happy'): wrong,
      ('illegal', 'legal'): wrong,
      ('impossible', 'possible'): wrong,
    });
  });

  test('the typo limit follows the length of the answer', () {
    expect([4, 5, 8, 9].map(TypedAnswerChecker.defaultAllowedTypos), [
      0,
      1,
      1,
      2,
    ]);
    expectAll({('cold', 'gold'): wrong, ('golds', 'gold'): wrong});
  });

  test('allowedTypos can be changed', () {
    expectAll({
      ('recieve', 'receive'): wrong,
      ('Receive', 'receive'): exact,
    }, TypedAnswerChecker(allowedTypos: (_) => 0));
    expectAll({
      ('cold', 'gold'): close,
    }, TypedAnswerChecker(allowedTypos: (length) => length ~/ 4));
  });

  test('empty answers are wrong', () {
    expectAll({
      ('', 'word'): wrong,
      ('   ', 'word'): wrong,
      ('...', 'word'): wrong,
      ('', '?'): wrong,
    });
  });

  test('an answer made only of punctuation can be matched', () {
    expectAll({('?', '?'): exact, ('!', '?'): wrong, ('c', 'C++'): wrong});
  });

  test('numbers must match', () {
    expectAll({
      ('born in 1945', 'born in 1945'): exact,
      ('born in 1946', 'born in 1945'): wrong,
      ('born in 1954', 'born in 1945'): wrong,
      ('bron in 1945', 'born in 1945'): close,
      ('35 metres', '3.5 metres'): wrong,
      ('5', '-5'): wrong,
      ('\u22125', '-5'): exact,
      ('1914 1918', '1914\u20131918'): exact,
      ('It was 5', 'It was 5.'): exact,
    });
  });

  group('accents', () {
    const cases = [
      ('cafe', 'caf\u00e9'),
      ('caf\u00e8', 'caf\u00e9'),
      ('ano', 'a\u00f1o'),
      ('Lodz', '\u0141\u00f3d\u017a'),
      ('tieng viet', 'ti\u1ebfng Vi\u1ec7t'),
      ('muon', 'm\u01b0\u01a1n'),
    ];

    test('mistakes are judged by accentMistakes', () {
      for (final expected in TypingAccuracy.values) {
        expectAll({
          for (final words in cases) words: expected,
        }, TypedAnswerChecker(accentMistakes: expected));
      }
    });

    test('mistakes are close by default', () {
      expectAll({for (final words in cases) words: close});
    });

    test('correct accents are exact however they are encoded', () {
      for (final setting in TypingAccuracy.values) {
        expectAll({
          ('cafe\u0301', 'caf\u00e9'): exact,
          ('CAF\u00c9', 'cafe\u0301'): exact,
          ('vie\u0323\u0302t', 'vi\u1ec7t'): exact,
        }, TypedAnswerChecker(accentMistakes: setting));
      }
    });

    test('when wrong, a typo does not hide an accent mistake', () {
      expectAll({
        ('informacion', 'informaci\u00f3n'): wrong,
        ('infrmacion', 'informaci\u00f3n'): wrong,
        ('infrmaci\u00f3n', 'informaci\u00f3n'): close,
      }, const TypedAnswerChecker(accentMistakes: wrong));
    });
  });

  test('other alphabets are compared letter by letter', () {
    expectAll({
      ('ПРИВЕТ', 'привет'): exact,
      ('превет', 'привет'): close,
      ('ねこ', 'いぬ'): wrong,
      ('ねこ', 'ねこ'): exact,
    });
  });

  group('several answers', () {
    test('the best match wins', () {
      const accepted = ['color', 'colour'];
      expect(checker.check('colour', accepted: accepted), exact);
      expect(checker.check('colour', accepted: ['color']), close);
      expect(checker.check('colur', accepted: accepted), close);
      expect(checker.check('shade', accepted: accepted), wrong);
    });

    test('rejected words are never close', () {
      expect(checker.check('effect', accepted: ['affect']), close);
      expect(
        checker.check('Effect.', accepted: ['affect'], rejected: ['effect']),
        wrong,
      );
      expect(
        checker.check('afect', accepted: ['affect'], rejected: ['effect']),
        close,
      );
    });

    test('a misspelled rejected word is not close to the answer', () {
      TypingAccuracy check(String typed, List<String> rejected) =>
          checker.check(typed, accepted: ['complement'], rejected: rejected);
      expect(check('complimant', []), close);
      // One typo from compliment, two from complement.
      expect(check('complimant', ['compliment']), wrong);
      expect(check('complemant', ['compliment']), close);
      // The answer itself may be in the deck.
      expect(check('complemant', ['compliment', 'complement']), close);
    });

    test('an accepted answer wins over a rejected one', () {
      const deck = ['affect', 'effect'];
      expect(
        checker.check('affect', accepted: ['affect'], rejected: deck),
        exact,
      );
    });

    test('accepted must not be empty', () {
      expect(() => checker.check('a', accepted: []), throwsArgumentError);
    });
  });

  test('the result can be rated by TypingAdapter', () {
    SRSRating rate(String typed) => const TypingAdapter().mapOutcome(
      TypingOutcome(accuracy: checker.check(typed, accepted: ['receive'])),
    );
    expect(rate('receive'), SRSRating.good);
    expect(rate('recieve'), SRSRating.hard);
    expect(rate('take'), SRSRating.again);
  });
}
