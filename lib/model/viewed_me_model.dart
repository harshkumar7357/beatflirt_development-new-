class ViewedMeFilter {
  const ViewedMeFilter({
    this.type = 'all',
    this.searchKeyword = '',
    this.locationText = '',
    this.lat = '0',
    this.lng = '0',
    this.city = '0',
    this.profileTypeArray = const <String>[],
  });

  final String type; // latest, all
  final String searchKeyword;
  final String locationText;
  final String lat;
  final String lng;
  final String city;
  final List<String> profileTypeArray; // Couple, Female, Male, Transgender

  ViewedMeFilter copyWith({
    String? type,
    String? searchKeyword,
    String? locationText,
    String? lat,
    String? lng,
    String? city,
    List<String>? profileTypeArray,
  }) {
    return ViewedMeFilter(
      type: type ?? this.type,
      searchKeyword: searchKeyword ?? this.searchKeyword,
      locationText: locationText ?? this.locationText,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      city: city ?? this.city,
      profileTypeArray: profileTypeArray ?? this.profileTypeArray,
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type,
        'search_keyword': searchKeyword,
        'keyword': searchKeyword,
        'lat': lat,
        'lng': lng,
        'city': city,
        'profileTypeArray': profileTypeArray,
      };
}

class ViewedMeUserImage {
  ViewedMeUserImage({required this.profileImage});
  final String profileImage;

  factory ViewedMeUserImage.fromJson(Map<String, dynamic> json) => ViewedMeUserImage(
        profileImage: (json['profile_image'] ?? '').toString(),
      );
}

class ViewedMeUserVideo {
  ViewedMeUserVideo({required this.video});
  final String video;

  factory ViewedMeUserVideo.fromJson(Map<String, dynamic> json) => ViewedMeUserVideo(
        video: (json['video'] ?? '').toString(),
      );
}

class ViewedMeUser {
  ViewedMeUser({
    required this.raw,
    required this.id,
    required this.username,
    required this.email,
    required this.profileType,
    required this.genderProfileType,
    required this.age,
    required this.age2,
    required this.formattedAddress,
    required this.totalDistance,
    required this.distance,
    required this.lastLogin,
    required this.likesCount,
    required this.friendsCount,
    required this.validationCount,
    required this.images,
    required this.videos,
  });

  final Map<String, dynamic> raw;
  final String id;
  final String username;
  final String email;
  final String profileType;
  final String genderProfileType;
  final String age;
  final String age2;
  final String formattedAddress;
  final String totalDistance;
  final String distance;
  final String lastLogin;
  final int likesCount;
  final int friendsCount;
  final int validationCount;
  final List<ViewedMeUserImage> images;
  final List<ViewedMeUserVideo> videos;

  factory ViewedMeUser.fromJson(Map<String, dynamic> json) {
    final imageList = json['image'] is List ? json['image'] as List : const [];
    final videoList = json['video'] is List ? json['video'] as List : const [];
    return ViewedMeUser(
      raw: json,
      id: (json['id'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      profileType: (json['profile_type'] ?? '').toString(),
      genderProfileType: (json['gender_profile_type'] ?? '').toString(),
      age: (json['age'] ?? '21').toString(),
      age2: (json['age2'] ?? '').toString(),
      formattedAddress: (json['formatted_address'] ?? '').toString(),
      totalDistance: (json['total_distance'] ?? '').toString(),
      distance: (json['distance'] ?? '').toString(),
      lastLogin: (json['last_login'] ?? '').toString(),
      likesCount: json['likes_count'] is int ? json['likes_count'] : int.tryParse(json['likes_count']?.toString() ?? '') ?? 0,
      friendsCount: json['friends_count'] is int ? json['friends_count'] : int.tryParse(json['friends_count']?.toString() ?? '') ?? 0,
      validationCount: json['validation_count'] is int ? json['validation_count'] : int.tryParse(json['validation_count']?.toString() ?? '') ?? 0,
      images: imageList
          .whereType<Map>()
          .map((e) => ViewedMeUserImage.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      videos: videoList
          .whereType<Map>()
          .map((e) => ViewedMeUserVideo.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  String get primaryImage => images.isNotEmpty ? images.first.profileImage : '';

  bool flag(String key) => raw[key]?.toString() == '1';
}
