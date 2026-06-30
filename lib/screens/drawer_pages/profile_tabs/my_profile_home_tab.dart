
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:beatflirt/core/services/token_services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

// ═══════════════════════════════════════════════════════════════════
//                          MODEL
// ═══════════════════════════════════════════════════════════════════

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
      coupleMaleFemaleHookupMeetup:
          json['couple_male_female_hookup_meetup'] ?? '0',
      coupleFemaleFemaleSwingers:
          json['couple_female_female_swingers'] ?? '0',
      coupleFemaleFemaleHookupMeetup:
          json['couple_female_female_hookup_meetup'] ?? '0',
      coupleMaleMaleSwingers: json['couple_male_male_swingers'] ?? '0',
      coupleMaleMaleHookupMeetup:
          json['couple_male_male_hookup_meetup'] ?? '0',
      coupleMaleSwingers: json['couple_male_swingers'] ?? '0',
      coupleMaleHookupMeetup: json['couple_male_hookup_meetup'] ?? '0',
      coupleFemaleSwingers: json['couple_female_swingers'] ?? '0',
      coupleFemaleHookupMeetup: json['couple_female_hookup_meetup'] ?? '0',
      coupleTransgenderSwingers: json['couple_transgender_swingers'] ?? '0',
      coupleTransgenderHookupMeetup:
          json['couple_transgender_hookup_meetup'] ?? '0',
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

// ═══════════════════════════════════════════════════════════════════
//                          PROVIDER
// ═══════════════════════════════════════════════════════════════════

final viewSingleProfileProvider =
    NotifierProvider<ViewSingleProfileNotifier, ViewSingleProfileState>(
  ViewSingleProfileNotifier.new,
);

class ViewSingleProfileNotifier extends Notifier<ViewSingleProfileState> {
  final TokenService _tokenService = TokenService();

  @override
  ViewSingleProfileState build() {
    return ViewSingleProfileState();
  }

  Future<void> fetchProfile() async {
    state = state.copyWith(
      isLoading: true,
      isError: false,
      errorMessage: '',
    );

    try {
      String? token = await _tokenService.getAccessToken();

      // Fallback: try reading directly from SharedPreferences
      if (token == null || token.isEmpty) {
        final prefs = await SharedPreferences.getInstance();

        token = prefs.getString('access_token') ??
            prefs.getString('token') ??
            prefs.getString('auth_token');
      }

      if (token == null || token.isEmpty) {
        state = state.copyWith(
          isLoading: false,
          isError: true,
          errorMessage: 'Authentication token is missing. Please log in again.',
        );
        return;
      }

      debugPrint('========== FETCHING PROFILE (HOME TAB) ==========');
      debugPrint('TOKEN length: ${token.length}');

      final uri = Uri.parse(
        'https://app.beatflirtevent.com/App/user/signle_user_profile',
      );

      final response = await http.post(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'access-token': token,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({}),
      );

      debugPrint('FETCH STATUS: ${response.statusCode}');
      debugPrint('FETCH BODY: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse =
            jsonDecode(response.body) as Map<String, dynamic>;

        if (jsonResponse['status'] == '200' && jsonResponse['data'] != null) {
          var data = ViewSingleProfileData.fromJson(
            Map<String, dynamic>.from(jsonResponse['data'] as Map),
          );

          String? profileImgUrl;
          try {
            final imgUri = Uri.parse(
              'https://app.beatflirtevent.com/App/user/signle_user_profile_image',
            );
            final imgResponse = await http.get(
              imgUri,
              headers: {
                'Authorization': 'Bearer $token',
                'access-token': token,
                'Accept': 'application/json',
              },
            );

            if (imgResponse.statusCode == 200) {
              final decodedImg = jsonDecode(imgResponse.body);
              if (decodedImg is Map && decodedImg['status']?.toString() == '200') {
                final imgList = decodedImg['data'];
                if (imgList is List && imgList.isNotEmpty) {
                  Map<String, dynamic>? selectedImg;
                  for (final item in imgList) {
                    if (item is Map && item['set_profile']?.toString() == '1') {
                      selectedImg = Map<String, dynamic>.from(item);
                      break;
                    }
                  }
                  selectedImg ??= Map<String, dynamic>.from(imgList.first as Map);
                  final rawPath = selectedImg['profile_image']?.toString() ?? '';

                  if (rawPath.isNotEmpty) {
                    String path = rawPath.trim();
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
                    profileImgUrl = path;
                  }
                }
              }
            }
          } catch (e) {
            debugPrint('Error fetching profile image: $e');
          }

          if (data.person1Dob.isNotEmpty) {
            data = data.copyWith(age: calculateAge(data.person1Dob));
          }

          if (data.person2Dob.isNotEmpty) {
            data = data.copyWith(age2: calculateAge(data.person2Dob));
          }

          if (data.id.isNotEmpty) {
            try {
              final prefs = await SharedPreferences.getInstance();
              final cacheKey = 'cached_profile_details_${data.id}';
              final cachedStr = prefs.getString(cacheKey);

              if (cachedStr != null && cachedStr.isNotEmpty) {
                final cachedMapRaw = jsonDecode(cachedStr);

                if (cachedMapRaw is Map) {
                  final cachedMap = Map<String, dynamic>.from(cachedMapRaw);

                  debugPrint(
                    'Found cached profile details (home tab) for user ${data.id}: $cachedStr',
                  );

                  String? selectVal(String? current, String key) {
                    final cachedVal = cachedMap[key]?.toString();

                    final shouldUseCached = current == null ||
                        current.isEmpty ||
                        current == "I'm not comfortable sharing that." ||
                        current == 'Im not comfortable sharing that';

                    if (shouldUseCached &&
                        cachedVal != null &&
                        cachedVal.isNotEmpty) {
                      return cachedVal;
                    }

                    return current;
                  }

                  data = data.copyWith(
                    text: selectVal(data.text, 'aboutMe'),
                    comment: selectVal(data.comment, 'lookingFor'),
                    person1Name: selectVal(data.person1Name, 'person1Name'),
                    person2Name: selectVal(data.person2Name, 'person2Name'),
                    person1Dob:
                        selectVal(data.person1Dob, 'partner1_dateOfBirth'),
                    person1Height:
                        selectVal(data.person1Height, 'partner1_height'),
                    height1Type:
                        selectVal(data.height1Type, 'partner1_heightType'),
                    person1Weight:
                        selectVal(data.person1Weight, 'partner1_weight'),
                    weight1Type:
                        selectVal(data.weight1Type, 'partner1_weightType'),
                    person1BodyType:
                        selectVal(data.person1BodyType, 'partner1_bodyType'),
                    person1EthnicBackground: selectVal(
                      data.person1EthnicBackground,
                      'partner1_ethnic',
                    ),
                    person1Sexuality:
                        selectVal(data.person1Sexuality, 'partner1_sexuality'),
                    person1RelationshipOrientation: selectVal(
                      data.person1RelationshipOrientation,
                      'partner1_orientation',
                    ),
                    person1Tattoos:
                        selectVal(data.person1Tattoos, 'partner1_tattoos'),
                    person1Piercings:
                        selectVal(data.person1Piercings, 'partner1_piercings'),
                    person1Smoking:
                        selectVal(data.person1Smoking, 'partner1_smoking'),
                    person1Drinking:
                        selectVal(data.person1Drinking, 'partner1_drinking'),
                    person1BodyHair:
                        selectVal(data.person1BodyHair, 'partner1_bodyHair'),
                    person1LooksImportant:
                        selectVal(data.person1LooksImportant, 'partner1_looks'),
                    person1IntelligenceImportance: selectVal(
                      data.person1IntelligenceImportance,
                      'partner1_intelligence',
                    ),
                    person1Circumcised: selectVal(
                      data.person1Circumcised,
                      'partner1_circumcised',
                    ),
                    person2Dob:
                        selectVal(data.person2Dob, 'partner2_dateOfBirth'),
                    person2Height:
                        selectVal(data.person2Height, 'partner2_height'),
                    height2Type:
                        selectVal(data.height2Type, 'partner2_heightType'),
                    person2Weight:
                        selectVal(data.person2Weight, 'partner2_weight'),
                    weight2Type:
                        selectVal(data.weight2Type, 'partner2_weightType'),
                    person2BodyType:
                        selectVal(data.person2BodyType, 'partner2_bodyType'),
                    person2EthnicBackground: selectVal(
                      data.person2EthnicBackground,
                      'partner2_ethnic',
                    ),
                    person2Sexuality:
                        selectVal(data.person2Sexuality, 'partner2_sexuality'),
                    person2RelationshipOrientation: selectVal(
                      data.person2RelationshipOrientation,
                      'partner2_orientation',
                    ),
                    person2Tattoos:
                        selectVal(data.person2Tattoos, 'partner2_tattoos'),
                    person2Piercings:
                        selectVal(data.person2Piercings, 'partner2_piercings'),
                    person2Smoking:
                        selectVal(data.person2Smoking, 'partner2_smoking'),
                    person2Drinking:
                        selectVal(data.person2Drinking, 'partner2_drinking'),
                    person2BodyHair:
                        selectVal(data.person2BodyHair, 'partner2_bodyHair'),
                    person2LooksImportant:
                        selectVal(data.person2LooksImportant, 'partner2_looks'),
                    person2IntelligenceImportance: selectVal(
                      data.person2IntelligenceImportance,
                      'partner2_intelligence',
                    ),
                    person2Circumcised: selectVal(
                      data.person2Circumcised,
                      'partner2_circumcised',
                    ),
                  );

                  if (data.person1Dob.isNotEmpty) {
                    data = data.copyWith(age: calculateAge(data.person1Dob));
                  }

                  if (data.person2Dob.isNotEmpty) {
                    data = data.copyWith(age2: calculateAge(data.person2Dob));
                  }

                  if ((data.person1LanguageSpoken == null ||
                          data.person1LanguageSpoken!.isEmpty) &&
                      cachedMap['partner1Languages'] != null) {
                    final p1Langs = cachedMap['partner1Languages'];

                    if (p1Langs is List) {
                      data = data.copyWith(
                        person1LanguageSpoken: jsonEncode(p1Langs),
                      );
                    }
                  }

                  if ((data.person2LanguageSpoken == null ||
                          data.person2LanguageSpoken!.isEmpty) &&
                      cachedMap['partner2Languages'] != null) {
                    final p2Langs = cachedMap['partner2Languages'];

                    if (p2Langs is List) {
                      data = data.copyWith(
                        person2LanguageSpoken: jsonEncode(p2Langs),
                      );
                    }
                  }
                }
              }
            } catch (e) {
              debugPrint('Error merging local cache (home tab): $e');
            }
          }

          state = state.copyWith(
            isLoading: false,
            isError: false,
            errorMessage: '',
            data: data,
            profileImage: profileImgUrl,
          );

          debugPrint('✅ Home tab profile loaded successfully');
        } else {
          state = state.copyWith(
            isLoading: false,
            isError: true,
            errorMessage: 'Invalid response format',
          );

          debugPrint('❌ Invalid response format');
        }
      } else {
        state = state.copyWith(
          isLoading: false,
          isError: true,
          errorMessage: 'Failed to load profile: ${response.statusCode}',
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isError: true,
        errorMessage: 'Error: $e',
      );

      debugPrint('❌ Error fetching profile: $e');
    }
  }
}


// ═══════════════════════════════════════════════════════════════════
//                          WIDGETS
// ═══════════════════════════════════════════════════════════════════

/// Helper to calculate age from YYYY-MM-DD format
int calculateAge(String? dob) {
  if (dob == null || dob.isEmpty) return 0;
  try {
    List<String> parts = [];
    if (dob.contains('-')) {
      parts = dob.split('-');
    } else if (dob.contains('/')) {
      parts = dob.split('/');
    } else {
      return 0;
    }
    if (parts.length != 3) return 0;

    int year, month, day;
    if (parts[0].length == 4) {
      // YYYY-MM-DD or YYYY/MM/DD
      year = int.parse(parts[0]);
      month = int.parse(parts[1]);
      day = int.parse(parts[2]);
    } else {
      // DD-MM-YYYY or DD/MM/YYYY
      year = int.parse(parts[2]);
      month = int.parse(parts[1]);
      day = int.parse(parts[0]);
    }

    final birthDate = DateTime(year, month, day);
    final today = DateTime.now();
    int age = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }
    return age;
  } catch (_) {
    return 0;
  }
}

class ViewSingleProfileHomeTab extends ConsumerStatefulWidget {
  const ViewSingleProfileHomeTab({super.key});

  @override
  ConsumerState<ViewSingleProfileHomeTab> createState() =>
      _ViewSingleProfileHomeTabState();
}

class _ViewSingleProfileHomeTabState
    extends ConsumerState<ViewSingleProfileHomeTab> {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(viewSingleProfileProvider.notifier).fetchProfile();
    });
  }


// const String _webBase = 'https://beatflirtevent.com/';
// const String _apiBase = 'https://app.beatflirtevent.com/App';
// const String _apiAssetBase = 'https://app.beatflirtevent.com/assets/';

// String _webAsset(String path) => '$_webBase$path';

// String _resolveMediaUrl(String raw) {
//   final value = raw.trim();
//   if (value.isEmpty) return '';
//   if (value.startsWith('http://') || value.startsWith('https://')) return value;
//   if (value.startsWith('//')) return 'https:$value';
//   if (value.startsWith('assets/')) return '$_webBase$value';
//   if (value.startsWith('/assets/')) return '$_webBase${value.substring(1)}';
//   if (value.startsWith('/')) return 'https://app.beatflirtevent.com$value';
//   return '$_apiAssetBase$value';
// }


  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(viewSingleProfileProvider);

    if (profileState.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.pink),
      );
    }

    if (profileState.isError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              profileState.errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red, fontSize: 14),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black, foregroundColor: Colors.white),
              onPressed: () {
                ref.read(viewSingleProfileProvider.notifier).fetchProfile();
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final data = profileState.data;
    if (data == null) {
      return const Center(child: Text('No profile data available'));
    }

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(viewSingleProfileProvider.notifier).fetchProfile();
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProfileCard(
              data: data,
              profileImageUrl: profileState.profileImage,
            ),
            const SizedBox(height: 16),
            TraitsSection(data: data),
            // const SizedBox(height: 16),
            // ProfileSummaryPanels(data: data),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────
// Profile Card
// ─────────────────────────────────────────────────────────────────────
class ProfileCard extends StatelessWidget {
  final ViewSingleProfileData data;
  final String? profileImageUrl;
  const ProfileCard({super.key, required this.data, this.profileImageUrl});

  @override
  Widget build(BuildContext context) {
  

    final isCouple = data.profileType.toLowerCase() == 'couple';
    final displayName = isCouple
        ? (data.coupleFullNameFrom.isNotEmpty
            ? data.coupleFullNameFrom
            : data.username)
        : (data.singleFullName.isNotEmpty
            ? data.singleFullName
            : data.username);

    String displayAge;
    if (isCouple) {
      final age1 = calculateAge(data.person1Dob);
      final age2 = calculateAge(data.person2Dob);
      if (age1 > 0 && age2 > 0) {
        displayAge = '$age1 | $age2 Years';
      } else if (age1 > 0) {
        displayAge = '$age1 Years';
      } else if (age2 > 0) {
        displayAge = '$age2 Years';
      } else {
        displayAge = 'Age not available';
      }
    } else {
      final age = calculateAge(data.person1Dob);
      displayAge = age > 0 ? '$age Years' : 'Age not available';
    }

    final genderText = data.genderProfileType.isNotEmpty ? data.genderProfileType : 'Gender not specified';

    final locationText = data.address.isNotEmpty
        ? data.address
        : (data.city.isNotEmpty ? data.city : (data.address1?.isNotEmpty == true ? data.address1! : (data.city1?.isNotEmpty == true ? data.city1! : 'Location not available')));


    final coupleTypes = <String>[];
    if (data.coupleMaleFemaleSwingers == '1') coupleTypes.add('Swingers');
    if (data.coupleMaleFemaleHookupMeetup == '1')
      coupleTypes.add('HookUps/Meetups');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1C0027), Color(0xFF32003E)],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: profileImageUrl != null && profileImageUrl!.isNotEmpty
                ? Image.network(
                    profileImageUrl!,
                    width: double.infinity,
                    fit: BoxFit.fitWidth,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 200,
                      width: double.infinity,
                      color: Colors.grey[900],
                      child: Icon(
                        isCouple ? Icons.people_alt : Icons.person,
                        size: 80,
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                  )
                : Container(
                    height: 200,
                    width: double.infinity,
                    color: Colors.grey[900],
                    child: Icon(
                      isCouple ? Icons.people_alt : Icons.person,
                      size: 80,
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          Text(
            displayName,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            displayAge,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
            ),
          ),
          Text(
            genderText,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
            ),
          ),
          Text(
            locationText,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
            ),
          ),
          if (isCouple && coupleTypes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: coupleTypes
                  .map((type) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.pink.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.pink),
                        ),
                        child: Text(
                          type,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────
// Traits Section
// ─────────────────────────────────────────────────────────────────────
// class TraitsSection extends StatelessWidget {
//   final ViewSingleProfileData data;
//   const TraitsSection({super.key, required this.data});

//   @override
//   Widget build(BuildContext context) {
//     final isCouple = data.profileType.toLowerCase() == 'couple';
//     return SingleChildScrollView(
//       scrollDirection: Axis.horizontal,
//       physics: const BouncingScrollPhysics(),
//       child: SizedBox(
//         width: isCouple ? 460 : 320,
//         child: isCouple ? _CoupleTraitsTable(data: data) : _SingleTraitsTable(data: data),
//       ),
//     );
//   }
// }


class TraitsSection extends StatelessWidget {
  final ViewSingleProfileData data;

  const TraitsSection({
    super.key,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final isCouple = data.profileType.toLowerCase() == 'couple';

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: SizedBox(
        width: isCouple ? 460 : 320,
        child: isCouple
            ? _CoupleTraitsTable(data: data)
            : _SingleTraitsTable(data: data),
      ),
    );
  }
}
// ─────────────────────────────────────────────────────────────────────
// Single Traits Table
// ─────────────────────────────────────────────────────────────────────
class _SingleTraitsTable extends StatelessWidget {
  final ViewSingleProfileData data;
  const _SingleTraitsTable({required this.data});

  @override
  Widget build(BuildContext context) {
    final traits = <_SingleTrait>[];

    String formatValue(dynamic value) {
      if (value == null || value.toString().isEmpty) {
        return "I'm not comfortable sharing that";
      }
      return value.toString();
    }

    final age = calculateAge(data.person1Dob);
    traits.add(_SingleTrait(
        label: 'Age', value: age > 0 ? '$age' : 'N/A'));
    traits.add(_SingleTrait(label: 'Tattoos', value: data.person1Tattoos));
    traits.add(_SingleTrait(label: 'Body Hair', value: data.person1BodyHair));
    traits.add(_SingleTrait(label: 'Weight', value: formatWeight(data.person1Weight)));
    traits.add(_SingleTrait(label: 'Height', value: formatHeight(data.person1Height)));
    traits.add(_SingleTrait(label: 'Smoking', value: data.person1Smoking));
    traits.add(_SingleTrait(label: 'Drinking', value: data.person1Drinking));
    traits.add(_SingleTrait(label: 'Body Type', value: data.person1BodyType));
    traits.add(_SingleTrait(label: 'Languages', value: data.person1LanguageSpoken));
    traits.add(_SingleTrait(label: 'Ethnic Background', value: data.person1EthnicBackground));
    traits.add(_SingleTrait(label: 'Piercings', value: data.person1Piercings));
    traits.add(_SingleTrait(label: 'Circumcised', value: data.person1Circumcised));
    traits.add(_SingleTrait(label: 'Intelligence as Importance', value: data.person1IntelligenceImportance));
    traits.add(_SingleTrait(label: 'Sexuality', value: data.person1Sexuality));
    traits.add(_SingleTrait(label: 'Relationship Orientation', value: data.person1RelationshipOrientation));
    traits.add(_SingleTrait(label: 'Looks are Important', value: data.person1LooksImportant));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Profile Details',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2F1047))),
        const SizedBox(height: 12),
        ...traits.map((trait) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Container(
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF180024), Color(0xFF3D0053)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        trait.label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 6,
                    child: _ValueBubble(
                      text: trait.value ?? "I'm not comfortable sharing that",
                      avatarIcon: Icons.person,
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }

  String? formatWeight(String? weight) =>
      (weight == null || weight.isEmpty) ? null : '$weight KG';

  String? formatHeight(String? height) =>
      (height == null || height.isEmpty) ? null : '$height FT';
}

// ─────────────────────────────────────────────────────────────────────
// Couple Traits Table
// ─────────────────────────────────────────────────────────────────────
class _CoupleTraitsTable extends StatelessWidget {
  final ViewSingleProfileData data;
  const _CoupleTraitsTable({required this.data});

  @override
  Widget build(BuildContext context) {
    final traits = <_CoupleTrait>[];

    String formatValueP1(dynamic value) =>
        (value == null || value.toString().isEmpty) ? 'N/A' : value.toString();
    String formatValueP2(dynamic value) =>
        (value == null || value.toString().isEmpty) ? 'N/A' : value.toString();

    final age1 = calculateAge(data.person1Dob);
    final age2 = calculateAge(data.person2Dob);
    traits.add(_CoupleTrait(
      label: 'Age',
      p1Value: age1 > 0 ? '$age1' : 'N/A',
      p2Value: age2 > 0 ? '$age2' : 'N/A',
    ));
    traits.add(_CoupleTrait(
        label: 'Tattoos',
        p1Value: formatValueP1(data.person1Tattoos),
        p2Value: formatValueP2(data.person2Tattoos)));
    traits.add(_CoupleTrait(
        label: 'Body Hair',
        p1Value: formatValueP1(data.person1BodyHair),
        p2Value: formatValueP2(data.person2BodyHair)));
    traits.add(_CoupleTrait(
        label: 'Weight',
        p1Value: formatWeightP1(data.person1Weight),
        p2Value: formatWeightP2(data.person2Weight)));
    traits.add(_CoupleTrait(
        label: 'Height',
        p1Value: formatHeightP1(data.person1Height),
        p2Value: formatHeightP2(data.person2Height)));
    traits.add(_CoupleTrait(
        label: 'Smoking',
        p1Value: formatValueP1(data.person1Smoking),
        p2Value: formatValueP2(data.person2Smoking)));
    traits.add(_CoupleTrait(
        label: 'Drinking',
        p1Value: formatValueP1(data.person1Drinking),
        p2Value: formatValueP2(data.person2Drinking)));
    traits.add(_CoupleTrait(
        label: 'Body Type',
        p1Value: formatValueP1(data.person1BodyType),
        p2Value: formatValueP2(data.person2BodyType)));
    traits.add(_CoupleTrait(
        label: 'Languages',
        p1Value: formatValueP1(data.person1LanguageSpoken),
        p2Value: formatValueP2(data.person2LanguageSpoken)));
    traits.add(_CoupleTrait(
        label: 'Ethnic Background',
        p1Value: formatValueP1(data.person1EthnicBackground),
        p2Value: formatValueP2(data.person2EthnicBackground)));
    traits.add(_CoupleTrait(
        label: 'Piercings',
        p1Value: formatValueP1(data.person1Piercings),
        p2Value: formatValueP2(data.person2Piercings)));
    traits.add(_CoupleTrait(
        label: 'Circumcised',
        p1Value: formatValueP1(data.person1Circumcised),
        p2Value: formatValueP2(data.person2Circumcised)));
    traits.add(_CoupleTrait(
        label: 'Intelligence as Importance',
        p1Value: formatValueP1(data.person1IntelligenceImportance),
        p2Value: formatValueP2(data.person2IntelligenceImportance)));
    traits.add(_CoupleTrait(
        label: 'Sexuality',
        p1Value: formatValueP1(data.person1Sexuality),
        p2Value: formatValueP2(data.person2Sexuality)));
    traits.add(_CoupleTrait(
        label: 'Relationship Orientation',
        p1Value: formatValueP1(data.person1RelationshipOrientation),
        p2Value: formatValueP2(data.person2RelationshipOrientation)));
    traits.add(_CoupleTrait(
        label: 'Looks are Important',
        p1Value: formatValueP1(data.person1LooksImportant),
        p2Value: formatValueP2(data.person2LooksImportant)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(flex: 5, child: SizedBox()),
            const SizedBox(width: 12),
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF180024), Color(0xFF3D0053)]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(data.person1Name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF180024), Color(0xFF3D0053)]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(data.person2Name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text('Profile Details',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2F1047))),
        const SizedBox(height: 12),
        ...traits.map((trait) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Container(
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [Color(0xFF180024), Color(0xFF3D0053)]),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(trait.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 5,
                    child: _ValueBubble(
                      text: trait.p1Value,
                      avatarIcon: Icons.person,
                      avatarColor: const Color(0xFF3B6CB7),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 5,
                    child: _ValueBubble(
                      text: trait.p2Value,
                      avatarIcon: Icons.person_2,
                      avatarColor: const Color(0xFFE91E63),
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }

  String formatWeightP1(String? w) => (w == null || w.isEmpty) ? 'N/A' : '$w KG';
  String formatWeightP2(String? w) => (w == null || w.isEmpty) ? 'N/A' : '$w KG';
  String formatHeightP1(String? h) => (h == null || h.isEmpty) ? 'N/A' : '$h FT';
  String formatHeightP2(String? h) => (h == null || h.isEmpty) ? 'N/A' : '$h FT';
}

// ─────────────────────────────────────────────────────────────────────
// Value Bubble
// ─────────────────────────────────────────────────────────────────────
class _ValueBubble extends StatelessWidget {
  final String text;
  final IconData avatarIcon;
  final Color avatarColor;

  const _ValueBubble({
    required this.text,
    required this.avatarIcon,
    this.avatarColor = const Color(0xFF3B6CB7),
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                avatarColor.withValues(alpha: 0.1),
                avatarColor.withValues(alpha: 0.2)
              ],
            ),
            border: Border.all(color: avatarColor.withValues(alpha: 0.5)),
          ),
          child: Icon(avatarIcon, size: 16, color: avatarColor),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Container(
            height: 30,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE6DFF0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.purple.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────
// Helper Classes
// ─────────────────────────────────────────────────────────────────────
class _SingleTrait {
  final String label;
  final String? value;
  _SingleTrait({required this.label, required this.value});
}

class _CoupleTrait {
  final String label;
  final String p1Value;
  final String p2Value;
  _CoupleTrait({required this.label, required this.p1Value, required this.p2Value});
}



class ProfileHomeImageResult {
  const ProfileHomeImageResult({
    required this.imageUrl,
    required this.rawImage,
    required this.imageId,
    required this.isMain,
  });

  final String imageUrl;
  final String rawImage;
  final String imageId;
  final bool isMain;
}

