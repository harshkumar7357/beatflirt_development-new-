class SpeedDateFilter {
  const SpeedDateFilter({
    this.userType = 'other',
    this.searchKeyword = '',
    this.locationText = '',
    this.lat = '0',
    this.lng = '0',
    this.city = '0',
    this.profileTypeArray = const <String>[],
  });

  final String userType;
  final String searchKeyword;
  final String locationText;
  final String lat;
  final String lng;
  final String city;
  final List<String> profileTypeArray;

  SpeedDateFilter copyWith({
    String? userType,
    String? searchKeyword,
    String? locationText,
    String? lat,
    String? lng,
    String? city,
    List<String>? profileTypeArray,
  }) {
    return SpeedDateFilter(
      userType: userType ?? this.userType,
      searchKeyword: searchKeyword ?? this.searchKeyword,
      locationText: locationText ?? this.locationText,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      city: city ?? this.city,
      profileTypeArray: profileTypeArray ?? this.profileTypeArray,
    );
  }

  Map<String, dynamic> toJson() => {
    'user_type': userType,
    'search_keyword': searchKeyword,
    'keyword': searchKeyword,
    'lat': lat,
    'lng': lng,
    'city': city,
    'profileTypeArray': profileTypeArray,
  };
}

class SpeedDateImage {
  SpeedDateImage({
    required this.profileImage,
    required this.dummyProfileImage,
    required this.showProfileImage,
  });

  final String profileImage;
  final String dummyProfileImage;
  final bool showProfileImage;

  factory SpeedDateImage.fromJson(Map<String, dynamic> json) => SpeedDateImage(
    profileImage: _s(json['profile_image']),
    dummyProfileImage: _s(json['dummy_profile_image']),
    showProfileImage: json['show_profile_image']?.toString() != '0',
  );
}

class SpeedDateItem {
  SpeedDateItem({
    required this.raw,
    required this.id,
    required this.userId,
    required this.username,
    required this.profileType,
    required this.age,
    required this.showAge,
    required this.showLocation,
    required this.formattedAddress,
    required this.type,
    required this.selectDate,
    required this.startHour,
    required this.startMinute,
    required this.details,
    required this.images,
  });

  final Map<String, dynamic> raw;
  final String id;
  final String userId;
  final String username;
  final String profileType;
  final String age;
  final bool showAge;
  final bool showLocation;
  final String formattedAddress;
  final String type;
  final String selectDate;
  final String startHour;
  final String startMinute;
  final String details;
  final List<SpeedDateImage> images;

  factory SpeedDateItem.fromJson(Map<String, dynamic> json) {
    final imageList = json['image'] is List ? json['image'] as List : const [];
    return SpeedDateItem(
      raw: json,
      id: _s(json['id']),
      userId: _s(json['user_id'], _s(json['id'])),
      username: _s(json['username']),
      profileType: _s(json['profile_type']),
      age: _s(json['age']),
      showAge: json['show_age']?.toString() != '0',
      showLocation: json['show_location']?.toString() != '0',
      formattedAddress: _s(json['formatted_address'], _s(json['location'])),
      type: _s(json['type']),
      selectDate: _s(json['select_date']),
      startHour: _s(json['start_time_hours']),
      startMinute: _s(json['start_time_minuts']),
      details: _s(json['details']),
      images: imageList
          .whereType<Map>()
          .map((e) => SpeedDateImage.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  String get primaryImage {
    if (images.isEmpty) return '';
    final img = images.first;
    return img.showProfileImage ? img.profileImage : img.dummyProfileImage;
  }

  String get placeType => '${_titleCase(type)} Place';

  String get dateText {
    final dates = _splitDates(
      selectDate,
    ).map(_mediumDate).where((e) => e.isNotEmpty).toList();
    return dates.join(' - ');
  }

  String get timeText {
    if (startHour.isEmpty) return '';
    return '$startHour:$startMinute';
  }

  bool flag(String key) => raw[key]?.toString() == '1';
}

// ── Local Helpers ────────────────────────────────────────────────────────────

String _s(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  final text = value.toString();
  return text.isEmpty ? fallback : text;
}

String _titleCase(String value) {
  if (value.isEmpty) return value;
  return value
      .split(RegExp(r'[_\s-]+'))
      .where((e) => e.isNotEmpty)
      .map((e) => e[0].toUpperCase() + e.substring(1).toLowerCase())
      .join(' ');
}

List<String> _splitDates(String value) {
  if (value.trim().isEmpty) return <String>[];
  return value
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();
}

String _mediumDate(dynamic value) {
  final raw = _s(value);
  if (raw.isEmpty) return '';
  DateTime? date = DateTime.tryParse(raw);
  if (date == null && raw.contains('/')) {
    final parts = raw.split('/');
    if (parts.length >= 3) {
      final m = int.tryParse(parts[0]);
      final d = int.tryParse(parts[1]);
      final y = int.tryParse(parts[2]);
      if (m != null && d != null && y != null) date = DateTime(y, m, d);
    }
  }
  if (date == null) return raw;
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}
