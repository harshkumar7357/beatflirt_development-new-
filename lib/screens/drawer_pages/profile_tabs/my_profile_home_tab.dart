
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:beatflirt/core/services/token_services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:beatflirt/model/my_profile_model.dart';
import 'package:beatflirt/Api_services/api_service.dart';
import 'package:flutter_svg/flutter_svg.dart';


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

      final api = ApiService();
      final res = await api.getSingleUserProfile(token: token);

      if (res['status']?.toString() == '200' && res['data'] != null) {
        var data = ViewSingleProfileData.fromJson(
          Map<String, dynamic>.from(res['data'] as Map),
        );

        String? profileImgUrl;
        try {
          final imgRes = await api.getSingleUserProfileImage(token: token);

          if (imgRes['status']?.toString() == '200') {
            final imgList = imgRes['data'];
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
          errorMessage: 'Failed to load profile: ${res['message'] ?? res['status']}',
        );

        debugPrint('❌ Failed to load profile');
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
            const SizedBox(height: 16),
            _bottomInfo(data),
            // const SizedBox(height: 16),
            // ProfileSummaryPanels(data: data),
          ],
        ),
      ),
    );
  }

  bool _flag(ViewSingleProfileData data, String key) {
    switch (key) {
      case 'couple_male_female_swingers':
        return data.coupleMaleFemaleSwingers == '1';
      case 'couple_female_female_swingers':
        return data.coupleFemaleFemaleSwingers == '1';
      case 'couple_male_male_swingers':
        return data.coupleMaleMaleSwingers == '1';
      case 'couple_male_swingers':
        return data.coupleMaleSwingers == '1';
      case 'couple_female_swingers':
        return data.coupleFemaleSwingers == '1';
      case 'couple_transgender_swingers':
        return data.coupleTransgenderSwingers == '1';
      case 'couple_male_female_hookup_meetup':
        return data.coupleMaleFemaleHookupMeetup == '1';
      case 'couple_female_female_hookup_meetup':
        return data.coupleFemaleFemaleHookupMeetup == '1';
      case 'couple_male_male_hookup_meetup':
        return data.coupleMaleMaleHookupMeetup == '1';
      case 'couple_male_hookup_meetup':
        return data.coupleMaleHookupMeetup == '1';
      case 'couple_female_hookup_meetup':
        return data.coupleFemaleHookupMeetup == '1';
      case 'couple_transgender_hookup_meetup':
        return data.coupleTransgenderHookupMeetup == '1';
      default:
        return false;
    }
  }

  bool _hasAny(ViewSingleProfileData data, List<String> keys) => keys.any((k) => _flag(data, k));

  Widget _bottomInfo(ViewSingleProfileData data) {
    final showSwingers = _hasAny(data, const [
      'couple_male_female_swingers',
      'couple_female_female_swingers',
      'couple_male_male_swingers',
      'couple_male_swingers',
      'couple_female_swingers',
      'couple_transgender_swingers',
    ]);
    final showHookups = _hasAny(data, const [
      'couple_male_female_hookup_meetup',
      'couple_female_female_hookup_meetup',
      'couple_male_male_hookup_meetup',
      'couple_male_hookup_meetup',
      'couple_female_hookup_meetup',
      'couple_transgender_hookup_meetup',
    ]);
    final showBio = (data.text != null && data.text!.isNotEmpty) || (data.comment != null && data.comment!.isNotEmpty);

    if (!showSwingers && !showHookups && !showBio) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showSwingers)
            _interestBlock(data, 'Swingers', const {
              'couple_male_female_swingers': 'assets/icons/couple-logo.svg',
              'couple_female_female_swingers': 'assets/icons/female-logo.svg',
              'couple_male_male_swingers': 'assets/icons/male-logo.svg',
              'couple_male_swingers': 'assets/icons/single-male.svg',
              'couple_female_swingers': 'assets/icons/single-female.svg',
              'couple_transgender_swingers': 'assets/icons/transgender-logo.svg',
            }),
          if (showHookups)
            _interestBlock(data, 'HookUps/Meetups', const {
              'couple_male_female_hookup_meetup': 'assets/icons/couple-logo.svg',
              'couple_female_female_hookup_meetup': 'assets/icons/female-logo.svg',
              'couple_male_male_hookup_meetup': 'assets/icons/male-logo.svg',
              'couple_male_hookup_meetup': 'assets/icons/single-male.svg',
              'couple_female_hookup_meetup': 'assets/icons/single-female.svg',
              'couple_transgender_hookup_meetup': 'assets/icons/transgender-logo.svg',
            }),
          if (showBio) ...[
            const Text('Bio', style: TextStyle(color: Colors.black, fontSize: 24, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('${data.text ?? ''}\n${data.comment ?? ''}'.trim(), style: const TextStyle(color: Colors.black87, fontSize: 13, height: 1.35)),
          ],
        ],
      ),
    );
  }

  Widget _interestBlock(ViewSingleProfileData data, String title, Map<String, String> flags) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.black, fontSize: 24, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: flags.entries
                .where((entry) => _flag(data, entry.key))
                .map((entry) => SvgPicture.asset(
                      entry.value,
                      width: 24,
                      height: 24,
                      placeholderBuilder: (_) => const SizedBox(width: 24, height: 24),
                    ))
                .toList(),
          ),
        ],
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
    if (data.coupleMaleFemaleHookupMeetup == '1') {
      coupleTypes.add('HookUps/Meetups');
    }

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

