class EventFilterState {
  final String keyword; // maps to API 'keyword' field (event name search)
  final String location; // also maps to API 'keyword' (combined with name)
  final String eventType; // 'public' or 'private'

  const EventFilterState({
    this.keyword = '',
    this.location = '',
    this.eventType = 'public',
  });

  EventFilterState copyWith({
    String? keyword,
    String? location,
    String? eventType,
  }) => EventFilterState(
    keyword: keyword ?? this.keyword,
    location: location ?? this.location,
    eventType: eventType ?? this.eventType,
  );

  bool get hasActiveFilter =>
      keyword.trim().isNotEmpty || location.trim().isNotEmpty;

  /// The combined keyword sent to the API.
  /// API payload field: "keyword"
  /// If both filled → combine them so API searches both
  String get apiKeyword {
    final k = keyword.trim();
    final l = location.trim();
    if (k.isNotEmpty && l.isNotEmpty) return '$k $l';
    if (k.isNotEmpty) return k;
    if (l.isNotEmpty) return l;
    return '';
  }
}

class EventFilterResult {
  final String keyword;
  final String location;

  const EventFilterResult({required this.keyword, required this.location});

  bool get isEmpty => keyword.trim().isEmpty && location.trim().isEmpty;

  @override
  String toString() =>
      'EventFilterResult(keyword: "$keyword", location: "$location")';
}
