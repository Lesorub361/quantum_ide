/// Classifies provider/transport error texts so callers can decide between
/// retrying, switching to a fallback model, or surfacing the error.
library;

enum ProviderErrorKind {
  rateLimit,
  overloaded,
  safetyFilter,
  modelUnavailable,
  auth,
  contextOverflow,
  badRequest,
  network,
  unknown,
}

final _rateLimit = RegExp(
  r'\b429\b|rate[ -]?limit|too many requests|quota|resource_exhausted|'
  r'insufficient[_ ]credits|credit balance',
  caseSensitive: false,
);
final _overloaded = RegExp(
  r'\b(500|502|503|504|529)\b|overloaded|temporarily unavailable|'
  r'service unavailable|bad gateway|gateway time-?out|upstream|capacity',
  caseSensitive: false,
);
final _safety = RegExp(
  r'content safety|safety screening|content[_ ]filter|blocked by .{0,20}safety|'
  r'moderation',
  caseSensitive: false,
);
final _modelUnavailable = RegExp(
  r'no endpoints found|model (?:is )?not found|no such model|model_not_found|'
  r'does not support (?:tool|function)|tool use is not supported|'
  r'not support(?:ed)? (?:tool|function)|provider returned error|'
  r'model.{0,30}(?:deprecated|disabled|unavailable)',
  caseSensitive: false,
);
final _auth = RegExp(
  r'\b(401|403)\b|invalid[_ ]api[_ ]key|unauthorized|forbidden|'
  r'authentication_error|permission_error|incorrect api key',
  caseSensitive: false,
);
final _context = RegExp(
  r'context.{0,20}(length|window|exceed)|too (long|many tokens)|'
  r'maximum.{0,20}(context|tokens)|prompt is too long',
  caseSensitive: false,
);
final _network = RegExp(
  r'socketexception|connection (?:refused|reset|closed)|failed host lookup|'
  r'timed? ?out|timeout|network is unreachable|handshake|connection error',
  caseSensitive: false,
);
final _badRequest = RegExp(r'\b(400|404|422)\b|invalid_request_error',
    caseSensitive: false);

/// Maps a raw error message to a [ProviderErrorKind].
ProviderErrorKind classifyProviderError(String message) {
  if (_context.hasMatch(message)) return ProviderErrorKind.contextOverflow;
  if (_safety.hasMatch(message)) return ProviderErrorKind.safetyFilter;
  if (_rateLimit.hasMatch(message)) return ProviderErrorKind.rateLimit;
  if (_modelUnavailable.hasMatch(message)) {
    return ProviderErrorKind.modelUnavailable;
  }
  if (_auth.hasMatch(message)) return ProviderErrorKind.auth;
  if (_overloaded.hasMatch(message)) return ProviderErrorKind.overloaded;
  if (_network.hasMatch(message)) return ProviderErrorKind.network;
  if (_badRequest.hasMatch(message)) return ProviderErrorKind.badRequest;
  return ProviderErrorKind.unknown;
}

/// Whether switching to a *different model* can plausibly fix [message].
///
/// Context-overflow and plain bad requests are excluded: the same request
/// would fail on the next model too (the loop handles overflow by compacting).
bool shouldFallbackToNextModel(String message) {
  return switch (classifyProviderError(message)) {
    ProviderErrorKind.rateLimit ||
    ProviderErrorKind.overloaded ||
    ProviderErrorKind.safetyFilter ||
    ProviderErrorKind.modelUnavailable ||
    ProviderErrorKind.auth ||
    ProviderErrorKind.network ||
    ProviderErrorKind.unknown => true,
    ProviderErrorKind.contextOverflow || ProviderErrorKind.badRequest => false,
  };
}
