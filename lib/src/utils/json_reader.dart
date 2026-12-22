/// Reads typed values from decoded JSON.
///
/// A missing or `null` field gives the fallback. Without a fallback, or when the
/// value has the wrong type, it throws a [FormatException] that names the field.
class JsonReader {
  /// Creates a reader over [_json].
  const JsonReader(this._json);

  final Map<String, dynamic> _json;

  /// Reads a string.
  String string(String key) => _read(key, (v) => v is String ? v : null, null);

  /// Reads a string that may be absent.
  String? optionalString(String key) => _json[key] == null ? null : string(key);

  /// Reads a number.
  double number(String key, [double? fallback]) =>
      _read(key, (v) => v is num ? v.toDouble() : null, fallback);

  /// Reads a whole number. Accepts `3.0`, which some databases return for `3`.
  int integer(String key, [int? fallback]) => _read(
    key,
    (v) => v is num && v.isFinite && v == v.truncate() ? v.toInt() : null,
    fallback,
  );

  /// Reads a whole number that may be absent.
  int? optionalInteger(String key) => _json[key] == null ? null : integer(key);

  /// Reads an ISO 8601 date as UTC.
  DateTime date(String key) => _read(
    key,
    (v) => v is String ? DateTime.tryParse(v)?.toUtc() : null,
    null,
  );

  /// Reads an ISO 8601 date that may be absent.
  DateTime? optionalDate(String key) => _json[key] == null ? null : date(key);

  /// Reads one of [values] by name.
  T enumValue<T extends Enum>(String key, List<T> values) =>
      _read(key, (v) => values.where((e) => e.name == v).firstOrNull, null);

  /// Reads a nested object that may be absent.
  Map<String, dynamic>? optionalMap(String key) => _json[key] == null
      ? null
      : _read(
          key,
          (v) => v is Map && v.keys.every((k) => k is String)
              ? Map<String, dynamic>.from(v)
              : null,
          null,
        );

  T _read<T extends Object>(
    String key,
    T? Function(Object value) convert,
    T? fallback,
  ) {
    final value = _json[key];
    final result = value == null ? fallback : convert(value);
    if (result != null) return result;
    throw FormatException(
      value == null ? 'Missing "$key"' : 'Invalid "$key": $value',
    );
  }
}
