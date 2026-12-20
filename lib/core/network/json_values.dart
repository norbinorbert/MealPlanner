// Helpers for reading values from decoded JSON.
//
// JSON from the backend, the AI or the local cache is external data: a field
// may be missing, null, or have another type than expected (a number sent as
// the string "450", for example). These functions accept what can be
// converted without guessing and return `null` for everything else.

/// Trimmed, non-empty text for a string or number, otherwise `null`.
String? readText(Object? value) {
  final text = switch (value) {
    String() => value.trim(),
    num() => value.toString(),
    _ => '',
  };
  return text.isEmpty ? null : text;
}

/// A finite number for a number or numeric string, otherwise `null`.
double? readNumber(Object? value) {
  final number = switch (value) {
    num() => value.toDouble(),
    String() => double.tryParse(value.trim()),
    _ => null,
  };
  return number == null || !number.isFinite ? null : number;
}

/// A whole number of at least [min] for a number or numeric string,
/// otherwise `null`. Fractions are rounded.
int? readWholeNumber(Object? value, {int min = 0}) {
  final number = readNumber(value)?.round();
  return number == null || number < min ? null : number;
}
