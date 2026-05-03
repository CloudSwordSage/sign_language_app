class TranslationResult {
  final String text;
  final double confidence;
  final DateTime timestamp;
  final String language;

  TranslationResult({
    required this.text,
    required this.confidence,
    String? language,
    DateTime? timestamp,
  })  : language = language ?? 'csl',
        timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'text': text,
        'confidence': confidence,
        'language': language,
        'timestamp': timestamp.millisecondsSinceEpoch,
      };

  factory TranslationResult.fromJson(Map<String, dynamic> json) =>
      TranslationResult(
        text: json['text'] ?? '',
        confidence: (json['confidence'] ?? 0.0).toDouble(),
        language: json['language'] ?? 'csl',
        timestamp: json['timestamp'] != null
            ? DateTime.fromMillisecondsSinceEpoch(json['timestamp'])
            : DateTime.now(),
      );
}
