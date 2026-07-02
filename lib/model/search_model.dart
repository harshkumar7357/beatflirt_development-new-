enum FilterSortType { latest, all }
enum ProfileFilterType { couples, females, males, transgenders }

class FilterResult {
  final FilterSortType sortType;
  final Set<ProfileFilterType> profileFilters;
  final String username;
  final String location;

  FilterResult({
    required this.sortType,
    required this.profileFilters,
    required this.username,
    required this.location,
  });
}

class SearchUserModel {
  final String id;
  final String username;
  final String profileType;
  final String genderProfileType;
  final String cityName;
  final String formattedAddress;
  final int totalDistance;
  final String distance;
  final int age;
  final int age2;
  final String primaryImage;
  
  final bool coupleMaleFemaleSwingers;
  final bool coupleFemaleFemaleSwingers;
  final bool coupleMaleMaleSwingers;

  SearchUserModel({
    required this.id,
    required this.username,
    required this.profileType,
    required this.genderProfileType,
    required this.cityName,
    required this.formattedAddress,
    required this.totalDistance,
    required this.distance,
    required this.age,
    required this.age2,
    required this.primaryImage,
    required this.coupleMaleFemaleSwingers,
    required this.coupleFemaleFemaleSwingers,
    required this.coupleMaleMaleSwingers,
  });

  factory SearchUserModel.fromJson(Map<String, dynamic> json) {
    final imageList = json['image'] as List<dynamic>? ?? [];
    String mainImage = '';
    if (imageList.isNotEmpty) {
      mainImage = imageList.first['profile_image']?.toString() ?? '';
    }

    return SearchUserModel(
      id: json['id']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      profileType: json['profile_type']?.toString() ?? '',
      genderProfileType: json['gender_profile_type']?.toString() ?? '',
      cityName: json['city_name']?.toString() ?? '',
      formattedAddress: json['formatted_address']?.toString() ?? '',
      totalDistance: int.tryParse(json['total_distance']?.toString() ?? '') ?? 0,
      distance: json['distance']?.toString() ?? 'km',
      age: int.tryParse(json['age']?.toString() ?? '') ?? 18,
      age2: int.tryParse(json['age2']?.toString() ?? '') ?? 0,
      primaryImage: mainImage,
      coupleMaleFemaleSwingers: json['couple_male_female_swingers']?.toString() == '1',
      coupleFemaleFemaleSwingers: json['couple_female_female_swingers']?.toString() == '1',
      coupleMaleMaleSwingers: json['couple_male_male_swingers']?.toString() == '1',
    );
  }
}
