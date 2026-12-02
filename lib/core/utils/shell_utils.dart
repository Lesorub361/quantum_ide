/// Helpers for building shell commands safely.
///
/// Every dynamic value (paths, package names, environment values, user input)
/// MUST be passed through [shellQuote] before being interpolated into a
/// command that is later executed by `bash -c` / `sh -c` / `eval`.
library;

/// Quotes [value] as a single POSIX shell word.
///
/// Everything inside single quotes is literal, so this is safe for paths,
/// package names, URLs and arbitrary user input. An embedded apostrophe is
/// emitted as the standard `'\\''` sequence.
String shellQuote(String value) {
  if (value.isEmpty) return "''";
  return "'${value.replaceAll("'", "'\\''")}'";
}

/// Quotes every element of [values] and joins them with spaces.
String shellQuoteAll(Iterable<String> values) =>
    values.map(shellQuote).join(' ');

/// Validates that [value] only contains characters safe for an unquoted
/// package/identifier token. Returns the value unchanged or throws.
String safeToken(String value, {String field = 'value'}) {
  if (value.isEmpty || !RegExp(r'^[A-Za-z0-9_.@+:/-]+$').hasMatch(value)) {
    throw ArgumentError('Unsafe $field: $value');
  }
  return value;
}
