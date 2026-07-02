class ChocolateFactoryUser {
  final String id;
  final String username;
  final String age;
  final String showAge;
  final String stateOfResidence;
  final String heightFeet;
  final String heightInch;
  final String showHeight;
  final String weight;
  final String showWeight;
  final List<String> preferences;
  final String showPreferences;
  final String selfDescription;
  final List<ChocolateFactoryImage> images;

  const ChocolateFactoryUser({
    required this.id,
    required this.username,
    required this.age,
    required this.showAge,
    required this.stateOfResidence,
    required this.heightFeet,
    required this.heightInch,
    required this.showHeight,
    required this.weight,
    required this.showWeight,
    required this.preferences,
    required this.showPreferences,
    required this.selfDescription,
    required this.images,
  });

  String get profileImage => images.isNotEmpty ? images.first.profileImage : '';

  String get displayHeight => "$heightFeet' $heightInch\"";

  factory ChocolateFactoryUser.fromJson(Map<String, dynamic> j) {
    return ChocolateFactoryUser(
      id: '${j['id'] ?? ''}',
      username: '${j['username'] ?? ''}',
      age: '${j['age'] ?? ''}',
      showAge: '${j['show_age'] ?? '0'}',
      stateOfResidence: '${j['state_of_residence'] ?? ''}',
      heightFeet: '${j['height_feet'] ?? ''}',
      heightInch: '${j['height_inch'] ?? ''}',
      showHeight: '${j['show_height'] ?? '0'}',
      weight: '${j['weight'] ?? ''}',
      showWeight: '${j['show_weight'] ?? '0'}',
      preferences: (j['preferences'] as List<dynamic>?)
              ?.map((e) => '$e')
              .toList() ??
          [],
      showPreferences: '${j['show_preferences'] ?? '0'}',
      selfDescription: '${j['self_description'] ?? ''}',
      images: (j['image'] as List<dynamic>?)
              ?.whereType<Map>()
              .map(
                (e) => ChocolateFactoryImage.fromJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList() ??
          [],
    );
  }
}

class ChocolateFactoryImage {
  final String profileImage;

  const ChocolateFactoryImage({
    required this.profileImage,
  });

  factory ChocolateFactoryImage.fromJson(Map<String, dynamic> j) {
    return ChocolateFactoryImage(
      profileImage: '${j['profile_image'] ?? ''}',
    );
  }
}

class CalendarSlot {
  final String username;
  final String calenderDate;
  final String startTime12Format;
  final String endTime12Format;

  const CalendarSlot({
    required this.username,
    required this.calenderDate,
    required this.startTime12Format,
    required this.endTime12Format,
  });

  String get startTime => startTime12Format;
  String get endTime => endTime12Format;

  factory CalendarSlot.fromJson(Map<String, dynamic> j) {
    return CalendarSlot(
      username: '${j['username'] ?? ''}',
      calenderDate: '${j['calender_date'] ?? ''}',
      startTime12Format: '${j['start_time_12_formate'] ?? ''}',
      endTime12Format: '${j['end_time_12_formate'] ?? ''}',
    );
  }
}

class TermsCondition {
  final String description;

  const TermsCondition({
    required this.description,
  });

  factory TermsCondition.fromJson(Map<String, dynamic> j) {
    return TermsCondition(
      description: '${j['description'] ?? ''}',
    );
  }
}

class ApprovedMedia {
  final String id;
  final String image;
  final String lockImage;
  final String video;
  final String lockVideo;
  final String userId;
  final String title;
  final String price;

  const ApprovedMedia({
    this.id = '',
    this.image = '',
    this.lockImage = '0',
    this.video = '',
    this.lockVideo = '0',
    this.userId = '',
    this.title = '',
    this.price = '',
  });

  factory ApprovedMedia.fromJson(Map<String, dynamic> j) => ApprovedMedia(
        id: '${j['id'] ?? ''}',
        image: '${j['image'] ?? ''}',
        lockImage: '${j['lock_image'] ?? '0'}',
        video: '${j['video'] ?? ''}',
        lockVideo: '${j['lock_video'] ?? '0'}',
        userId: '${j['user_id'] ?? ''}',
        title: '${j['title'] ?? ''}',
        price: '${j['price'] ?? ''}',
      );
}

class CelebrityReview {
  final String username;
  final String message;
  final String starCount;
  final String profileImage;

  const CelebrityReview({
    required this.username,
    required this.message,
    required this.starCount,
    this.profileImage = '',
  });

  factory CelebrityReview.fromJson(Map<String, dynamic> j) => CelebrityReview(
        username: '${j['username'] ?? ''}',
        message: '${j['message'] ?? ''}',
        starCount: '${j['star_count'] ?? '0'}',
        profileImage: (j['image'] is List && (j['image'] as List).isNotEmpty)
            ? '${j['image'][0]['profile_image'] ?? ''}'
            : '',
      );
}
