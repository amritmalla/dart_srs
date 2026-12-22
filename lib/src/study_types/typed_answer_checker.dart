import 'dart:math';

import '../models/outcomes.dart';
import 'latin_accents.dart';

/// Judges a typed answer as exact, close or wrong, for use in a [TypingOutcome].
///
/// ```dart
/// const checker = TypedAnswerChecker();
/// checker.check('recieve', accepted: ['receive']); // TypingAccuracy.close
/// ```
///
/// Capital letters, extra spaces and punctuation are ignored, and a hyphen counts
/// as a space. Numbers must always match.
class TypedAnswerChecker {
  /// Returns how many typos are still close for an answer of the given length.
  ///
  /// A typo is one letter added, removed or replaced, or two neighbouring letters
  /// swapped. Defaults to [defaultAllowedTypos].
  final int Function(int answerLength) allowedTypos;

  /// How to judge an answer whose accents are missing or wrong.
  ///
  /// Defaults to [TypingAccuracy.close]. Use [TypingAccuracy.exact] to ignore
  /// accents, or [TypingAccuracy.wrong] where they change the meaning, as in
  /// Spanish `ano` and `año`. Covers Latin letters.
  final TypingAccuracy accentMistakes;

  /// Creates a constant [TypedAnswerChecker].
  const TypedAnswerChecker({
    this.allowedTypos = defaultAllowedTypos,
    this.accentMistakes = TypingAccuracy.close,
  });

  /// Allows no typos up to 4 characters, 1 up to 8, and 2 in longer answers.
  static int defaultAllowedTypos(int answerLength) => switch (answerLength) {
    <= 4 => 0,
    <= 8 => 1,
    _ => 2,
  };

  /// Compares [typed] with every answer in [accepted] and returns the best result.
  ///
  /// Spelling alone cannot tell a typo from another real word, such as `effect`
  /// for `affect`. List such words in [rejected] and they are always wrong, as is
  /// anything with fewer typos from one of them than from the answer. An answer in
  /// both lists is accepted, so [rejected] can be a whole deck.
  ///
  /// Throws an [ArgumentError] if [accepted] is empty.
  TypingAccuracy check(
    String typed, {
    required Iterable<String> accepted,
    Iterable<String> rejected = const [],
  }) {
    if (accepted.isEmpty) {
      throw ArgumentError.value(accepted, 'accepted', 'must not be empty');
    }
    final raw = typed.trim();
    if (raw.isEmpty) return TypingAccuracy.wrong;
    // Covers answers that are only punctuation, which _normalize would empty.
    if (accepted.any((answer) => answer.trim() == raw)) {
      return TypingAccuracy.exact;
    }

    final text = _normalize(typed);
    if (text.isEmpty) return TypingAccuracy.wrong;
    final answers = accepted.map(_normalize).toList();
    if (answers.contains(text)) return TypingAccuracy.exact;
    final others = rejected.map(_normalize).toList();
    if (others.contains(text)) return TypingAccuracy.wrong;

    final typos = [
      for (final answer in answers)
        if (_isClose(text, answer)) _typos(text, answer),
    ];
    if (typos.isEmpty) return TypingAccuracy.wrong;
    final fewest = typos.reduce(min);
    return others.any((word) => _isWithin(fewest - 1, text, word))
        ? TypingAccuracy.wrong
        : TypingAccuracy.close;
  }

  String _normalize(String text) {
    final result = splitAccents(
      text
          .toLowerCase()
          // Dart lowercases \u0130 differently on the VM and the web.
          .replaceAll('i\u0307', 'i')
          .replaceAll(_dash, '-')
          .replaceAll(_hyphen, ' ')
          .replaceAll(_punctuation, '')
          .replaceAll(_spaces, ' ')
          .trim(),
    );
    return accentMistakes == TypingAccuracy.exact
        ? removeAccents(result)
        : result;
  }

  bool _isClose(String text, String answer) {
    if (_numbersIn(text) != _numbersIn(answer)) return false;
    if (accentMistakes == TypingAccuracy.wrong &&
        accentedLetters(text) != accentedLetters(answer)) {
      return false;
    }
    final length = removeAccents(answer).runes.length;
    return _isWithin(allowedTypos(length), text, answer);
  }

  static bool _isWithin(int limit, String text, String other) {
    final difference =
        removeAccents(text).runes.length - removeAccents(other).runes.length;
    return difference.abs() <= limit && _typos(text, other) <= limit;
  }

  /// The Damerau-Levenshtein distance, in its optimal string alignment form.
  /// Accents are not counted.
  static int _typos(String text, String other) {
    final a = removeAccents(text).runes.toList();
    final b = removeAccents(other).runes.toList();
    final cost = [
      for (var i = 0; i <= a.length; i++)
        [for (var j = 0; j <= b.length; j++) i == 0 ? j : (j == 0 ? i : 0)],
    ];
    for (var i = 1; i <= a.length; i++) {
      for (var j = 1; j <= b.length; j++) {
        var best = min(
          min(cost[i - 1][j], cost[i][j - 1]) + 1,
          cost[i - 1][j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1),
        );
        if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1]) {
          best = min(best, cost[i - 2][j - 2] + 1);
        }
        cost[i][j] = best;
      }
    }
    return cost[a.length][b.length];
  }

  static String _numbersIn(String text) =>
      _number.allMatches(text).map((match) => match[0]).join(' ');

  static final _dash = RegExp('[\u2010-\u2015\u2212]');
  // Keeps the minus sign of a negative number.
  static final _hyphen = RegExp(r'(?<=\S)-|-(?!\d)');
  // Keeps a point or comma inside a number.
  static final _punctuation = RegExp(
    '[!?;:()\\[\\]"\'`\u00a1\u00bf\u00ab\u00bb\u02bc\u2018-\u201f\u2026]'
    r'|(?<!\d)[.,]|[.,](?!\d)',
  );
  static final _spaces = RegExp(r'\s+');
  static final _number = RegExp(r'-?\d+(?:[.,]\d+)*');
}
