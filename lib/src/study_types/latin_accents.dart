/// Splits accented Latin letters into a plain letter and its accents, because
/// Dart has no built-in Unicode normalization. Expects lowercase [text].
///
/// This makes a single `é` equal to an `e` followed by a combining accent.
String splitAccents(String text) =>
    text.split('').map((char) => _split[char] ?? char).join();

/// Removes the accents from text returned by [splitAccents].
String removeAccents(String text) => text.replaceAll(_marks, '');

/// Returns the accented letters of text returned by [splitAccents], in order.
String accentedLetters(String text) =>
    _accented.allMatches(text).map((match) => match[0]).join();

final _marks = RegExp('[\u0300-\u036f]');
final _accented = RegExp('.[\u0300-\u036f]+');

final Map<String, String> _split = {
  for (final MapEntry(key: marks, value: letters) in _lettersByMarks.entries)
    for (var i = 0; i < letters.length; i += 2)
      letters[i + 1]: '${letters[i]}$marks',
};

/// Each plain letter is followed by its accented form.
const _lettersByMarks = {
  '\u0300': 'aàeèiìoòuùyỳ',
  '\u0301': 'aáeéiíoóuúyýcćlĺnńrŕsśzź',
  '\u0302': 'aâeêiîoôuûcĉgĝhĥjĵsŝwŵyŷ',
  '\u0303': 'aãnñoõiĩuũeẽyỹ',
  '\u0308': 'aäeëiïoöuüyÿ',
  '\u030a': 'aåuů',
  '\u0327': 'cçgģkķlļnņrŗsştţ',
  '\u0304': 'aāeēiīoōuū',
  '\u0306': 'aăeĕgğiĭoŏuŭ',
  '\u0328': 'aąeęiįuų',
  '\u0307': 'cċeėgġzż',
  '\u030c': 'cčdďeělľnňrřsštťzžaǎiǐoǒuǔ',
  '\u030b': 'oőuű',
  '\u0308\u0304': 'uǖ',
  '\u0308\u0301': 'uǘ',
  '\u0308\u030c': 'uǚ',
  '\u0308\u0300': 'uǜ',
  '\u0326': 'sștț',
  '\u0323': 'aạeẹiịoọuụyỵ',
  '\u0309': 'aảeẻiỉoỏuủyỷ',
  '\u0302\u0301': 'aấeếoố',
  '\u0302\u0300': 'aầeềoồ',
  '\u0302\u0309': 'aẩeểoổ',
  '\u0302\u0303': 'aẫeễoỗ',
  '\u0323\u0302': 'aậeệoộ',
  '\u0306\u0301': 'aắ',
  '\u0306\u0300': 'aằ',
  '\u0306\u0309': 'aẳ',
  '\u0306\u0303': 'aẵ',
  '\u0323\u0306': 'aặ',
  '\u031b': 'oơuư',
  '\u031b\u0301': 'oớuứ',
  '\u031b\u0300': 'oờuừ',
  '\u031b\u0309': 'oởuử',
  '\u031b\u0303': 'oỡuữ',
  '\u031b\u0323': 'oợuự',
  '\u0335': 'dđlł',
  '\u0338': 'oø',
};
