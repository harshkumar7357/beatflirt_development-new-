class SingleUserProfile {
  SingleUserProfile(this.raw);

  final Map<String, dynamic> raw;

  String get id => _s(raw['id']);
  String get username => _s(raw['username']);
  String get genderProfileType => _s(raw['gender_profile_type'], 'Couple');
  String get address => _s(raw['address']);
  String get address1 => _s(raw['address_1']);
  String get distanceUnit => _s(raw['distance'], 'Km');
  String get text => _s(raw['text']);
  String get comment => _s(raw['comment']);

  String get firstAge => _s(raw['person1_age'], _s(raw['age'], '0'));
  String get secondAge => _s(raw['person2_age'], _s(raw['age2']));

  String get displayAgeLine {
    if (secondAge.isNotEmpty) return '$firstAge | $secondAge Years';
    return '$firstAge Years';
  }

  String value(String key, [String fallback = 'Im not comfortable sharing that']) => _s(raw[key], fallback);
  String valueWithType(String key, String typeKey) {
    final base = value(key);
    final unit = _s(raw[typeKey]);
    return unit.isEmpty || base == 'Im not comfortable sharing that' ? base : '$base $unit';
  }

  bool flag(String key) => raw[key]?.toString() == '1';
}

class ProfileImage {
  ProfileImage(this.raw);
  final Map<String, dynamic> raw;
  String get profileImage => _s(raw['profile_image']);
}

class ProfileAlbum {
  ProfileAlbum(this.raw);
  final Map<String, dynamic> raw;
  String get id => _s(raw['id']);
  String get name => _s(raw['album_name']);
  String get image => _s(raw['image']);
}

class AlbumMedia {
  AlbumMedia(this.raw);
  final Map<String, dynamic> raw;
  bool get isImage => raw['image_status']?.toString() == '1';
  bool get isVideo => raw['video_status']?.toString() == '1';
  String get image => _s(raw['image']);
  String get video => _s(raw['video']);
}

class ProfileVideo {
  ProfileVideo(this.raw);
  final Map<String, dynamic> raw;
  String get profileVideo => _s(raw['profile_video']);
}

class ProfileInteractionState {
  const ProfileInteractionState({
    this.friendCount = 0,
    this.friendStatus = '',
    this.likeCount = 0,
    this.likeStatus = '',
    this.validateCount = 0,
    this.validateStatus = '',
    this.rememberCount = 0,
    this.rememberStatus = '',
    this.notesCount = 0,
    this.notesStatus = '',
  });

  final int friendCount;
  final String friendStatus;
  final int likeCount;
  final String likeStatus;
  final int validateCount;
  final String validateStatus;
  final int rememberCount;
  final String rememberStatus;
  final int notesCount;
  final String notesStatus;
}

// ── Local Helpers ────────────────────────────────────────────────────────────

String _s(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  final text = value.toString();
  return text.isEmpty ? fallback : text;
}
