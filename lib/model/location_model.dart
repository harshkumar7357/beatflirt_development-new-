class LocationSuggestion {
  final String name;
  final String placeId;

  LocationSuggestion({required this.name, required this.placeId});

  factory LocationSuggestion.fromJson(Map<String, dynamic> json) {
    return LocationSuggestion(
      name: json['description']?.toString() ?? json['name']?.toString() ?? '',
      placeId: json['place_id']?.toString() ?? '',
    );
  }
}
