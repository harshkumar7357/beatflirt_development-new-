import 'dart:io';
import 'package:flutter/foundation.dart';

class ProfileOption {
  final String id;
  final String value;
  final String label;

  const ProfileOption({
    required this.id,
    required this.value,
    required this.label,
  });

  Map<String, dynamic> toJson() {
    return {'id': id, 'value': value, 'label': label};
  }
}

class ProfileOptions {
  static const String notComfortableValue = 'Im not comfortable sharing that';
  static const String notComfortableLabel = "I'm not comfortable sharing that.";

  static const ProfileOption notComfortable = ProfileOption(
    id: 'not_comfortable',
    value: notComfortableValue,
    label: notComfortableLabel,
  );

  static const List<ProfileOption> tattoos = [
    notComfortable,
    ProfileOption(id: 'none', value: 'None', label: 'None'),
    ProfileOption(id: 'one', value: 'One', label: 'One'),
    ProfileOption(id: 'a_few', value: 'A Few', label: 'A Few'),
    ProfileOption(id: 'inked', value: 'Inked', label: 'Inked'),
    ProfileOption(id: 'everywhere', value: 'Everywhere', label: 'Everywhere'),
  ];

  static const List<ProfileOption> heightTypes = [
    ProfileOption(id: 'ft', value: 'FT', label: 'FT'),
    ProfileOption(id: 'cm', value: 'CM', label: 'CM'),
  ];

  static const List<ProfileOption> weightTypes = [
    ProfileOption(id: 'lbs', value: 'LBS', label: 'LBS(Pounds)'),
    ProfileOption(id: 'kg', value: 'KG', label: 'Kilogram'),
  ];

  static const List<ProfileOption> bodyTypes = [
    notComfortable,
    ProfileOption(id: 'athletic', value: 'Athletic', label: 'Athletic'),
    ProfileOption(id: 'average', value: 'Average', label: 'Average'),
    ProfileOption(id: 'bbw', value: 'BBW', label: 'BBW'),
    ProfileOption(id: 'curvy', value: 'Curvy', label: 'Curvy'),
    ProfileOption(id: 'huggable_and_heavy', value: 'Huggable and Heavy', label: 'Huggable and Heavy'),
    ProfileOption(id: 'muscular', value: 'Muscular', label: 'Muscular'),
    ProfileOption(id: 'more_of_me_to_love', value: 'More of me to love', label: 'More of me to love'),
    ProfileOption(id: 'nicely_shaped', value: 'Nicely Shaped', label: 'Nicely Shaped'),
    ProfileOption(id: 'slim', value: 'Slim', label: 'Slim'),
  ];

  static const List<ProfileOption> smoking = [
    notComfortable,
    ProfileOption(id: 'yes', value: 'Yes', label: 'Yes'),
    ProfileOption(id: 'no', value: 'No', label: 'No'),
    ProfileOption(id: 'occasionally', value: 'Occasionally', label: 'Occasionally'),
  ];

  static const List<ProfileOption> drinking = [
    notComfortable,
    ProfileOption(id: 'yes', value: 'Yes', label: 'Yes'),
    ProfileOption(id: 'no', value: 'No', label: 'No'),
    ProfileOption(id: 'occasionally', value: 'Occasionally', label: 'Occasionally'),
  ];

  static const List<ProfileOption> ethnicBackgrounds = [
    notComfortable,
    ProfileOption(id: 'other', value: 'Other', label: 'Other'),
    ProfileOption(id: 'american', value: 'American', label: 'American'),
    ProfileOption(id: 'argentine_argentinian', value: 'Argentine/Argentinian', label: 'Argentine/Argentinian'),
    ProfileOption(id: 'australian', value: 'Australian', label: 'Australian'),
    ProfileOption(id: 'black_african_american', value: 'Black/African - American', label: 'Black/African - American'),
    ProfileOption(id: 'brazilian', value: 'Brazilian', label: 'Brazilian'),
    ProfileOption(id: 'british', value: 'British', label: 'British'),
    ProfileOption(id: 'canadian', value: 'Canadian', label: 'Canadian'),
    ProfileOption(id: 'chilean', value: 'Chilean', label: 'Chilean'),
    ProfileOption(id: 'chinese', value: 'Chinese', label: 'Chinese'),
    ProfileOption(id: 'egyptian', value: 'Egyptian', label: 'Egyptian'),
    ProfileOption(id: 'filipino', value: 'Filipino', label: 'Filipino'),
    ProfileOption(id: 'fijian', value: 'Fijian', label: 'Fijian'),
    ProfileOption(id: 'french', value: 'French', label: 'French'),
    ProfileOption(id: 'german', value: 'German', label: 'German'),
    ProfileOption(id: 'indian', value: 'Indian', label: 'Indian'),
    ProfileOption(id: 'iranian', value: 'Iranian', label: 'Iranian'),
    ProfileOption(id: 'iraqi', value: 'Iraqi', label: 'Iraqi'),
    ProfileOption(id: 'italian', value: 'Italian', label: 'Italian'),
    ProfileOption(id: 'japanese', value: 'Japanese', label: 'Japanese'),
    ProfileOption(id: 'kenyan', value: 'Kenyan', label: 'Kenyan'),
    ProfileOption(id: 'mexican', value: 'Mexican', label: 'Mexican'),
    ProfileOption(id: 'new_zealander_kiwi', value: 'New Zealander/Kiwi', label: 'New Zealander/Kiwi'),
    ProfileOption(id: 'nigerian', value: 'Nigerian', label: 'Nigerian'),
    ProfileOption(id: 'pakistani', value: 'Pakistani', label: 'Pakistani'),
    ProfileOption(id: 'peruvian', value: 'Peruvian', label: 'Peruvian'),
    ProfileOption(id: 'russian', value: 'Russian', label: 'Russian'),
    ProfileOption(id: 'saudi', value: 'Saudi', label: 'Saudi'),
    ProfileOption(id: 'south_african', value: 'South African', label: 'South African'),
    ProfileOption(id: 'spanish', value: 'Spanish', label: 'Spanish'),
    ProfileOption(id: 'sri_lankan', value: 'Sri Lankan', label: 'Sri Lankan'),
    ProfileOption(id: 'thai', value: 'Thai', label: 'Thai'),
    ProfileOption(id: 'turkish', value: 'Turkish', label: 'Turkish'),
  ];

  static const List<ProfileOption> importanceLevels = [
    notComfortable,
    ProfileOption(id: 'no', value: 'No', label: 'No'),
    ProfileOption(id: 'low_importance', value: 'Low Importance', label: 'Low Importance'),
    ProfileOption(id: 'medium_importance', value: 'Medium Importance', label: 'Medium Importance'),
    ProfileOption(id: 'very_important', value: 'Very Important', label: 'Very Important'),
  ];

  static const List<ProfileOption> sexualities = [
    notComfortable,
    ProfileOption(id: 'bi_curious', value: 'Bi-curious', label: 'Bi-curious'),
    ProfileOption(id: 'bi_sexual', value: 'Bi-sexual', label: 'Bi-sexual'),
    ProfileOption(id: 'gay', value: 'Gay', label: 'Gay'),
    ProfileOption(id: 'lesbian', value: 'Lesbian', label: 'Lesbian'),
    ProfileOption(id: 'pansexual', value: 'Pansexual', label: 'Pansexual'),
    ProfileOption(id: 'polymorous', value: 'Polymorous', label: 'Polymorous'),
    ProfileOption(id: 'straight', value: 'Straight', label: 'Straight'),
    ProfileOption(id: 'transsexual', value: 'Transsexual', label: 'Transsexual'),
  ];

  static const List<ProfileOption> relationshipOrientations = [
    notComfortable,
    ProfileOption(id: 'monogamous', value: 'Monogamous', label: 'Monogamous'),
    ProfileOption(id: 'open_minded', value: 'Open-Minded', label: 'Open-Minded'),
    ProfileOption(id: 'swinger', value: 'Swinger', label: 'Swinger'),
    ProfileOption(id: 'polyamorous', value: 'Polyamorous', label: 'Polyamorous'),
  ];

  static const List<ProfileOption> circumcised = [
    notComfortable,
    ProfileOption(id: 'no', value: 'No', label: 'No'),
    ProfileOption(id: 'yes', value: 'Yes', label: 'Yes'),
  ];

  static const List<ProfileOption> piercings = [
    notComfortable,
    ProfileOption(id: 'yes', value: 'Yes', label: 'Yes'),
    ProfileOption(id: 'no', value: 'No', label: 'No'),
  ];

  static const List<ProfileOption> bodyHair = [
    notComfortable,
    ProfileOption(id: 'bikini', value: 'Bikini', label: 'Bikini'),
    ProfileOption(id: 'arm_chest', value: 'Arm, Chest', label: 'Arm, Chest'),
    ProfileOption(id: 'trimmed', value: 'Trimmed', label: 'Trimmed'),
    ProfileOption(id: 'natural', value: 'Natural', label: 'Natural'),
  ];

  static const Map<String, List<ProfileOption>> groups = {
    'tattoos': tattoos,
    'height_types': heightTypes,
    'weight_types': weightTypes,
    'body_types': bodyTypes,
    'smoking': smoking,
    'drinking': drinking,
    'ethnic_backgrounds': ethnicBackgrounds,
    'importance_levels': importanceLevels,
    'sexualities': sexualities,
    'relationship_orientations': relationshipOrientations,
    'circumcised': circumcised,
    'piercings': piercings,
    'body_hair': bodyHair,
  };
}

class ProfileFieldOptions {
  static const Map<String, String> fieldGroupMap = {
    'bodyType': 'body_types',
    'ethnic': 'ethnic_backgrounds',
    'sexuality': 'sexualities',
    'orientation': 'relationship_orientations',
    'tattoos': 'tattoos',
    'piercings': 'piercings',
    'smoking': 'smoking',
    'drinking': 'drinking',
    'bodyHair': 'body_hair',
    'looks': 'importance_levels',
    'intelligence': 'importance_levels',
    'circumcised': 'circumcised',
    'person1_tattoos': 'tattoos',
    'person2_tattoos': 'tattoos',
    'person1_height_type': 'height_types',
    'person2_height_type': 'height_types',
    'person1_weight_type': 'weight_types',
    'person2_weight_type': 'weight_types',
    'person1_body_type': 'body_types',
    'person2_body_type': 'body_types',
    'person1_smoking': 'smoking',
    'person2_smoking': 'smoking',
    'person1_drinking': 'drinking',
    'person2_drinking': 'drinking',
    'person1_ethnic_background': 'ethnic_backgrounds',
    'person2_ethnic_background': 'ethnic_backgrounds',
    'person1_looks_important': 'importance_levels',
    'person2_looks_important': 'importance_levels',
    'person1_intelligence_importance': 'importance_levels',
    'person2_intelligence_importance': 'importance_levels',
    'person1_sexuality': 'sexualities',
    'person2_sexuality': 'sexualities',
    'person1_relationship_orientation': 'relationship_orientations',
    'person2_relationship_orientation': 'relationship_orientations',
    'person1_circumcised': 'circumcised',
    'person2_circumcised': 'circumcised',
    'person1_piercings': 'piercings',
    'person2_piercings': 'piercings',
  };

  static List<ProfileOption> getOptionsForField(String fieldName) {
    final groupKey = fieldGroupMap[fieldName];
    if (groupKey == null) return [];
    return ProfileOptions.groups[groupKey] ?? [];
  }
}

class ProfileEditState {
  final bool isProfileDetailsTab;
  final Map<String, bool> swingersOptions;
  final Map<String, bool> hookupOptions;
  final bool isSwingersExpanded;
  final bool isHookupExpanded;
  final String aboutMe;
  final String lookingFor;
  final Map<String, String> partner1;
  final Map<String, String> partner2;
  final List<String> partner1Languages;
  final List<String> partner2Languages;
  final bool isLoading;
  final Map<String, dynamic>? linkedPartner;
  final String? loadError;
  final String profileType; // "single" or "couple"
  final String person1Name;
  final String person2Name;
  final String userId;
  final String username;

  const ProfileEditState({
    this.isProfileDetailsTab = false,
    required this.swingersOptions,
    required this.hookupOptions,
    this.isSwingersExpanded = true,
    this.isHookupExpanded = true,
    this.aboutMe = '',
    this.lookingFor = '',
    required this.partner1,
    required this.partner2,
    required this.partner1Languages,
    required this.partner2Languages,
    this.isLoading = false,
    this.linkedPartner,
    this.loadError,
    this.profileType = 'single',
    this.person1Name = '',
    this.person2Name = '',
    this.userId = '',
    this.username = '',
  });

  ProfileEditState copyWith({
    bool? isProfileDetailsTab,
    Map<String, bool>? swingersOptions,
    Map<String, bool>? hookupOptions,
    bool? isSwingersExpanded,
    bool? isHookupExpanded,
    String? aboutMe,
    String? lookingFor,
    Map<String, String>? partner1,
    Map<String, String>? partner2,
    List<String>? partner1Languages,
    List<String>? partner2Languages,
    bool? isLoading,
    Map<String, dynamic>? linkedPartner,
    String? loadError,
    String? profileType,
    String? person1Name,
    String? person2Name,
    String? userId,
    String? username,
  }) {
    return ProfileEditState(
      isProfileDetailsTab: isProfileDetailsTab ?? this.isProfileDetailsTab,
      swingersOptions: swingersOptions ?? this.swingersOptions,
      hookupOptions: hookupOptions ?? this.hookupOptions,
      isSwingersExpanded: isSwingersExpanded ?? this.isSwingersExpanded,
      isHookupExpanded: isHookupExpanded ?? this.isHookupExpanded,
      aboutMe: aboutMe ?? this.aboutMe,
      lookingFor: lookingFor ?? this.lookingFor,
      partner1: partner1 ?? this.partner1,
      partner2: partner2 ?? this.partner2,
      partner1Languages: partner1Languages ?? this.partner1Languages,
      partner2Languages: partner2Languages ?? this.partner2Languages,
      isLoading: isLoading ?? this.isLoading,
      linkedPartner: linkedPartner ?? this.linkedPartner,
      loadError: loadError,
      profileType: profileType ?? this.profileType,
      person1Name: person1Name ?? this.person1Name,
      person2Name: person2Name ?? this.person2Name,
      userId: userId ?? this.userId,
      username: username ?? this.username,
    );
  }
}

class ViewSingleProfileData {
  final String id;
  final String username;
  final String email;
  final String profileType;
  final String genderProfileType;
  final String singleProfileGenderFrom;
  final String coupleProfileGenderFrom;
  final String coupleProfileGenderTo;
  final String singleFullName;
  final String coupleFullNameFrom;
  final String coupleFullNameTo;
  final String created;
  final String lastPayment;
  final String expireDate;
  final String lat;
  final String lng;
  final String city;
  final String placeId;
  final String mapUrl;
  final String address;
  final String? lat1;
  final String? lng1;
  final String? city1;
  final String? placeId1;
  final String? mapUrl1;
  final String? address1;
  final String? distance;
  final String person1Name;
  final String person2Name;
  final String coupleMaleFemaleSwingers;
  final String coupleMaleFemaleHookupMeetup;
  final String coupleFemaleFemaleSwingers;
  final String coupleFemaleFemaleHookupMeetup;
  final String coupleMaleMaleSwingers;
  final String coupleMaleMaleHookupMeetup;
  final String coupleMaleSwingers;
  final String coupleMaleHookupMeetup;
  final String coupleFemaleSwingers;
  final String coupleFemaleHookupMeetup;
  final String coupleTransgenderSwingers;
  final String coupleTransgenderHookupMeetup;
  final String? text;
  final String? comment;
  final String person1Dob;
  final int age;
  final String? person1BodyHair;
  final String? height1Type;
  final String? weight1Type;
  final String? person1Height;
  final String? person1Weight;
  final String? person1BodyType;
  final String? person1EthnicBackground;
  final String? person1Piercings;
  final String? person1Tattoos;
  final String? person1LanguageSpoken;
  final String? person1Circumcised;
  final String? person1Smoking;
  final String? person1Drinking;
  final String? person1IntelligenceImportance;
  final String? person1Sexuality;
  final String? person1RelationshipOrientation;
  final String? person1LooksImportant;
  final String person2Dob;
  final int age2;
  final String? person2BodyHair;
  final String? height2Type;
  final String? weight2Type;
  final String? person2Height;
  final String? person2Weight;
  final String? person2BodyType;
  final String? person2EthnicBackground;
  final String? person2Piercings;
  final String? person2Tattoos;
  final String? person2LanguageSpoken;
  final String? person2Circumcised;
  final String? person2Smoking;
  final String? person2Drinking;
  final String? person2IntelligenceImportance;
  final String? person2Sexuality;
  final String? person2RelationshipOrientation;
  final String? person2LooksImportant;

  ViewSingleProfileData({
    required this.id,
    required this.username,
    required this.email,
    required this.profileType,
    required this.genderProfileType,
    required this.singleProfileGenderFrom,
    required this.coupleProfileGenderFrom,
    required this.coupleProfileGenderTo,
    required this.singleFullName,
    required this.coupleFullNameFrom,
    required this.coupleFullNameTo,
    required this.created,
    required this.lastPayment,
    required this.expireDate,
    required this.lat,
    required this.lng,
    required this.city,
    required this.placeId,
    required this.mapUrl,
    required this.address,
    this.lat1,
    this.lng1,
    this.city1,
    this.placeId1,
    this.mapUrl1,
    this.address1,
    this.distance,
    required this.person1Name,
    required this.person2Name,
    required this.coupleMaleFemaleSwingers,
    required this.coupleMaleFemaleHookupMeetup,
    required this.coupleFemaleFemaleSwingers,
    required this.coupleFemaleFemaleHookupMeetup,
    required this.coupleMaleMaleSwingers,
    required this.coupleMaleMaleHookupMeetup,
    required this.coupleMaleSwingers,
    required this.coupleMaleHookupMeetup,
    required this.coupleFemaleSwingers,
    required this.coupleFemaleHookupMeetup,
    required this.coupleTransgenderSwingers,
    required this.coupleTransgenderHookupMeetup,
    this.text,
    this.comment,
    required this.person1Dob,
    required this.age,
    this.person1BodyHair,
    this.height1Type,
    this.weight1Type,
    this.person1Height,
    this.person1Weight,
    this.person1BodyType,
    this.person1EthnicBackground,
    this.person1Piercings,
    this.person1Tattoos,
    this.person1LanguageSpoken,
    this.person1Circumcised,
    this.person1Smoking,
    this.person1Drinking,
    this.person1IntelligenceImportance,
    this.person1Sexuality,
    this.person1RelationshipOrientation,
    this.person1LooksImportant,
    required this.person2Dob,
    required this.age2,
    this.person2BodyHair,
    this.height2Type,
    this.weight2Type,
    this.person2Height,
    this.person2Weight,
    this.person2BodyType,
    this.person2EthnicBackground,
    this.person2Piercings,
    this.person2Tattoos,
    this.person2LanguageSpoken,
    this.person2Circumcised,
    this.person2Smoking,
    this.person2Drinking,
    this.person2IntelligenceImportance,
    this.person2Sexuality,
    this.person2RelationshipOrientation,
    this.person2LooksImportant,
  });

  ViewSingleProfileData copyWith({
    String? id,
    String? username,
    String? email,
    String? profileType,
    String? genderProfileType,
    String? singleProfileGenderFrom,
    String? coupleProfileGenderFrom,
    String? coupleProfileGenderTo,
    String? singleFullName,
    String? coupleFullNameFrom,
    String? coupleFullNameTo,
    String? created,
    String? lastPayment,
    String? expireDate,
    String? lat,
    String? lng,
    String? city,
    String? placeId,
    String? mapUrl,
    String? address,
    String? lat1,
    String? lng1,
    String? city1,
    String? placeId1,
    String? mapUrl1,
    String? address1,
    String? distance,
    String? person1Name,
    String? person2Name,
    String? coupleMaleFemaleSwingers,
    String? coupleMaleFemaleHookupMeetup,
    String? coupleFemaleFemaleSwingers,
    String? coupleFemaleFemaleHookupMeetup,
    String? coupleMaleMaleSwingers,
    String? coupleMaleMaleHookupMeetup,
    String? coupleMaleSwingers,
    String? coupleMaleHookupMeetup,
    String? coupleFemaleSwingers,
    String? coupleFemaleHookupMeetup,
    String? coupleTransgenderSwingers,
    String? coupleTransgenderHookupMeetup,
    String? text,
    String? comment,
    String? person1Dob,
    int? age,
    String? person1BodyHair,
    String? height1Type,
    String? weight1Type,
    String? person1Height,
    String? person1Weight,
    String? person1BodyType,
    String? person1EthnicBackground,
    String? person1Piercings,
    String? person1Tattoos,
    String? person1LanguageSpoken,
    String? person1Circumcised,
    String? person1Smoking,
    String? person1Drinking,
    String? person1IntelligenceImportance,
    String? person1Sexuality,
    String? person1RelationshipOrientation,
    String? person1LooksImportant,
    String? person2Dob,
    int? age2,
    String? person2BodyHair,
    String? height2Type,
    String? weight2Type,
    String? person2Height,
    String? person2Weight,
    String? person2BodyType,
    String? person2EthnicBackground,
    String? person2Piercings,
    String? person2Tattoos,
    String? person2LanguageSpoken,
    String? person2Circumcised,
    String? person2Smoking,
    String? person2Drinking,
    String? person2IntelligenceImportance,
    String? person2Sexuality,
    String? person2RelationshipOrientation,
    String? person2LooksImportant,
  }) {
    return ViewSingleProfileData(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      profileType: profileType ?? this.profileType,
      genderProfileType: genderProfileType ?? this.genderProfileType,
      singleProfileGenderFrom: singleProfileGenderFrom ?? this.singleProfileGenderFrom,
      coupleProfileGenderFrom: coupleProfileGenderFrom ?? this.coupleProfileGenderFrom,
      coupleProfileGenderTo: coupleProfileGenderTo ?? this.coupleProfileGenderTo,
      singleFullName: singleFullName ?? this.singleFullName,
      coupleFullNameFrom: coupleFullNameFrom ?? this.coupleFullNameFrom,
      coupleFullNameTo: coupleFullNameTo ?? this.coupleFullNameTo,
      created: created ?? this.created,
      lastPayment: lastPayment ?? this.lastPayment,
      expireDate: expireDate ?? this.expireDate,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      city: city ?? this.city,
      placeId: placeId ?? this.placeId,
      mapUrl: mapUrl ?? this.mapUrl,
      address: address ?? this.address,
      lat1: lat1 ?? this.lat1,
      lng1: lng1 ?? this.lng1,
      city1: city1 ?? this.city1,
      placeId1: placeId1 ?? this.placeId1,
      mapUrl1: mapUrl1 ?? this.mapUrl1,
      address1: address1 ?? this.address1,
      distance: distance ?? this.distance,
      person1Name: person1Name ?? this.person1Name,
      person2Name: person2Name ?? this.person2Name,
      coupleMaleFemaleSwingers: coupleMaleFemaleSwingers ?? this.coupleMaleFemaleSwingers,
      coupleMaleFemaleHookupMeetup: coupleMaleFemaleHookupMeetup ?? this.coupleMaleFemaleHookupMeetup,
      coupleFemaleFemaleSwingers: coupleFemaleFemaleSwingers ?? this.coupleFemaleFemaleSwingers,
      coupleFemaleFemaleHookupMeetup: coupleFemaleFemaleHookupMeetup ?? this.coupleFemaleFemaleHookupMeetup,
      coupleMaleMaleSwingers: coupleMaleMaleSwingers ?? this.coupleMaleMaleSwingers,
      coupleMaleMaleHookupMeetup: coupleMaleMaleHookupMeetup ?? this.coupleMaleMaleHookupMeetup,
      coupleMaleSwingers: coupleMaleSwingers ?? this.coupleMaleSwingers,
      coupleMaleHookupMeetup: coupleMaleHookupMeetup ?? this.coupleMaleHookupMeetup,
      coupleFemaleSwingers: coupleFemaleSwingers ?? this.coupleFemaleSwingers,
      coupleFemaleHookupMeetup: coupleFemaleHookupMeetup ?? this.coupleFemaleHookupMeetup,
      coupleTransgenderSwingers: coupleTransgenderSwingers ?? this.coupleTransgenderSwingers,
      coupleTransgenderHookupMeetup: coupleTransgenderHookupMeetup ?? this.coupleTransgenderHookupMeetup,
      text: text ?? this.text,
      comment: comment ?? this.comment,
      person1Dob: person1Dob ?? this.person1Dob,
      age: age ?? this.age,
      person1BodyHair: person1BodyHair ?? this.person1BodyHair,
      height1Type: height1Type ?? this.height1Type,
      weight1Type: weight1Type ?? this.weight1Type,
      person1Height: person1Height ?? this.person1Height,
      person1Weight: person1Weight ?? this.person1Weight,
      person1BodyType: person1BodyType ?? this.person1BodyType,
      person1EthnicBackground: person1EthnicBackground ?? this.person1EthnicBackground,
      person1Piercings: person1Piercings ?? this.person1Piercings,
      person1Tattoos: person1Tattoos ?? this.person1Tattoos,
      person1LanguageSpoken: person1LanguageSpoken ?? this.person1LanguageSpoken,
      person1Circumcised: person1Circumcised ?? this.person1Circumcised,
      person1Smoking: person1Smoking ?? this.person1Smoking,
      person1Drinking: person1Drinking ?? this.person1Drinking,
      person1IntelligenceImportance: person1IntelligenceImportance ?? this.person1IntelligenceImportance,
      person1Sexuality: person1Sexuality ?? this.person1Sexuality,
      person1RelationshipOrientation: person1RelationshipOrientation ?? this.person1RelationshipOrientation,
      person1LooksImportant: person1LooksImportant ?? this.person1LooksImportant,
      person2Dob: person2Dob ?? this.person2Dob,
      age2: age2 ?? this.age2,
      person2BodyHair: person2BodyHair ?? this.person2BodyHair,
      height2Type: height2Type ?? this.height2Type,
      weight2Type: weight2Type ?? this.weight2Type,
      person2Height: person2Height ?? this.person2Height,
      person2Weight: person2Weight ?? this.person2Weight,
      person2BodyType: person2BodyType ?? this.person2BodyType,
      person2EthnicBackground: person2EthnicBackground ?? this.person2EthnicBackground,
      person2Piercings: person2Piercings ?? this.person2Piercings,
      person2Tattoos: person2Tattoos ?? this.person2Tattoos,
      person2LanguageSpoken: person2LanguageSpoken ?? this.person2LanguageSpoken,
      person2Circumcised: person2Circumcised ?? this.person2Circumcised,
      person2Smoking: person2Smoking ?? this.person2Smoking,
      person2Drinking: person2Drinking ?? this.person2Drinking,
      person2IntelligenceImportance: person2IntelligenceImportance ?? this.person2IntelligenceImportance,
      person2Sexuality: person2Sexuality ?? this.person2Sexuality,
      person2RelationshipOrientation: person2RelationshipOrientation ?? this.person2RelationshipOrientation,
      person2LooksImportant: person2LooksImportant ?? this.person2LooksImportant,
    );
  }

  factory ViewSingleProfileData.fromJson(Map<String, dynamic> json) {
    return ViewSingleProfileData(
      id: json['id'] ?? '',
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      profileType: json['profile_type'] ?? '',
      genderProfileType: json['gender_profile_type'] ?? '',
      singleProfileGenderFrom: json['single_profile_gender_from'] ?? '',
      coupleProfileGenderFrom: json['couple_profile_gender_from'] ?? '',
      coupleProfileGenderTo: json['couple_profile_gender_to'] ?? '',
      singleFullName: json['single_full_name'] ?? '',
      coupleFullNameFrom: json['couple_full_name_from'] ?? '',
      coupleFullNameTo: json['couple_full_name_to'] ?? '',
      created: json['created'] ?? '',
      lastPayment: json['last_payment'] ?? '',
      expireDate: json['expire_date'] ?? '',
      lat: json['lat'] ?? '',
      lng: json['lng'] ?? '',
      city: json['city'] ?? '',
      placeId: json['place_id'] ?? '',
      mapUrl: json['map_url'] ?? '',
      address: json['address'] ?? '',
      lat1: json['lat_1'],
      lng1: json['lng_1'],
      city1: json['city_1'],
      placeId1: json['place_id_1'],
      mapUrl1: json['map_url_1'],
      address1: json['address_1'],
      distance: json['distance'],
      person1Name: (json['person1_name'] != null && json['person1_name'].toString().trim().isNotEmpty) ? json['person1_name'].toString() : 'Person 1',
      person2Name: (json['person2_name'] != null && json['person2_name'].toString().trim().isNotEmpty) ? json['person2_name'].toString() : 'Person 2',
      coupleMaleFemaleSwingers: json['couple_male_female_swingers'] ?? '0',
      coupleMaleFemaleHookupMeetup: json['couple_male_female_hookup_meetup'] ?? '0',
      coupleFemaleFemaleSwingers: json['couple_female_female_swingers'] ?? '0',
      coupleFemaleFemaleHookupMeetup: json['couple_female_female_hookup_meetup'] ?? '0',
      coupleMaleMaleSwingers: json['couple_male_male_swingers'] ?? '0',
      coupleMaleMaleHookupMeetup: json['couple_male_male_hookup_meetup'] ?? '0',
      coupleMaleSwingers: json['couple_male_swingers'] ?? '0',
      coupleMaleHookupMeetup: json['couple_male_hookup_meetup'] ?? '0',
      coupleFemaleSwingers: json['couple_female_swingers'] ?? '0',
      coupleFemaleHookupMeetup: json['couple_female_hookup_meetup'] ?? '0',
      coupleTransgenderSwingers: json['couple_transgender_swingers'] ?? '0',
      coupleTransgenderHookupMeetup: json['couple_transgender_hookup_meetup'] ?? '0',
      text: json['text'],
      comment: json['comment'],
      person1Dob: json['person1_dob'] ?? '',
      age: json['age'] ?? 0,
      person1BodyHair: json['person1_body_hair'],
      height1Type: json['height1_type'],
      weight1Type: json['weight1_type'],
      person1Height: json['person1_height'],
      person1Weight: json['person1_weight'],
      person1BodyType: json['person1_body_type'],
      person1EthnicBackground: json['person1_ethnic_background'],
      person1Piercings: json['person1_piercings'],
      person1Tattoos: json['person1_tattoos'],
      person1LanguageSpoken: json['person1_language_spoken'],
      person1Circumcised: json['person1_circumcised'],
      person1Smoking: json['person1_smoking'],
      person1Drinking: json['person1_drinking'],
      person1IntelligenceImportance: json['person1_intelligence_importance'],
      person1Sexuality: json['person1_sexuality'],
      person1RelationshipOrientation: json['person1_relationship_orientation'],
      person1LooksImportant: json['person1_looks_important'],
      person2Dob: json['person2_dob'] ?? '',
      age2: json['age2'] ?? 0,
      person2BodyHair: json['person2_body_hair'],
      height2Type: json['height2_type'],
      weight2Type: json['weight2_type'],
      person2Height: json['person2_height'],
      person2Weight: json['person2_weight'],
      person2BodyType: json['person2_body_type'],
      person2EthnicBackground: json['person2_ethnic_background'],
      person2Piercings: json['person2_piercings'],
      person2Tattoos: json['person2_tattoos'],
      person2LanguageSpoken: json['person2_language_spoken'],
      person2Circumcised: json['person2_circumcised'],
      person2Smoking: json['person2_smoking'],
      person2Drinking: json['person2_drinking'],
      person2IntelligenceImportance: json['person2_intelligence_importance'],
      person2Sexuality: json['person2_sexuality'],
      person2RelationshipOrientation: json['person2_relationship_orientation'],
      person2LooksImportant: json['person2_looks_important'],
    );
  }
}

class ViewSingleProfileState {
  final bool isLoading;
  final bool isError;
  final String errorMessage;
  final ViewSingleProfileData? data;
  final String? profileImage;

  ViewSingleProfileState({
    this.isLoading = false,
    this.isError = false,
    this.errorMessage = '',
    this.data,
    this.profileImage,
  });

  ViewSingleProfileState copyWith({
    bool? isLoading,
    bool? isError,
    String? errorMessage,
    ViewSingleProfileData? data,
    String? profileImage,
  }) {
    return ViewSingleProfileState(
      isLoading: isLoading ?? this.isLoading,
      isError: isError ?? this.isError,
      errorMessage: errorMessage ?? this.errorMessage,
      data: data ?? this.data,
      profileImage: profileImage ?? this.profileImage,
    );
  }
}

class AlbumModel {
  final String id;
  final String albumName;
  final String albumPassword;
  final String image;
  final String status; // "1" for Approved, otherwise Pending

  AlbumModel({
    required this.id,
    required this.albumName,
    required this.albumPassword,
    required this.image,
    required this.status,
  });

  factory AlbumModel.fromJson(Map<String, dynamic> json) {
    return AlbumModel(
      id: json['id']?.toString() ?? '',
      albumName: json['album_name']?.toString() ?? '',
      albumPassword: json['album_password']?.toString() ?? '',
      image: json['image']?.toString() ?? '',
      status: json['status']?.toString() ?? '1',
    );
  }
}

class AlbumImageModel {
  final String id;
  final String albumId;
  final String image;
  final String video;
  final bool isVideo;

  AlbumImageModel({
    required this.id,
    required this.albumId,
    required this.image,
    required this.video,
    required this.isVideo,
  });

  factory AlbumImageModel.fromJson(Map<String, dynamic> json) {
    return AlbumImageModel(
      id: json['id']?.toString() ?? '',
      albumId: json['album_id']?.toString() ?? '',
      image: json['image']?.toString() ?? '',
      video: json['video']?.toString() ?? '',
      isVideo: json['video_status']?.toString() == '1',
    );
  }
}

class AlbumDetailsModel {
  final String id;
  final String albumName;
  final String albumPassword;

  AlbumDetailsModel({
    required this.id,
    required this.albumName,
    required this.albumPassword,
  });

  factory AlbumDetailsModel.fromJson(Map<String, dynamic> json) {
    return AlbumDetailsModel(
      id: json['id']?.toString() ?? '',
      albumName: json['album_name']?.toString() ?? '',
      albumPassword: json['album_password']?.toString() ?? '',
    );
  }
}

class VideoItem {
  const VideoItem({
    required this.mediaId,
    required this.thumbnailPath,
    required this.approved,
    this.videoPath,
    this.isLocalVideo = false,
  });

  final String mediaId;
  final String thumbnailPath;
  final bool approved;
  final String? videoPath;
  final bool isLocalVideo;

  Map<String, dynamic> toJson() {
    return {
      'mediaId': mediaId,
      'thumbnailPath': thumbnailPath,
      'approved': approved,
      'videoPath': videoPath,
      'isLocalVideo': isLocalVideo,
    };
  }

  factory VideoItem.fromJson(Map<String, dynamic> json) {
    String? path = json['videoPath']?.toString();
    if (path != null && path.contains('public_html/app.beatflirtevent.com/')) {
      path = path.replaceFirst(
        '/home/beatflirtevent/public_html/app.beatflirtevent.com/',
        'https://app.beatflirtevent.com/',
      );
    }
    if (path != null && !path.startsWith('http') && !path.startsWith('/') && path.isNotEmpty) {
      if (path.startsWith('assets/images/')) {
        path = 'https://app.beatflirtevent.com/$path';
      } else {
        path = 'https://app.beatflirtevent.com/assets/images/$path';
      }
    } else if (path != null && path.startsWith('/assets/images/')) {
      path = 'https://app.beatflirtevent.com$path';
    }
    if (path != null &&
        (path.endsWith('/assets/images/') || path.endsWith('/assets/images') || path.isEmpty)) {
      path = null;
    }
    return VideoItem(
      mediaId: (json['mediaId'] ?? '').toString(),
      thumbnailPath: (json['thumbnailPath'] ?? 'assets/images/notification-image4.jpg').toString(),
      approved: json['approved'] == true,
      videoPath: path,
      isLocalVideo: path != null && path.startsWith('/') && !path.startsWith('http'),
    );
  }

  factory VideoItem.fromApi(
    Map<String, dynamic> json, {
    required bool approved,
  }) {
    debugPrint('[VideoTab] Parsing VideoItem: $json');
    String path = (json['profile_video'] ?? json['video_path'] ?? json['video'] ?? json['file_name'] ?? json['video_name'] ?? '').toString().trim();
    if (path.contains('public_html/app.beatflirtevent.com/')) {
      path = path.replaceFirst(
        '/home/beatflirtevent/public_html/app.beatflirtevent.com/',
        'https://app.beatflirtevent.com/',
      );
    }

    if (!path.startsWith('http') && !path.startsWith('/') && path.isNotEmpty) {
      if (path.startsWith('assets/images/')) {
        path = 'https://app.beatflirtevent.com/$path';
      } else {
        path = 'https://app.beatflirtevent.com/assets/images/$path';
      }
    } else if (path.startsWith('/assets/images/')) {
      path = 'https://app.beatflirtevent.com$path';
    }

    if (path.endsWith('/assets/images/') || path.endsWith('/assets/images') || path.isEmpty) {
      path = '';
    }
    final statusStr = (json['status'] ?? '').toString();

    bool isApproved = approved;
    if (statusStr == '1') {
      isApproved = true;
    } else if (statusStr == '0') {
      isApproved = false;
    }

    return VideoItem(
      mediaId: (json['id'] ?? '').toString(),
      thumbnailPath: 'assets/images/notification-image4.jpg',
      approved: isApproved,
      videoPath: path.isEmpty ? null : path,
      isLocalVideo: path.startsWith('/') && !path.startsWith('http'),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VideoItem &&
          runtimeType == other.runtimeType &&
          mediaId == other.mediaId &&
          videoPath == other.videoPath;

  @override
  int get hashCode => mediaId.hashCode ^ videoPath.hashCode;
}

class VideoTabState {
  final bool showApproved;
  final bool isLoading;
  final List<VideoItem> pendingVideos;
  final List<VideoItem> approvedVideos;

  const VideoTabState({
    this.showApproved = false,
    this.isLoading = true,
    this.pendingVideos = const [],
    this.approvedVideos = const [],
  });

  VideoTabState copyWith({
    bool? showApproved,
    bool? isLoading,
    List<VideoItem>? pendingVideos,
    List<VideoItem>? approvedVideos,
  }) {
    return VideoTabState(
      showApproved: showApproved ?? this.showApproved,
      isLoading: isLoading ?? this.isLoading,
      pendingVideos: pendingVideos ?? this.pendingVideos,
      approvedVideos: approvedVideos ?? this.approvedVideos,
    );
  }
}

class PhotoItem {
  final String id;
  final String imageUrl;
  final bool isApproved;
  final bool isMain;
  final File? localFile;

  const PhotoItem({
    required this.id,
    required this.imageUrl,
    required this.isApproved,
    this.isMain = false,
    this.localFile,
  });

  factory PhotoItem.fromJson(Map<String, dynamic> json) {
    debugPrint('[PhotosTab] Parsing PhotoItem: $json');
    String path = (json['profile_image'] ?? json['image'] ?? json['image_path'] ?? json['file_name'] ?? json['image_name'] ?? '')
        .toString()
        .trim();

    if (path.contains('public_html/app.beatflirtevent.com/')) {
      path = path.replaceFirst(
        '/home/beatflirtevent/public_html/app.beatflirtevent.com/',
        'https://app.beatflirtevent.com/',
      );
    }

    if (!path.startsWith('http') && !path.startsWith('/') && path.isNotEmpty) {
      if (path.startsWith('assets/images/')) {
        path = 'https://app.beatflirtevent.com/$path';
      } else {
        path = 'https://app.beatflirtevent.com/assets/images/$path';
      }
    } else if (path.startsWith('/assets/images/')) {
      path = 'https://app.beatflirtevent.com$path';
    }

    if (path.endsWith('/assets/images/') ||
        path.endsWith('/assets/images') ||
        path.isEmpty) {
      path = '';
    }

    return PhotoItem(
      id: (json['id'] ?? '').toString(),
      imageUrl: path,
      isApproved: (json['status'] ?? '').toString() == '1' || json['status']?.toString() == '1',
      isMain: (json['set_profile'] ?? '').toString() == '1',
    );
  }
}

class PhotosTabState {
  final bool showApproved;
  final bool isLoading;
  final List<PhotoItem> pendingPhotos;
  final List<PhotoItem> approvedPhotos;

  const PhotosTabState({
    this.showApproved = true,
    this.isLoading = false,
    this.pendingPhotos = const [],
    this.approvedPhotos = const [],
  });

  PhotosTabState copyWith({
    bool? showApproved,
    bool? isLoading,
    List<PhotoItem>? pendingPhotos,
    List<PhotoItem>? approvedPhotos,
  }) {
    return PhotosTabState(
      showApproved: showApproved ?? this.showApproved,
      isLoading: isLoading ?? this.isLoading,
      pendingPhotos: pendingPhotos ?? this.pendingPhotos,
      approvedPhotos: approvedPhotos ?? this.approvedPhotos,
    );
  }
}

class LocationTabState {
  final bool isLoadingCurrent;
  final bool isSearching;
  final List<dynamic> suggestions; // Holds LocationSuggestion objects
  final String selectedLocation;
  final double? selectedLat;
  final double? selectedLng;
  final double distanceKm;
  final bool showOnlyNearby;

  const LocationTabState({
    this.isLoadingCurrent = false,
    this.isSearching = false,
    this.suggestions = const [],
    this.selectedLocation = 'No location selected',
    this.selectedLat,
    this.selectedLng,
    this.distanceKm = 25,
    this.showOnlyNearby = true,
  });

  LocationTabState copyWith({
    bool? isLoadingCurrent,
    bool? isSearching,
    List<dynamic>? suggestions,
    String? selectedLocation,
    double? selectedLat,
    double? selectedLng,
    double? distanceKm,
    bool? showOnlyNearby,
  }) {
    return LocationTabState(
      isLoadingCurrent: isLoadingCurrent ?? this.isLoadingCurrent,
      isSearching: isSearching ?? this.isSearching,
      suggestions: suggestions ?? this.suggestions,
      selectedLocation: selectedLocation ?? this.selectedLocation,
      selectedLat: selectedLat ?? this.selectedLat,
      selectedLng: selectedLng ?? this.selectedLng,
      distanceKm: distanceKm ?? this.distanceKm,
      showOnlyNearby: showOnlyNearby ?? this.showOnlyNearby,
    );
  }
}
