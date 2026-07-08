import 'package:beatflirt/providers/profile_provider.dart';
import 'package:beatflirt/screens/drawer_pages/profile_tabs/my_profile_home_tab.dart';
import 'package:beatflirt/model/my_profile_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:beatflirt/core/services/auth_services.dart';
import 'package:beatflirt/Api_services/api_service.dart';
import '../../../core/utils/custom_snackbar.dart';

// ==================== API HELPERS ====================

const String baseApiUrl = 'https://app.beatflirtevent.com/App/user';

const List<String> profileUrls = [
  '$baseApiUrl/signle_user_profile',
  '$baseApiUrl/single_user_profile', // fallback: correct spelling
];

Map<String, String> apiHeaders({bool json = false}) {
  final h = ApiService.buildAuthHeaders();
  if (!json) {
    h['Content-Type'] = 'application/x-www-form-urlencoded';
  }
  return h;
}

bool _isHtmlError(String body) {
  final lower = body.toLowerCase();
  return lower.contains('404') ||
      lower.contains('not found') ||
      lower.contains('the page you requested');
}

bool _isTokenError(String body) {
  final lower = body.toLowerCase();
  return lower.contains('token') &&
      (lower.contains('required') ||
          lower.contains('missing') ||
          lower.contains('invalid') ||
          lower.contains('provide'));
}

Map<String, dynamic>? _tryDecode(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
  } catch (_) {}
  return null;
}



// ----------------------------------------------------------------------------
// PROFILE DETAILS SAVER
// ----------------------------------------------------------------------------

class ProfileDetailsSaver {
  static Future<bool> save({
    required String token,
    required ProfileEditState state,
  }) async {
    final isCouple = state.profileType.toLowerCase() == 'couple' || state.linkedPartner != null;

    debugPrint('========== SAVING PROFILE DETAILS ==========');
    debugPrint('IS COUPLE: $isCouple');

    final payload = _buildPayload(state);
    final api = ApiService();

    try {
      final res = isCouple
          ? await api.editCoupleProfileDetails(token: token, body: payload)
          : await api.editSingleProfileDetails(token: token, body: payload);

      if (res['status']?.toString() == '200') {
        if (state.userId.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          final cacheKey = 'cached_profile_details_${state.userId}';
          
          final cacheData = <String, dynamic>{
            'aboutMe': state.aboutMe,
            'lookingFor': state.lookingFor,
            'person1Name': state.person1Name,
            'person2Name': state.person2Name,
            'partner1Languages': state.partner1Languages,
            'partner2Languages': state.partner2Languages,
          };
          
          state.partner1.forEach((key, value) {
            cacheData['partner1_$key'] = value;
          });
          
          state.partner2.forEach((key, value) {
            cacheData['partner2_$key'] = value;
          });

          await prefs.setString(cacheKey, jsonEncode(cacheData));
          debugPrint('✅ Saved profile details cache locally under key $cacheKey');
        }
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('PROFILE SAVE ERROR: $e');
      return false;
    }
  }

  static String _formatToIso(String? dobStr) {
    if (dobStr == null || dobStr.trim().isEmpty) return '';
    final text = dobStr.trim();
    if (RegExp(r'^\d{4}-\d{1,2}-\d{1,2}$').hasMatch(text)) {
      return text;
    }
    final dmyMatch = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(text);
    if (dmyMatch != null) {
      final day = dmyMatch.group(1)!.padLeft(2, '0');
      final month = dmyMatch.group(2)!.padLeft(2, '0');
      final year = dmyMatch.group(3)!;
      return '$year-$month-$day';
    }
    return text;
  }

  static Map<String, dynamic> _buildPayload(ProfileEditState state) {
    final p1 = state.partner1;
    final p2 = state.partner2;
    final isCouple = state.profileType.toLowerCase() == 'couple' || state.linkedPartner != null;

    final payload = <String, dynamic>{
      'text': state.aboutMe,
      'comment': state.lookingFor,
      'person1_name': state.person1Name,
      'person1_dob': _formatToIso(p1['dateOfBirth']),
      'person1_height': p1['height'] ?? '',
      'height1_type': p1['heightType'] ?? '',
      'person1_weight': p1['weight'] ?? '',
      'weight1_type': p1['weightType'] ?? '',
      'person1_body_type': p1['bodyType'] ?? '',
      'person1_ethnic_background': p1['ethnic'] ?? '',
      'person1_sexuality': p1['sexuality'] ?? '',
      'person1_relationship_orientation': p1['orientation'] ?? '',
      'person1_tattoos': p1['tattoos'] ?? '',
      'person1_piercings': p1['piercings'] ?? '',
      'person1_smoking': p1['smoking'] ?? '',
      'person1_drinking': p1['drinking'] ?? '',
      'person1_body_hair': [p1['bodyHair'] ?? ''],
      'person1_looks_important': p1['looks'] ?? '',
      'person1_intelligence_importance': p1['intelligence'] ?? '',
      'person1_circumcised': p1['circumcised'] ?? '',
      'person1_language_spoken': state.partner1Languages,
    };

    if (isCouple) {
      payload.addAll({
        'person2_name': state.person2Name,
        'person2_dob': _formatToIso(p2['dateOfBirth']),
        'person2_height': p2['height'] ?? '',
        'height2_type': p2['heightType'] ?? '',
        'person2_weight': p2['weight'] ?? '',
        'weight2_type': p2['weightType'] ?? '',
        'person2_body_type': p2['bodyType'] ?? '',
        'person2_ethnic_background': p2['ethnic'] ?? '',
        'person2_sexuality': p2['sexuality'] ?? '',
        'person2_relationship_orientation': p2['orientation'] ?? '',
        'person2_tattoos': p2['tattoos'] ?? '',
        'person2_piercings': p2['piercings'] ?? '',
        'person2_smoking': p2['smoking'] ?? '',
        'person2_drinking': p2['drinking'] ?? '',
        'person2_body_hair': [p2['bodyHair'] ?? ''],
        'person2_looks_important': p2['looks'] ?? '',
        'person2_intelligence_importance': p2['intelligence'] ?? '',
        'person2_circumcised': p2['circumcised'] ?? '',
        'person2_language_spoken': state.partner2Languages,
      });
    }

    return payload;
  }
}

// ----------------------------------------------------------------------------
// INTERESTS SAVER
// ----------------------------------------------------------------------------

class ProfileInterestsSaver {
  static Future<bool> save({
    required String token,
    required ProfileEditState state,
  }) async {
    final payload = _buildInterestsPayload(state);

    debugPrint('========== SAVING INTERESTS ==========');
    debugPrint('PAYLOAD: $payload');

    try {
      final res = await ApiService().editSingleProfileInterest(token: token, body: payload);

      if (res['status']?.toString() == '200') {
        debugPrint('✅ Interests saved successfully');
        return true;
      }

      return false;
    } catch (e) {
      debugPrint('INTERESTS SAVE ERROR: $e');
      return false;
    }
  }

  static Map<String, String> _buildInterestsPayload(ProfileEditState state) {
    final s = state.swingersOptions;
    final h = state.hookupOptions;

    return {
      'couple_male_female_swingers': (s['Couple Female/Male'] ?? false) ? '1' : '0',
      'couple_male_female_hookup_meetup': (h['Couple Female/Male'] ?? false) ? '1' : '0',
      'couple_female_female_swingers': (s['Couple Female/Female'] ?? false) ? '1' : '0',
      'couple_female_female_hookup_meetup': (h['Couple Female/Female'] ?? false) ? '1' : '0',
      'couple_male_male_swingers': (s['Couple Male/Male'] ?? false) ? '1' : '0',
      'couple_male_male_hookup_meetup': (h['Couple Male/Male'] ?? false) ? '1' : '0',
      'couple_female_swingers': (s['Female'] ?? false) ? '1' : '0',
      'couple_female_hookup_meetup': (h['Female'] ?? false) ? '1' : '0',
      'couple_male_swingers': (s['Male'] ?? false) ? '1' : '0',
      'couple_male_hookup_meetup': (h['Male'] ?? false) ? '1' : '0',
      'couple_transgender_swingers': (s['Transgender'] ?? false) ? '1' : '0',
      'couple_transgender_hookup_meetup': (h['Transgender'] ?? false) ? '1' : '0',
    };
  }
}

// ==================== DEFAULT DATA ====================

Map<String, String> defaultPartnerTraits() {
  return {
    'dateOfBirth': '',
    'height': '',
    'heightType': '',
    'weight': '',
    'weightType': '',
    'bodyType': ProfileOptions.notComfortableValue,
    'ethnic': ProfileOptions.notComfortableValue,
    'sexuality': ProfileOptions.notComfortableValue,
    'orientation': ProfileOptions.notComfortableValue,
    'tattoos': ProfileOptions.notComfortableValue,
    'piercings': ProfileOptions.notComfortableValue,
    'smoking': ProfileOptions.notComfortableValue,
    'drinking': ProfileOptions.notComfortableValue,
    'bodyHair': ProfileOptions.notComfortableValue,
    'looks': ProfileOptions.notComfortableValue,
    'intelligence': ProfileOptions.notComfortableValue,
    'circumcised': ProfileOptions.notComfortableValue,
  };
}

// ==================== NOTIFIER (FIXED LOADING) ====================

// FIX #3: Mapping from FLAT backend field names → local trait keys
// The save endpoints send flat fields like 'person1_body_type'.
// The PHP backend typically returns the SAME flat fields, NOT nested objects.
// This map bridges that gap.
const Map<String, String> _flatToLocalP1 = {
  'person1_dob': 'dateOfBirth',
  'person1_height': 'height',
  'height1_type': 'heightType',
  'person1_weight': 'weight',
  'weight1_type': 'weightType',
  'person1_body_type': 'bodyType',
  'person1_ethnic_background': 'ethnic',
  'person1_sexuality': 'sexuality',
  'person1_relationship_orientation': 'orientation',
  'person1_tattoos': 'tattoos',
  'person1_piercings': 'piercings',
  'person1_smoking': 'smoking',
  'person1_drinking': 'drinking',
  'person1_body_hair': 'bodyHair',
  'person1_looks_important': 'looks',
  'person1_intelligence_importance': 'intelligence',
  'person1_circumcised': 'circumcised',
};

const Map<String, String> _flatToLocalP2 = {
  'person2_dob': 'dateOfBirth',
  'person2_height': 'height',
  'height2_type': 'heightType',
  'person2_weight': 'weight',
  'weight2_type': 'weightType',
  'person2_body_type': 'bodyType',
  'person2_ethnic_background': 'ethnic',
  'person2_sexuality': 'sexuality',
  'person2_relationship_orientation': 'orientation',
  'person2_tattoos': 'tattoos',
  'person2_piercings': 'piercings',
  'person2_smoking': 'smoking',
  'person2_drinking': 'drinking',
  'person2_body_hair': 'bodyHair',
  'person2_looks_important': 'looks',
  'person2_intelligence_importance': 'intelligence',
  'person2_circumcised': 'circumcised',
};

// FIX #3: Flat interest fields → local map keys
const Map<String, String> _flatSwingersFields = {
  'couple_male_female_swingers': 'Couple Female/Male',
  'couple_female_female_swingers': 'Couple Female/Female',
  'couple_male_male_swingers': 'Couple Male/Male',
  'couple_female_swingers': 'Female',
  'couple_male_swingers': 'Male',
  'couple_transgender_swingers': 'Transgender',
};

const Map<String, String> _flatHookupFields = {
  'couple_male_female_hookup_meetup': 'Couple Female/Male',
  'couple_female_female_hookup_meetup': 'Couple Female/Female',
  'couple_male_male_hookup_meetup': 'Couple Male/Male',
  'couple_female_hookup_meetup': 'Female',
  'couple_male_hookup_meetup': 'Male',
  'couple_transgender_hookup_meetup': 'Transgender',
};

/// Parse a value that might be a JSON-encoded array of strings.
/// E.g., '["Bikini"]' → 'Bikini', 'Natural' → 'Natural'
String _parseBodyHairValue(dynamic raw) {
  if (raw == null) return ProfileOptions.notComfortableValue;
  if (raw is String) {
    // Try JSON decode first
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List && decoded.isNotEmpty) {
        return decoded.first.toString();
      }
    } catch (_) {}
    // Plain string
    return raw;
  }
  if (raw is List && raw.isNotEmpty) {
    return raw.first.toString();
  }
  return raw.toString();
}

/// Parse list value that might be JSON-encoded
List<String> _parseLanguageList(dynamic raw) {
  if (raw == null) return [];
  if (raw is List) return raw.map((e) => e.toString()).toList();
  if (raw is String) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {}
  }
  return [];
}

class ProfileEditNotifier extends Notifier<ProfileEditState> {
  @override
  ProfileEditState build() {
    Future.microtask(() => loadProfile());
    return ProfileEditState(
      swingersOptions: {
        'Couple Female/Male': true,
        'Couple Female/Female': true,
        'Couple Male/Male': true,
        'Female': true,
        'Male': true,
        'Transgender': true,
      },
      hookupOptions: {
        'Couple Female/Male': true,
        'Couple Female/Female': true,
        'Couple Male/Male': true,
        'Female': true,
        'Male': true,
        'Transgender': false,
      },
      partner1: defaultPartnerTraits(),
      partner2: defaultPartnerTraits(),
      partner1Languages: [],
      partner2Languages: [],
      profileType: 'single',
      username: '',
    );
  }

  Future<void> loadProfile() async {
    debugPrint('========== LOAD PROFILE ==========');
    state = state.copyWith(isLoading: true, loadError: null);

    try {
      final String? token = await AuthService.getToken();
      if (token == null || token.isEmpty) {
        debugPrint('❌ No token from AuthService.getToken()');
        state = state.copyWith(isLoading: false, loadError: 'No auth token found');
        return;
      }

      final data = await ApiService().getSingleUserProfile(token: token);
      debugPrint('FULL PROFILE DATA: ${jsonEncode(data)}');
      debugPrint('RAW PROFILE DATA KEYS: ${data.keys.toList()}');

      // Flexible user extraction
      final user =
          data['user'] ??
          data['data']?['user'] ??
          data['profile'] ??
          data['data'] ??
          data;

      if (user is Map) {
        final userMap = Map<String, dynamic>.from(user);

        // ── PARSE PERSON 1 TRAITS ──────────────────────────────────
        final mergedTraits = defaultPartnerTraits();

        // Strategy 1: Try nested partner1Traits (ideal case)
        final backendTraits = Map<String, dynamic>.from(
          userMap['partner1Traits'] ?? {},
        );
        backendTraits.forEach((key, value) {
          if (mergedTraits.containsKey(key)) {
            if (key == 'bodyHair') {
              mergedTraits[key] = _parseBodyHairValue(value);
            } else {
              mergedTraits[key] = value.toString();
            }
          }
        });

        // Strategy 2 (THE FIX): Also parse FLAT fields from the response
        // because the PHP backend returns the same flat keys we saved
        _flatToLocalP1.forEach((flatKey, localKey) {
          if (userMap.containsKey(flatKey) && userMap[flatKey] != null) {
            final raw = userMap[flatKey];
            if (localKey == 'bodyHair') {
              mergedTraits[localKey] = _parseBodyHairValue(raw);
            } else {
              final strVal = raw.toString();
              if (strVal.isNotEmpty) {
                mergedTraits[localKey] = strVal;
              }
            }
          }
        });

        // Strategy 3: Also check 'data' wrapper for flat fields
        final innerData = data['data'] is Map ? Map<String, dynamic>.from(data['data']) : null;
        if (innerData != null) {
          _flatToLocalP1.forEach((flatKey, localKey) {
            if (innerData.containsKey(flatKey) && innerData[flatKey] != null) {
              final raw = innerData[flatKey];
              if (localKey == 'bodyHair') {
                mergedTraits[localKey] = _parseBodyHairValue(raw);
              } else {
                final strVal = raw.toString();
                if (strVal.isNotEmpty) {
                  mergedTraits[localKey] = strVal;
                }
              }
            }
          });
        }

        debugPrint('MERGED P1 TRAITS: $mergedTraits');

        // ── PARSE PERSON 1 LANGUAGES ───────────────────────────────
        final p1Langs = _parseLanguageList(
          userMap['partner1Languages'] ??
          userMap['person1_language_spoken'] ??
          innerData?['person1_language_spoken'] ??
          [],
        );

        // ── PARSE PERSON 2 (LINKED PARTNER) ────────────────────────
        final linked = userMap['partnerId'];
        Map<String, String> p2Traits = defaultPartnerTraits();
        List<String> p2Langs = [];
        Map<String, dynamic>? linkedMap;

        if (linked is Map) {
          linkedMap = Map<String, dynamic>.from(linked);

          // Try nested
          final lpTraits = Map<String, dynamic>.from(
            linkedMap['partner1Traits'] ?? {},
          );
          lpTraits.forEach((key, value) {
            if (p2Traits.containsKey(key)) {
              if (key == 'bodyHair') {
                p2Traits[key] = _parseBodyHairValue(value);
              } else {
                p2Traits[key] = value.toString();
              }
            }
          });

          // Try flat fields from linked partner object
          _flatToLocalP1.forEach((flatKey, localKey) {
            if (linkedMap!.containsKey(flatKey) && linkedMap[flatKey] != null) {
              final raw = linkedMap[flatKey];
              if (localKey == 'bodyHair') {
                p2Traits[localKey] = _parseBodyHairValue(raw);
              } else {
                final strVal = raw.toString();
                if (strVal.isNotEmpty) p2Traits[localKey] = strVal;
              }
            }
          });

          p2Langs = _parseLanguageList(
            linkedMap['partner1Languages'] ??
            linkedMap['person1_language_spoken'] ??
            [],
          );
        } else {
          // Try flat P2 fields from top-level response
          _flatToLocalP2.forEach((flatKey, localKey) {
            if (userMap.containsKey(flatKey) && userMap[flatKey] != null) {
              final raw = userMap[flatKey];
              if (localKey == 'bodyHair') {
                p2Traits[localKey] = _parseBodyHairValue(raw);
              } else {
                final strVal = raw.toString();
                if (strVal.isNotEmpty) p2Traits[localKey] = strVal;
              }
            }
          });
          p2Langs = _parseLanguageList(userMap['person2_language_spoken'] ?? []);
        }

        // Also check innerData for P2 flat fields
        if (innerData != null) {
          _flatToLocalP2.forEach((flatKey, localKey) {
            if (innerData.containsKey(flatKey) && innerData[flatKey] != null) {
              final raw = innerData[flatKey];
              if (localKey == 'bodyHair') {
                p2Traits[localKey] = _parseBodyHairValue(raw);
              } else {
                final strVal = raw.toString();
                if (strVal.isNotEmpty) p2Traits[localKey] = strVal;
              }
            }
          });
        }

        debugPrint('MERGED P2 TRAITS: $p2Traits');

        // ── PARSE INTERESTS ────────────────────────────────────────
        final mergedSwingers = Map<String, bool>.from(state.swingersOptions);
        final mergedHookup = Map<String, bool>.from(state.hookupOptions);

        // Strategy 1: Nested objects
        final backendSwingers = Map<String, dynamic>.from(
          userMap['swingersOptions'] ?? {},
        );
        backendSwingers.forEach((key, value) {
          if (mergedSwingers.containsKey(key)) {
            mergedSwingers[key] = value == true || value == '1' || value == 1;
          }
        });

        final backendHookup = Map<String, dynamic>.from(
          userMap['hookupOptions'] ?? {},
        );
        backendHookup.forEach((key, value) {
          if (mergedHookup.containsKey(key)) {
            mergedHookup[key] = value == true || value == '1' || value == 1;
          }
        });

        // Strategy 2 (THE FIX): Parse FLAT interest fields
        _flatSwingersFields.forEach((flatKey, localKey) {
          if (userMap.containsKey(flatKey)) {
            final val = userMap[flatKey];
            mergedSwingers[localKey] = val == true || val == '1' || val == 1;
          }
        });
        _flatHookupFields.forEach((flatKey, localKey) {
          if (userMap.containsKey(flatKey)) {
            final val = userMap[flatKey];
            mergedHookup[localKey] = val == true || val == '1' || val == 1;
          }
        });

        // Also check innerData for flat interest fields
        if (innerData != null) {
          _flatSwingersFields.forEach((flatKey, localKey) {
            if (innerData.containsKey(flatKey)) {
              final val = innerData[flatKey];
              mergedSwingers[localKey] = val == true || val == '1' || val == 1;
            }
          });
          _flatHookupFields.forEach((flatKey, localKey) {
            if (innerData.containsKey(flatKey)) {
              final val = innerData[flatKey];
              mergedHookup[localKey] = val == true || val == '1' || val == 1;
            }
          });
        }

        debugPrint('MERGED SWINGERS: $mergedSwingers');
        debugPrint('MERGED HOOKUP: $mergedHookup');

        final String userId = userMap['id']?.toString() ?? innerData?['id']?.toString() ?? '';
        final String username = userMap['username']?.toString() ?? innerData?['username']?.toString() ?? '';

        String person1Name = userMap['person1_name']?.toString() ?? 
                             userMap['single_full_name']?.toString() ?? 
                             userMap['couple_full_name_from']?.toString() ?? 
                             innerData?['person1_name']?.toString() ?? 
                             '';
        String person2Name = userMap['person2_name']?.toString() ?? 
                             userMap['couple_full_name_to']?.toString() ?? 
                             innerData?['person2_name']?.toString() ?? 
                             '';

        String aboutMe = userMap['aboutMe']?.toString() ??
            userMap['text']?.toString() ??
            innerData?['text']?.toString() ??
            '';

        String lookingFor = userMap['lookingFor']?.toString() ??
            userMap['comment']?.toString() ??
            innerData?['comment']?.toString() ??
            '';

        List<String> localP1Langs = List<String>.from(p1Langs);
        List<String> localP2Langs = List<String>.from(p2Langs);

        // ── FALLBACK FROM LOCAL CACHE ──────────────────────────────
        if (userId.isNotEmpty) {
          try {
            final prefs = await SharedPreferences.getInstance();
            final cacheKey = 'cached_profile_details_$userId';
            final cachedStr = prefs.getString(cacheKey);
            if (cachedStr != null && cachedStr.isNotEmpty) {
              final cachedMap = jsonDecode(cachedStr);
              if (cachedMap is Map<String, dynamic>) {
                debugPrint('Found cached profile details for user $userId: $cachedStr');
                
                void fallbackField(Map<String, String> traits, String traitKey, String cachedValueKey) {
                  final currentVal = traits[traitKey];
                  final cachedVal = cachedMap[cachedValueKey]?.toString();
                  if ((currentVal == null || currentVal.isEmpty || currentVal == ProfileOptions.notComfortableValue) &&
                      cachedVal != null && cachedVal.isNotEmpty) {
                    traits[traitKey] = cachedVal;
                  }
                }

                if (aboutMe.isEmpty && cachedMap['aboutMe'] != null) {
                  aboutMe = cachedMap['aboutMe'].toString();
                }
                if (lookingFor.isEmpty && cachedMap['lookingFor'] != null) {
                  lookingFor = cachedMap['lookingFor'].toString();
                }
                if (person1Name.isEmpty && cachedMap['person1Name'] != null) {
                  person1Name = cachedMap['person1Name'].toString();
                }
                if (person2Name.isEmpty && cachedMap['person2Name'] != null) {
                  person2Name = cachedMap['person2Name'].toString();
                }

                // Fallback for traits
                mergedTraits.forEach((key, val) {
                  fallbackField(mergedTraits, key, 'partner1_$key');
                });
                p2Traits.forEach((key, val) {
                  fallbackField(p2Traits, key, 'partner2_$key');
                });

                // Fallback for languages
                if (localP1Langs.isEmpty && cachedMap['partner1Languages'] != null) {
                  localP1Langs = List<String>.from(cachedMap['partner1Languages']);
                }
                if (localP2Langs.isEmpty && cachedMap['partner2Languages'] != null) {
                  localP2Langs = List<String>.from(cachedMap['partner2Languages']);
                }
              }
            }
          } catch (e) {
            debugPrint('Error merging local cache: $e');
          }
        }

        // ── APPLY ALL PARSED DATA ──────────────────────────────────
        state = state.copyWith(
          aboutMe: aboutMe,
          lookingFor: lookingFor,
          partner1: mergedTraits,
          partner1Languages: localP1Langs,
          swingersOptions: mergedSwingers,
          hookupOptions: mergedHookup,
          partner2: p2Traits,
          partner2Languages: localP2Langs,
          linkedPartner: linkedMap,
          profileType: userMap['profile_type']?.toString() ?? 'single',
          person1Name: person1Name,
          person2Name: person2Name,
          userId: userId,
          username: username,
        );

        debugPrint('✅ Profile loaded successfully');
      } else {
        debugPrint('⚠️ No usable user data found in response. Full data: $data');
        state = state.copyWith(
          loadError: 'Unexpected response format from server',
        );
      }
    } catch (e, stack) {
      debugPrint('❌ Error loading profile: $e');
      debugPrint(stack.toString());
      state = state.copyWith(
        loadError: 'Failed to load profile: ${e.toString().substring(0, (e.toString().length).clamp(0, 100))}',
      );
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> saveProfile() async {
    final String? token = await AuthService.getToken();
    if (token == null || token.isEmpty) {
      CustomSnackbar.show(
        'Error',
        'User token not found',
        isError: true,
      );
      return;
    }

    state = state.copyWith(isLoading: true);
    try {
      if (state.isProfileDetailsTab) {
        final success = await ProfileDetailsSaver.save(
          token: token,
          state: state,
        );

        if (success) {
          CustomSnackbar.show(
            'Success',
            'Profile updated successfully',
            isError: false,
          );

          // FIX #4: Reload profile from the API so the edit form shows
          // the latest saved data (instead of trying to refresh a separate
          // view provider that may not even be imported).
          await loadProfile();

          // Also refresh the home/view tab if the provider is available
          try {
            ref.read(viewSingleProfileProvider.notifier).fetchProfile();
          } catch (_) {
            debugPrint('⚠️ Could not refresh viewSingleProfileProvider (may not be registered)');
          }

          // Refresh other profile components
          try {
            ref.read(profileProvider.notifier).fetchProfile();
          } catch (_) {}

          // Redirect to the home tab after saving
          ref.read(profileTabProvider.notifier).state = 0;
        } else {
          CustomSnackbar.show(
            'Error',
            'Failed to update profile. Check console logs for details.',
            isError: true,
          );
        }
      } else {
        // INTERESTS TAB
        final success = await ProfileInterestsSaver.save(
          token: token,
          state: state,
        );

        if (success) {
          CustomSnackbar.show(
            'Success',
            'Interests saved successfully',
            isError: false,
          );

          // Reload to confirm data was persisted
          await loadProfile();

          try {
            ref.read(viewSingleProfileProvider.notifier).fetchProfile();
          } catch (_) {
            debugPrint('⚠️ Could not refresh viewSingleProfileProvider');
          }

          // Refresh other profile components
          try {
            ref.read(profileProvider.notifier).fetchProfile();
          } catch (_) {}

          // Redirect to the home tab after saving
          ref.read(profileTabProvider.notifier).state = 0;
        } else {
          CustomSnackbar.show(
            'Error',
            'Failed to save interests. Check console logs for details.',
            isError: true,
          );
        }
      }
    } catch (e) {
      debugPrint('Error saving: $e');
      CustomSnackbar.show(
        'Error',
        'Failed to save: $e',
        isError: true,
      );
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  // ==================== UPDATE METHODS (unchanged) ====================

  void toggleProfileTab(bool isProfile) {
    state = state.copyWith(isProfileDetailsTab: isProfile);
  }

  void toggleSwingersExpanded() {
    state = state.copyWith(isSwingersExpanded: !state.isSwingersExpanded);
  }

  void toggleHookupExpanded() {
    state = state.copyWith(isHookupExpanded: !state.isHookupExpanded);
  }

  void updateSwingersOption(String label, bool value) {
    final newOptions = Map<String, bool>.from(state.swingersOptions);
    newOptions[label] = value;
    state = state.copyWith(swingersOptions: newOptions);
  }

  void updateHookupOption(String label, bool value) {
    final newOptions = Map<String, bool>.from(state.hookupOptions);
    newOptions[label] = value;
    state = state.copyWith(hookupOptions: newOptions);
  }

  void updateAboutMe(String value) {
    state = state.copyWith(aboutMe: value);
  }

  void updateLookingFor(String value) {
    state = state.copyWith(lookingFor: value);
  }

  void updatePartner1(String key, String value) {
    final newPartner = Map<String, String>.from(state.partner1);
    newPartner[key] = value;
    state = state.copyWith(partner1: newPartner);
  }

  void updatePartner2(String key, String value) {
    final newPartner = Map<String, String>.from(state.partner2);
    newPartner[key] = value;
    state = state.copyWith(partner2: newPartner);
  }

  void updatePartner1Languages(List<String> langs) {
    state = state.copyWith(partner1Languages: langs);
  }

  void updatePartner2Languages(List<String> langs) {
    state = state.copyWith(partner2Languages: langs);
  }
}

final profileEditProvider =
    NotifierProvider<ProfileEditNotifier, ProfileEditState>(
      ProfileEditNotifier.new,
    );

// ==================== WIDGET + ALL UI CODE ====================

class MyProfileEditTab extends ConsumerWidget {
  const MyProfileEditTab({super.key});

  static const List<String> languageOptions = [
    'English', 'Hindi', 'German', 'French', 'Spanish', 'Italian',
    'Portuguese', 'Chinese (Mandarin)', 'Japanese', 'Korean', 'Russian',
    'Arabic', 'Bengali', 'Urdu', 'Turkish', 'Dutch', 'Swedish', 'Polish',
    'Greek', 'Hebrew', 'Thai', 'Vietnamese', 'Indonesian', 'Malay', 'Filipino',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileState = ref.watch(profileEditProvider);
    final notifier = ref.read(profileEditProvider.notifier);

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(profileProvider.notifier).fetchProfile();
      },
      color: Colors.pink,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double width = constraints.maxWidth;
            final int columns = width >= 900 ? 3 : (width >= 560 ? 2 : 1);
            final double optionWidth = (width - (columns - 1) * 10 - 20) / columns;

            return Container(
              width: double.infinity,
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height * 0.62,
              ),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE8E0F2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              // Loading indicator
              if (profileState.isLoading)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: LinearProgressIndicator(color: Colors.pink),
                ),

              // FIX #6: Show load error in UI if present
              if (profileState.loadError != null && profileState.loadError!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: Colors.red.shade700, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            profileState.loadError!,
                            style: TextStyle(color: Colors.red.shade700, fontSize: 12),
                          ),
                        ),
                        InkWell(
                          onTap: () => notifier.loadProfile(),
                          child: Text(
                            'RETRY',
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              sectionHeader(profileState, notifier),
              const SizedBox(height: 16),

              if (profileState.isProfileDetailsTab)
                buildProfileDetailsContent(context, width, profileState, notifier)
              else
                buildInterestsContent(optionWidth, profileState, notifier),

              const SizedBox(height: 18),
              Center(
                child: SizedBox(
                  width: 170,
                  child: ElevatedButton(
                    onPressed: profileState.isLoading
                        ? null
                        : () => notifier.saveProfile(),
                    style: ElevatedButton.styleFrom(
                      elevation: 4,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: const Color(0xFF220027),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                    child: profileState.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            profileState.isProfileDetailsTab
                                ? 'Save Profile'
                                : 'Save Interest',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],
          ),
        );
      },
        ),
      ),
    );
  }

  // ==================== UI HELPER METHODS ====================

  Widget sectionHeader(ProfileEditState state, ProfileEditNotifier notifier) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF19001F), Color(0xFF490040)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => notifier.toggleProfileTab(false),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: !state.isProfileDetailsTab
                    ? const Color(0xFFFF2D87)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'INTERESTS',
                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const Spacer(),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => notifier.toggleProfileTab(true),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: state.isProfileDetailsTab
                    ? const Color(0xFFFF2D87)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'PROFILE DETAILS',
                style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildInterestsContent(
    double optionWidth,
    ProfileEditState state,
    ProfileEditNotifier notifier,
  ) {
    final isCouple = state.profileType.toLowerCase() == 'couple';
    final displayName = isCouple
        ? ((state.person1Name.isNotEmpty && state.person2Name.isNotEmpty)
            ? '${state.person1Name} & ${state.person2Name}'
            : (state.person1Name.isNotEmpty
                ? state.person1Name
                : (state.username.isNotEmpty ? state.username : 'Couple Profile')))
        : (state.person1Name.isNotEmpty
            ? state.person1Name
            : (state.username.isNotEmpty ? state.username : 'Single Profile'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(displayName,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 34, height: 1.05)),
        const SizedBox(height: 8),
        Text('What are you looking for? Select all that apply',
          style: TextStyle(color: Colors.grey[700], fontSize: 14, fontWeight: FontWeight.w500)),
        const SizedBox(height: 16),
        interestGroup(
          title: 'Swingers',
          expanded: state.isSwingersExpanded,
          onToggle: notifier.toggleSwingersExpanded,
          options: state.swingersOptions,
          optionWidth: optionWidth,
          onChanged: (label, value) => notifier.updateSwingersOption(label, value),
        ),
        const SizedBox(height: 12),
        interestGroup(
          title: 'Hookup / Meetup',
          expanded: state.isHookupExpanded,
          onToggle: notifier.toggleHookupExpanded,
          options: state.hookupOptions,
          optionWidth: optionWidth,
          onChanged: (label, value) => notifier.updateHookupOption(label, value),
        ),
      ],
    );
  }

  Widget buildProfileDetailsContent(
    BuildContext context,
    double width,
    ProfileEditState state,
    ProfileEditNotifier notifier,
  ) {
    final bool stacked = width < 760;
    final bool isCouple = state.profileType.toLowerCase() == 'couple' || state.linkedPartner != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        textFieldLabel('INTRODUCE YOURSELF'),
        const SizedBox(height: 6),
        simpleTextField(
          label: 'About Me',
          initialValue: state.aboutMe,
          onChanged: notifier.updateAboutMe,
        ),
        const SizedBox(height: 10),
        textFieldLabel('LOOKING FOR'),
        const SizedBox(height: 6),
        simpleTextField(
          label: 'Looking For',
          initialValue: state.lookingFor,
          maxLines: 2,
          onChanged: notifier.updateLookingFor,
        ),
        const SizedBox(height: 14),
        const Center(
          child: Text('About Yourselves',
            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 12),
        if (isCouple)
          stacked
              ? Column(
                  children: [
                    partnerPanel(
                      context: context, title: 'Partner 1', data: state.partner1,
                      languages: state.partner1Languages,
                      onFieldChanged: notifier.updatePartner1,
                      onLanguagesChanged: notifier.updatePartner1Languages,
                      readOnly: false,
                    ),
                    const SizedBox(height: 12),
                    partnerPanel(
                      context: context, title: 'Partner 2', data: state.partner2,
                      languages: state.partner2Languages,
                      onFieldChanged: notifier.updatePartner2,
                      onLanguagesChanged: notifier.updatePartner2Languages,
                      readOnly: false,
                    ),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: partnerPanel(
                      context: context, title: 'Partner 1', data: state.partner1,
                      languages: state.partner1Languages,
                      onFieldChanged: notifier.updatePartner1,
                      onLanguagesChanged: notifier.updatePartner1Languages,
                      readOnly: false,
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: partnerPanel(
                      context: context, title: 'Partner 2', data: state.partner2,
                      languages: state.partner2Languages,
                      onFieldChanged: notifier.updatePartner2,
                      onLanguagesChanged: notifier.updatePartner2Languages,
                      readOnly: false,
                    )),
                  ],
                )
        else
          partnerPanel(
            context: context, title: 'Partner 1', data: state.partner1,
            languages: state.partner1Languages,
            onFieldChanged: notifier.updatePartner1,
            onLanguagesChanged: notifier.updatePartner1Languages,
            readOnly: false,
          ),
      ],
    );
  }

  Widget partnerPanel({
    required BuildContext context,
    required String title,
    required Map<String, String> data,
    required List<String> languages,
    required void Function(String, String) onFieldChanged,
    required void Function(List<String>) onLanguagesChanged,
    bool readOnly = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF19001F), Color(0xFF490040)],
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(title,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 10),
        dateOfBirthField(
          context: context, label: 'DATE OF BIRTH', data: data,
          keyName: 'dateOfBirth', onFieldChanged: onFieldChanged, readOnly: readOnly,
        ),
        heightInputField(data: data, onFieldChanged: onFieldChanged, readOnly: readOnly),
        weightInputField(data: data, onFieldChanged: onFieldChanged, readOnly: readOnly),
        profileOptionDropdownField('BODY TYPE', data, 'bodyType', ProfileOptions.bodyTypes, onFieldChanged, readOnly: readOnly),
        profileOptionDropdownField('ETHNIC BACKGROUND', data, 'ethnic', ProfileOptions.ethnicBackgrounds, onFieldChanged, readOnly: readOnly),
        profileOptionDropdownField('SEXUALITY', data, 'sexuality', ProfileOptions.sexualities, onFieldChanged, readOnly: readOnly),
        profileOptionDropdownField('RELATIONSHIP ORIENTATION', data, 'orientation', ProfileOptions.relationshipOrientations, onFieldChanged, readOnly: readOnly),
        profileOptionDropdownField('TATTOOS', data, 'tattoos', ProfileOptions.tattoos, onFieldChanged, readOnly: readOnly),
        profileOptionDropdownField('PIERCINGS', data, 'piercings', ProfileOptions.piercings, onFieldChanged, readOnly: readOnly),
        profileOptionDropdownField('SMOKING', data, 'smoking', ProfileOptions.smoking, onFieldChanged, readOnly: readOnly),
        profileOptionDropdownField('DRINKING', data, 'drinking', ProfileOptions.drinking, onFieldChanged, readOnly: readOnly),
        profileOptionDropdownField('BODY HAIR', data, 'bodyHair', ProfileOptions.bodyHair, onFieldChanged, readOnly: readOnly),
        languagesField(context, 'LANGUAGES SPOKEN', languages, onLanguagesChanged, readOnly: readOnly),
        profileOptionDropdownField('LOOKS IMPORTANCE', data, 'looks', ProfileOptions.importanceLevels, onFieldChanged, readOnly: readOnly),
        profileOptionDropdownField('INTELLIGENCE IMPORTANCE', data, 'intelligence', ProfileOptions.importanceLevels, onFieldChanged, readOnly: readOnly),
        profileOptionDropdownField('CIRCUMCISED', data, 'circumcised', ProfileOptions.circumcised, onFieldChanged, readOnly: readOnly),
      ],
    );
  }

  // ==================== REMAINING UI WIDGETS ====================

  Widget dateOfBirthField({
    required BuildContext context,
    required String label,
    required Map<String, String> data,
    required String keyName,
    required void Function(String, String) onFieldChanged,
    bool readOnly = false,
  }) {
    final currentValue = data[keyName] ?? '';
    String displayValue = currentValue.trim().isEmpty ? 'dd/mm/yyyy' : currentValue;
    if (RegExp(r'^\d{4}-\d{1,2}-\d{1,2}$').hasMatch(displayValue)) {
      final parts = displayValue.split('-');
      displayValue = '${parts[2].padLeft(2, '0')}/${parts[1].padLeft(2, '0')}/${parts[0]}';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          textFieldLabel(label),
          const SizedBox(height: 4),
          InkWell(
            onTap: readOnly ? null : () async {
              final now = DateTime.now();
              final parsedDate = parseProfileDate(currentValue);
              DateTime initialDate = parsedDate ?? DateTime(now.year - 18, now.month, now.day);
              if (initialDate.isAfter(now)) initialDate = now;
              if (initialDate.isBefore(DateTime(1900))) initialDate = DateTime(1900);

              final pickedDate = await showDatePicker(
                context: context,
                initialDate: initialDate,
                firstDate: DateTime(1900),
                lastDate: now,
              );
              if (pickedDate == null) return;
              onFieldChanged(keyName, formatProfileDate(pickedDate));
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 42,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: readOnly ? const Color(0xFFF9F9F9) : Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: readOnly ? const Color(0xFFF2F2F2) : const Color(0xFFE8E0F2),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      displayValue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: currentValue.trim().isEmpty ? Colors.grey[600] : Colors.black87,
                      ),
                    ),
                  ),
                  const Icon(Icons.calendar_today_outlined, size: 17, color: Colors.black87),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget heightInputField({
    required Map<String, String> data,
    required void Function(String, String) onFieldChanged,
    bool readOnly = false,
  }) {
    final selectedType = (data['heightType'] ?? '').trim().isEmpty ? null : data['heightType'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          textFieldLabel('HEIGHT'),
          const SizedBox(height: 2),
          Row(
            children: [
              unitRadioButton(label: 'FT', value: 'FT', groupValue: selectedType, readOnly: readOnly, onChanged: (value) => onFieldChanged('heightType', value)),
              const SizedBox(width: 18),
              unitRadioButton(label: 'CM', value: 'CM', groupValue: selectedType, readOnly: readOnly, onChanged: (value) => onFieldChanged('heightType', value)),
            ],
          ),
          const SizedBox(height: 4),
          TextFormField(
            key: ValueKey('height-$readOnly'),
            initialValue: data['height'] ?? '',
            readOnly: readOnly,
            onChanged: readOnly ? null : (value) => onFieldChanged('height', value),
             keyboardType: TextInputType.streetAddress,
            style: const TextStyle(fontSize: 12, color: Colors.black87),
            decoration: profileInputDecoration(hintText: "Ex. (5'7 OR 170)", readOnly: readOnly),
          ),
        ],
      ),
    );
  }

  Widget weightInputField({
    required Map<String, String> data,
    required void Function(String, String) onFieldChanged,
    bool readOnly = false,
  }) {
    final selectedType = (data['weightType'] ?? '').trim().isEmpty ? null : data['weightType'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          textFieldLabel('WEIGHT'),
          const SizedBox(height: 2),
          Row(
            children: [
              unitRadioButton(label: 'LBS', value: 'LBS', groupValue: selectedType, readOnly: readOnly, onChanged: (value) => onFieldChanged('weightType', value)),
              const SizedBox(width: 18),
              unitRadioButton(label: 'KG', value: 'KG', groupValue: selectedType, readOnly: readOnly, onChanged: (value) => onFieldChanged('weightType', value)),
            ],
          ),
          const SizedBox(height: 4),
          TextFormField(
            key: ValueKey('weight-$readOnly'),
            initialValue: data['weight'] ?? '',
            readOnly: readOnly,
            onChanged: readOnly ? null : (value) => onFieldChanged('weight', value),
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 12, color: Colors.black87),
            decoration: profileInputDecoration(hintText: 'Ex. (150 LBS OR 68 KG)', readOnly: readOnly),
          ),
        ],
      ),
    );
  }

  Widget unitRadioButton({
    required String label,
    required String value,
    required String? groupValue,
    required void Function(String) onChanged,
    bool readOnly = false,
  }) {
    return InkWell(
      onTap: readOnly ? null : () => onChanged(value),
      borderRadius: BorderRadius.circular(8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Radio<String>(
            value: value,
            groupValue: groupValue,
            onChanged: readOnly ? null : (selectedValue) { if (selectedValue != null) onChanged(selectedValue); },
            activeColor: const Color(0xFF5A002B),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF5A002B))),
        ],
      ),
    );
  }

  InputDecoration profileInputDecoration({required String hintText, bool readOnly = false}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(color: Colors.grey[600], fontSize: 12),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE8E0F2))),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: readOnly ? const Color(0xFFF2F2F2) : const Color(0xFFE8E0F2)),
      ),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Colors.black)),
      fillColor: readOnly ? const Color(0xFFF9F9F9) : Colors.white,
      filled: true,
    );
  }

  DateTime? parseProfileDate(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final text = value.trim();
    final dmyMatch = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(text);
    if (dmyMatch != null) {
      final day = int.tryParse(dmyMatch.group(1)!);
      final month = int.tryParse(dmyMatch.group(2)!);
      final year = int.tryParse(dmyMatch.group(3)!);
      if (day != null && month != null && year != null) return DateTime(year, month, day);
    }
    final isoMatch = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(text);
    if (isoMatch != null) {
      final year = int.tryParse(isoMatch.group(1)!);
      final month = int.tryParse(isoMatch.group(2)!);
      final day = int.tryParse(isoMatch.group(3)!);
      if (day != null && month != null && year != null) return DateTime(year, month, day);
    }
    return DateTime.tryParse(text);
  }

  String formatProfileDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    return '$day/$month/$year';
  }

  ProfileOption? findProfileOption(String? currentValue, List<ProfileOption> options) {
    if (currentValue == null || currentValue.trim().isEmpty) return null;
    final normalizedCurrent = normalize(currentValue);
    for (final option in options) {
      if (normalize(option.id) == normalizedCurrent ||
          normalize(option.value) == normalizedCurrent ||
          normalize(option.label) == normalizedCurrent) {
        return option;
      }
    }
    if (normalizedCurrent == normalize('Bisexual')) {
      return firstProfileOptionWhere(options, (e) => e.value == 'Bi-sexual');
    }
    if (normalizedCurrent == normalize('Occasionally')) {
      return firstProfileOptionWhere(options, (e) => e.value == 'Occasionally');
    }
    if (normalizedCurrent == normalize('Low')) {
      return firstProfileOptionWhere(options, (e) => e.value == 'Low Importance');
    }
    if (normalizedCurrent == normalize('Medium')) {
      return firstProfileOptionWhere(options, (e) => e.value == 'Medium Importance');
    }
    if (normalizedCurrent == normalize('High')) {
      return firstProfileOptionWhere(options, (e) => e.value == 'Very Important');
    }
    return null;
  }

  ProfileOption? firstProfileOptionWhere(List<ProfileOption> options, bool Function(ProfileOption) test) {
    for (final option in options) { if (test(option)) return option; }
    return null;
  }

  String normalize(String value) {
    return value.trim().toLowerCase().replaceAll('.', '').replaceAll('-', '').replaceAll('_', '').replaceAll(' ', '');
  }

  String? defaultProfileOptionValue(List<ProfileOption> options) {
    if (options.isEmpty) return null;
    for (final option in options) { if (option.id == 'not_comfortable') return option.value; }
    return options.first.value;
  }

  Widget profileOptionDropdownField(
    String label,
    Map<String, String> data,
    String key,
    List<ProfileOption> options,
    void Function(String, String) onFieldChanged, {
    bool readOnly = false,
  }) {
    final currentValue = data[key];
    final selectedOption = findProfileOption(currentValue, options);
    final validValue = selectedOption?.value ?? defaultProfileOptionValue(options);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          textFieldLabel(label),
          const SizedBox(height: 4),
          DropdownButtonFormField<String>(
            key: ValueKey('$label-$key-$readOnly'),
            initialValue: validValue,
            isExpanded: true,
            iconSize: 18,
            style: const TextStyle(fontSize: 12, color: Colors.black87, overflow: TextOverflow.ellipsis),
            items: options.map((option) {
              return DropdownMenuItem<String>(
                value: option.value,
                child: Text(option.label, maxLines: 1, overflow: TextOverflow.ellipsis),
              );
            }).toList(),
            selectedItemBuilder: (context) {
              return options.map((option) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Text(option.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                );
              }).toList();
            },
            onChanged: readOnly ? null : (value) { if (value != null) onFieldChanged(key, value); },
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE8E0F2))),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: readOnly ? const Color(0xFFF2F2F2) : const Color(0xFFE8E0F2)),
              ),
              fillColor: readOnly ? const Color(0xFFF9F9F9) : null,
              filled: readOnly,
            ),
          ),
        ],
      ),
    );
  }

  Widget simpleTextField({
    required String label,
    required String initialValue,
    required void Function(String) onChanged,
    int maxLines = 1,
    bool readOnly = false,
  }) {
    return TextFormField(
      // Stable key — do NOT include live value to avoid focus loss
      key: ValueKey('$label-$readOnly'),
      initialValue: initialValue,
      maxLines: maxLines,
      onChanged: onChanged,
      readOnly: readOnly,
      style: const TextStyle(fontSize: 12),
      decoration: InputDecoration(
        hintText: label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE8E0F2))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE8E0F2))),
      ),
    );
  }

  Widget textFieldLabel(String text) {
    return Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.2));
  }

  Widget languagesField(
    BuildContext context,
    String label,
    List<String> selectedValues,
    void Function(List<String>) onSaved, {
    bool readOnly = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          textFieldLabel(label),
          const SizedBox(height: 4),
          InkWell(
            onTap: readOnly ? null : () => openLanguageSelector(context, selectedValues, onSaved),
            borderRadius: BorderRadius.circular(8),
            child: InputDecorator(
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFE8E0F2))),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: readOnly ? const Color(0xFFF2F2F2) : const Color(0xFFE8E0F2)),
                ),
                fillColor: readOnly ? const Color(0xFFF9F9F9) : Colors.white,
                filled: true,
                suffixIcon: const Icon(Icons.arrow_drop_down, size: 18, color: Colors.black54),
              ),
              child: selectedValues.isEmpty
                  ? Text(ProfileOptions.notComfortableLabel, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.grey[600], fontSize: 12))
                  : Wrap(
                      spacing: 6, runSpacing: 6,
                      children: selectedValues.map((lang) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F4FF),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFD4DDF2)),
                        ),
                        child: Text(lang, style: const TextStyle(fontSize: 11)),
                      )).toList(),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> openLanguageSelector(
    BuildContext context,
    List<String> selectedValues,
    void Function(List<String>) onSaved,
  ) async {
    final temp = [...selectedValues];
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return SingleChildScrollView(
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Select Languages', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 10),
                      ...languageOptions.map((lang) => CheckboxListTile(
                        dense: true,
                        value: temp.contains(lang),
                        onChanged: (checked) {
                          setModalState(() {
                            if (checked == true) { if (!temp.contains(lang)) temp.add(lang); }
                            else { temp.remove(lang); }
                          });
                        },
                        title: Text(lang),
                        controlAffinity: ListTileControlAffinity.leading,
                      )),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () { onSaved(temp); Navigator.pop(context); },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF8D1C59),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Done'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget interestGroup({
    required String title,
    required bool expanded,
    required VoidCallback onToggle,
    required Map<String, bool> options,
    required double optionWidth,
    required void Function(String label, bool value) onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFECE4F4)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF19001F), Color(0xFF490040)]),
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(10),
                  bottom: expanded ? Radius.zero : const Radius.circular(10),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800, height: 1.0)),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: const Color(0xFFEACD71),
                    child: Icon(
                      expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                      size: 16, color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Wrap(
                spacing: 8, runSpacing: 8,
                children: options.entries.map((entry) => OptionChip(
                  label: entry.key, selected: entry.value, width: optionWidth,
                  onTap: () => onChanged(entry.key, !entry.value),
                )).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

// ==================== OPTION CHIP ====================

class OptionChip extends StatelessWidget {
  const OptionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.width,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: width,
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFF1EBF8)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w500)),
            ),
            Checkbox(
              value: selected,
              onChanged: (_) => onTap(),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              activeColor: const Color(0xFF47003D),
              side: const BorderSide(color: Color(0xFFE0D4EE)),
            ),
          ],
        ),
      ),
    );
  }
}
