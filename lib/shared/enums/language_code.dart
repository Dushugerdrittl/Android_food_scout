/// Supported UI languages. Hindi-first for the Indian market, English fallback.
enum LanguageCode {
  hindi('hi'),
  english('en');

  /// BCP-47 / Intl locale code.
  final String value;

  const LanguageCode(this.value);
}