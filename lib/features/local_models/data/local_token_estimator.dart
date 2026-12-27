/// Conservative on-device token estimator ported from Google AI Edge Gallery's
/// `DefaultTokenEstimator.kt` and `TruncationContextCompactor.kt`.
///
/// Extended with Cyrillic / non-Latin density awareness so Russian + source-code
/// prompts never overrun small local context windows (2K–8K).
class LocalTokenEstimator {
  const LocalTokenEstimator._();

  /// English / ASCII code average (~4 chars/tok -> 3.5 overcounts safely).
  static const double asciiCharsPerToken = 3.5;

  /// Cyrillic / Russian SentencePiece tokenization is denser than English.
  static const double cyrillicCharsPerToken = 2.4;

  /// CJK characters commonly tokenize near ~1 token per character.
  static const double cjkCharsPerToken = 1.2;

  /// Per-message chat template wrapper overhead (role header, turn delimiters).
  static const int messageTemplateOverheadTokens = 8;

  /// Fallback overhead per tool schema when full JSON length is unavailable.
  static const int estimatedTokensPerTool = 64;

  /// Mel frontend audio token rate (100 fps / 16x encoder downsampling).
  static const double audioTokensPerSecond = 6.25;

  /// Approximate words per token (inverse of 4 tokens per 3 words rule).
  static const double wordsPerToken = 0.75;

  /// Estimates text tokens, rounding up to stay safely within context budgets.
  static int estimateTextTokens(String text) {
    if (text.isEmpty) return 0;
    var asciiUnits = 0;
    var cyrillicUnits = 0;
    var cjkUnits = 0;
    var otherUnits = 0;

    for (var i = 0; i < text.length; i++) {
      final cu = text.codeUnitAt(i);
      if (cu <= 0x7F) {
        asciiUnits++;
      } else if (cu >= 0x0400 && cu <= 0x04FF) {
        cyrillicUnits++;
      } else if ((cu >= 0x4E00 && cu <= 0x9FFF) ||
          (cu >= 0x3040 && cu <= 0x30FF) ||
          (cu >= 0xAC00 && cu <= 0xD7AF)) {
        cjkUnits++;
      } else {
        otherUnits++;
      }
    }

    final estimate = (asciiUnits / asciiCharsPerToken) +
        (cyrillicUnits / cyrillicCharsPerToken) +
        (cjkUnits / cjkCharsPerToken) +
        (otherUnits / cyrillicCharsPerToken);
    return estimate.ceil();
  }

  /// Estimates token usage for a single chat message including template framing.
  static int estimateMessageTokens(String text) =>
      estimateTextTokens(text) + messageTemplateOverheadTokens;

  /// Estimates token usage for tool declarations.
  static int estimateToolsTokens({
    required int toolCount,
    int? serializedJsonChars,
  }) {
    if (toolCount <= 0) return 0;
    if (serializedJsonChars != null && serializedJsonChars > 0) {
      return (serializedJsonChars / asciiCharsPerToken).ceil() + toolCount * 8;
    }
    return toolCount * estimatedTokensPerTool;
  }

  /// Estimates audio tokens for [durationSec] seconds of 16 kHz mono audio.
  static int estimateAudioTokens(double durationSec) {
    if (!durationSec.isFinite || durationSec <= 0) return 0;
    return (durationSec * audioTokensPerSecond).ceil();
  }

  /// Estimates audio tokens for a [Duration].
  static int estimateAudioTokensFromDuration(Duration duration) {
    if (duration <= Duration.zero) return 0;
    final secs = duration.inMicroseconds / Duration.microsecondsPerSecond;
    return (secs * audioTokensPerSecond).ceil();
  }

  /// Converts a token budget to a conservative English word limit.
  static int tokensToWords(int tokens) {
    if (tokens <= 0) return 0;
    return (tokens * wordsPerToken).floor();
  }

  /// Converts a token budget to a conservative ASCII character limit.
  static int tokensToChars(int tokens) {
    if (tokens <= 0) return 0;
    return (tokens * asciiCharsPerToken).floor();
  }
}
