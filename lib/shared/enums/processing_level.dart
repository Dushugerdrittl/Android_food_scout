/// NOVA-style processing classification for packaged foods.
enum ProcessingLevel {
  /// Unprocessed / minimally processed (e.g. fresh produce, pulses).
  unprocessed,

  /// Processed culinary ingredients (e.g. oils, salt, sugar).
  processed,

  /// Ultra-processed — typical packaged snacks, instant foods.
  ultraProcessed,

  /// Unknown — insufficient label data.
  unknown;

  String get label => switch (this) {
        ProcessingLevel.unprocessed => 'unprocessed',
        ProcessingLevel.processed => 'processed',
        ProcessingLevel.ultraProcessed => 'ultra_processed',
        ProcessingLevel.unknown => 'unknown',
      };
}