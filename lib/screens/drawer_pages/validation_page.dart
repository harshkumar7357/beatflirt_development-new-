
import 'dart:convert';

import 'package:beatflirt/single_user_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';


const String _webBase = 'https://beatflirtevent.com/';
const String _apiBase = 'https://app.beatflirtevent.com/App';
const String _apiAssetBase = 'https://app.beatflirtevent.com/assets/';

String _webAsset(String path) => '$_webBase$path';

String _resolveMediaUrl(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return '';
  if (value.startsWith('http://') || value.startsWith('https://')) {
    return value;
  }
  if (value.startsWith('//')) return 'https:$value';
  if (value.startsWith('assets/')) return '$_webBase$value';
  if (value.startsWith('/assets/')) return '$_webBase${value.substring(1)}';
  if (value.startsWith('/')) return 'https://app.beatflirtevent.com$value';
  return '$_apiAssetBase$value';
}

String _btoa(String value) => base64Encode(utf8.encode(value));

bool _okStatus(dynamic status) => status?.toString() == '200';

String _string(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  final s = value.toString();
  return s.isEmpty ? fallback : s;
}

int _int(dynamic value, [int fallback = 0]) {
  if (value == null) return fallback;
  if (value is int) return value;
  return int.tryParse(value.toString()) ?? fallback;
}

String _longDate(dynamic value) {
  final raw = _string(value);
  if (raw.isEmpty) return '';
  final date = DateTime.tryParse(raw);
  if (date == null) return raw;

  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

class BeatValidationApiException implements Exception {
  BeatValidationApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class BeatValidationApi {
  BeatValidationApi({
    required this.accessToken,
    required this.accessSign,
    http.Client? client,
    this.baseUrl = _apiBase,
  }) : _client = client ?? http.Client();

  final String accessToken;
  final String accessSign;
  final String baseUrl;
  final http.Client _client;

  Map<String, String> get _headers {
    final h = <String, String>{
      'Content-Type': 'application/json; charset=UTF-8',
      'Accept': 'application/json',
    };

    if (accessToken.isNotEmpty) {
      h['Access-Token'] = accessToken;
      h['access-token'] = accessToken;
      h['Authorization'] = 'Bearer $accessToken';
    }
    if (accessSign.isNotEmpty) {
      h['Access-Sign'] = accessSign;
    }

    return h;
  }

  Future<Map<String, dynamic>> _get(String path) async {
    final response = await _client.get(
      Uri.parse('$baseUrl$path'),
      headers: _headers,
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> _post(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final response = await _client.post(
      Uri.parse('$baseUrl$path'),
      headers: _headers,
      body: jsonEncode(body ?? <String, dynamic>{}),
    );
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw BeatValidationApiException(
        'HTTP ${response.statusCode}: ${response.reasonPhrase ?? 'Request failed'}',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;

    throw BeatValidationApiException('Unexpected API response');
  }

  /// Website API:
  /// POST /location/get_all_validation_data
  Future<List<ValidationUser>> getValidationData(
    ValidationFilter filter,
  ) async {
    final json = await _post(
      '/location/get_all_validation_data',
      filter.toJson(),
    );

    if (_okStatus(json['status'])) {
      final data = json['data'];

      if (data is List) {
        return data
            .map((e) => ValidationUser.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      return <ValidationUser>[];
    }

    final message = _string(json['message']);

    if (message.toLowerCase().contains('token')) {
      throw BeatValidationApiException(message);
    }

    return <ValidationUser>[];
  }

  /// Website API:
  /// POST /user/create_chat_room
  Future<void> createChatRoom({
    required String fromUser,
    required String toUser,
    required String lastLogin,
  }) async {
    final json = await _post('/user/create_chat_room', {
      'from_user': fromUser,
      'to_user': toUser,
      'last_login': lastLogin,
    });

    if (!_okStatus(json['status']) &&
        _string(json['message']).toLowerCase().contains('token')) {
      throw BeatValidationApiException(
        _string(json['message'], 'Unable to create chat room'),
      );
    }
  }

  /// Website shell API:
  /// POST /user/check_login_user_membership
  Future<String?> checkLoginUserMembership() async {
    final json = await _post('/user/check_login_user_membership');
    return json['membership_expire']?.toString();
  }

  /// Optional common count API:
  /// GET /notification/all_count
  Future<Map<String, dynamic>> notificationAllCount() {
    return _get('/notification/all_count');
  }
}

class ValidationFilter {
  const ValidationFilter({
    this.type = 'me',
    this.searchKeyword = '',
    this.locationText = '',
    this.lat = '0',
    this.lng = '0',
    this.city = '0',
    this.profileTypeArray = const <String>[],
  });

  /// me = Who did I validate?
  /// other = Who validated me
  final String type;
  final String searchKeyword;
  final String locationText;
  final String lat;
  final String lng;
  final String city;
  final List<String> profileTypeArray;

  ValidationFilter copyWith({
    String? type,
    String? searchKeyword,
    String? locationText,
    String? lat,
    String? lng,
    String? city,
    List<String>? profileTypeArray,
  }) {
    return ValidationFilter(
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

class ValidationUserImage {
  ValidationUserImage({
    required this.profileImage,
  });

  final String profileImage;

  factory ValidationUserImage.fromJson(Map<String, dynamic> json) {
    return ValidationUserImage(
      profileImage: _string(json['profile_image']),
    );
  }
}

class ValidationUserVideo {
  ValidationUserVideo({
    required this.video,
  });

  final String video;

  factory ValidationUserVideo.fromJson(Map<String, dynamic> json) {
    return ValidationUserVideo(
      video: _string(json['video']),
    );
  }
}

class ValidationUser {
  ValidationUser({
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
    required this.validateUsername,
    required this.validationDate,
    required this.message,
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

  final String validateUsername;
  final String validationDate;
  final String message;

  final List<ValidationUserImage> images;
  final List<ValidationUserVideo> videos;

  factory ValidationUser.fromJson(Map<String, dynamic> json) {
    final imageList = json['image'] is List ? json['image'] as List : const [];
    final videoList = json['video'] is List ? json['video'] as List : const [];

    return ValidationUser(
      raw: json,
      id: _string(json['id']),
      username: _string(json['username']),
      email: _string(json['email']),
      profileType: _string(json['profile_type']),
      genderProfileType: _string(json['gender_profile_type']),
      age: _string(json['age'], '21'),
      age2: _string(json['age2']),
      formattedAddress: _string(json['formatted_address']),
      totalDistance: _string(json['total_distance']),
      distance: _string(json['distance']),
      lastLogin: _string(json['last_login']),
      validateUsername: _string(json['validate_username']),
      validationDate: _longDate(json['validation_date']),
      message: _string(json['message']),
      images: imageList
          .whereType<Map>()
          .map(
            (e) => ValidationUserImage.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
      videos: videoList
          .whereType<Map>()
          .map(
            (e) => ValidationUserVideo.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList(),
    );
  }

  String get primaryImage {
    if (images.isEmpty) return '';
    return images.first.profileImage;
  }

  bool flag(String key) => raw[key]?.toString() == '1';
}

class ValidationPage extends StatefulWidget {
  const ValidationPage({
    super.key,
    this.api,
    this.accessToken,
    this.accessSign,
    this.loginUserId,
    this.membershipValue,
    this.autoCheckMembership = true,
    this.enforceMembershipLock = true,
    this.onOpenProfile,
    this.onOpenMessenger,
    this.onOpenMembership,
  });

  /// You can pass your API object directly,
  /// or pass token/sign and let this widget create the API service.
  final BeatValidationApi? api;

  final String? accessToken;
  final String? accessSign;
  final String? loginUserId;
  final String? membershipValue;

  final bool autoCheckMembership;

  /// Angular validation page shows real cards when membership storage is "Yes".
  /// If false, it shows the premium placeholder.
  final bool enforceMembershipLock;

  final void Function(BuildContext context, ValidationUser user)? onOpenProfile;
  final void Function(BuildContext context, ValidationUser user)?
      onOpenMessenger;
  final VoidCallback? onOpenMembership;

  @override
  State<ValidationPage> createState() => _ValidationPageState();
}

class _ValidationPageState extends State<ValidationPage> {
  static const Color _lightBg = Color(0xFFFFF4FA);
  static const Color _primary = Color(0xFF1D042A);
  static const Color _maroon = Color(0xFF560827);
  static const Color _pink = Color(0xFFE91E63);
  static const Color _navy = Color(0xFF06032C);

  BeatValidationApi? _api;

  ValidationFilter _filter = const ValidationFilter();

  List<ValidationUser> _items = <ValidationUser>[];

  bool _booting = true;
  bool _loading = false;

  String? _error;

  String _loginUserId = '';
  String _membershipValue = '';

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  bool get _cardsLocked {
    if (!widget.enforceMembershipLock) return false;
    return _membershipValue == 'Yes';
  }

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final token = widget.accessToken ??
          prefs.getString('Access-Token') ??
          prefs.getString('access_token') ??
          prefs.getString('accessToken') ??
          prefs.getString('token') ??
          prefs.getString('auth_token') ??
          '';

      final sign = widget.accessSign ??
          prefs.getString('Access-Sign') ??
          prefs.getString('access_sign') ??
          prefs.getString('accessSign') ??
          prefs.getString('sign') ??
          '';

      _loginUserId = widget.loginUserId ??
          prefs.getString('user-id') ??
          prefs.getString('user_id') ??
          '';

      _membershipValue = widget.membershipValue ??
          prefs.getString('membership') ??
          prefs.getString('membership_expire') ??
          prefs.getString('membershipValue') ??
          '';

      _api = widget.api ??
          BeatValidationApi(
            accessToken: token,
            accessSign: sign,
          );

      if (widget.autoCheckMembership &&
          token.isNotEmpty &&
          sign.isNotEmpty) {
        final membershipExpire = await _api!.checkLoginUserMembership();

        if (membershipExpire != null) {
          _membershipValue = membershipExpire;
          await prefs.setString('membership', membershipExpire);
        }
      }

      if (!mounted) return;

      setState(() {
        _booting = false;
      });

      await _loadValidations();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _booting = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _loadValidations() async {
    final api = _api;
    if (api == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await api.getValidationData(_filter);

      if (!mounted) return;

      setState(() {
        _items = data;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  Future<void> _chat(ValidationUser user) async {
    final api = _api;
    if (api == null) return;

    setState(() {
      _loading = true;
    });

    try {
      await api.createChatRoom(
        fromUser: _loginUserId,
        toUser: user.id,
        lastLogin: user.lastLogin,
      );

      if (!mounted) return;

      if (widget.onOpenMessenger != null) {
        widget.onOpenMessenger!(context, user);
      } else {
        Navigator.pushNamed(
          context,
          '/messenger',
          arguments: {
            'userid': _btoa(user.email),
          },
        );
      }
    } catch (e) {
      _snack(e.toString(), error: true);
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _openProfile(ValidationUser user) {
    if (widget.onOpenProfile != null) {
      widget.onOpenProfile!(context, user);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BeatSingleUserProfileScreen(
          userId: user.id,
          accessToken: widget.accessToken,
          accessSign: widget.accessSign,
          loginUserId: _loginUserId,
        ),
      ),
    );
  }

  Future<void> _openFilterSheet() async {
    _searchController.text = _filter.searchKeyword;
    _locationController.text = _filter.locationText;

    var draft = _filter;
    var resolvingLocation = false;

    final result = await showModalBottomSheet<ValidationFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> submit() async {
              setModalState(() {
                resolvingLocation = true;
              });

              var lat = '0';
              var lng = '0';
              var city = '0';

              final locationText = _locationController.text.trim();

              if (locationText.isNotEmpty) {
                try {
                  final locations = await locationFromAddress(locationText);

                  if (locations.isNotEmpty) {
                    lat = locations.first.latitude.toString();
                    lng = locations.first.longitude.toString();
                    city = locationText;
                  }
                } catch (_) {
                  lat = '0';
                  lng = '0';
                  city = '0';
                }
              }

              if (!mounted) return;

              Navigator.pop(
                context,
                draft.copyWith(
                  searchKeyword: _searchController.text.trim(),
                  locationText: locationText,
                  lat: lat,
                  lng: lng,
                  city: city,
                ),
              );
            }

            Widget radio(String label, String value) {
              return InkWell(
                onTap: () {
                  setModalState(() {
                    draft = draft.copyWith(type: value);
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Radio<String>(
                        value: value,
                        groupValue: draft.type,
                        activeColor: Colors.white,
                        fillColor: MaterialStateProperty.all(Colors.white),
                        onChanged: (v) {
                          setModalState(() {
                            draft = draft.copyWith(type: v);
                          });
                        },
                      ),
                      Expanded(
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            Widget checkbox(String label, String value, Color dotColor) {
              final checked = draft.profileTypeArray.contains(value);

              return InkWell(
                onTap: () {
                  final next = List<String>.from(draft.profileTypeArray);

                  if (checked) {
                    next.remove(value);
                  } else {
                    next.add(value);
                  }

                  setModalState(() {
                    draft = draft.copyWith(
                      profileTypeArray: next.toSet().toList(),
                    );
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Checkbox(
                        value: checked,
                        activeColor: Colors.white,
                        checkColor: _maroon,
                        side: const BorderSide(color: Colors.white),
                        onChanged: (v) {
                          final next = List<String>.from(
                            draft.profileTypeArray,
                          );

                          if (v == true) {
                            next.add(value);
                          } else {
                            next.remove(value);
                          }

                          setModalState(() {
                            draft = draft.copyWith(
                              profileTypeArray: next.toSet().toList(),
                            );
                          });
                        },
                      ),
                      Text(
                        label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [_maroon, _navy],
                  ),
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(18),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 42,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: Colors.white54,
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                        radio('Who did I validate?', 'me'),
                        radio('Who validated me', 'other'),
                        const Divider(color: Colors.white54),
                        checkbox('Couples', 'Couple', Colors.red),
                        checkbox('Females', 'Female', Colors.pink),
                        checkbox('Males', 'Male', Colors.orange),
                        checkbox('Transgenders', 'Transgender', Colors.yellow),
                        const SizedBox(height: 8),
                        _filterTextField(
                          _searchController,
                          'Search Username...',
                        ),
                        const SizedBox(height: 8),
                        _filterTextField(
                          _locationController,
                          'Search Location...',
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          onPressed: resolvingLocation ? null : submit,
                          child: resolvingLocation
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Ok',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (result != null) {
      setState(() {
        _filter = result;
      });

      await _loadValidations();
    }
  }

  Widget _filterTextField(
    TextEditingController controller,
    String hint,
  ) {
    return TextField(
      controller: controller,
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // title: _header(),
        title:  RichText(
            text: TextSpan(
              text: 'Validations ',
              style: const TextStyle(
                color: _primary,
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
              children: [
                if (_items.isNotEmpty)
                  TextSpan(
                    text: '(${_items.length})',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black,size:20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      backgroundColor: _lightBg,
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              onRefresh: _loadValidations,
              color: _maroon,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _header(),
                  if (_booting)
                    const Padding(
                      padding: EdgeInsets.only(top: 80),
                      child: Center(
                        child: CircularProgressIndicator(color: _maroon),
                      ),
                    )
                  else if (_error != null) ...[
                    _errorBox(_error!),
                  ] else if (_items.isEmpty && !_loading) ...[
                    _noData(),
                  ] else ...[
                    const SizedBox(height: 16),
                    _validationGrid(),
                  ],
                ],
              ),
            ),
            if (_loading && !_booting)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: Colors.black.withOpacity(0.04),
                    alignment: Alignment.topCenter,
                    padding: const EdgeInsets.only(top: 8),
                    child: const LinearProgressIndicator(
                      minHeight: 3,
                      color: _maroon,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      // mainAxisAlignment: MainAxisAlignment.spaceBetween,
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Flexible(
        //   child: RichText(
        //     text: TextSpan(
        //       text: 'Validations ',
        //       style: const TextStyle(
        //         color: _primary,
        //         fontSize: 26,
        //         fontWeight: FontWeight.w600,
        //       ),
        //       children: [
        //         if (_items.isNotEmpty)
        //           TextSpan(
        //             text: '(${_items.length})',
        //             style: const TextStyle(
        //               fontSize: 18,
        //               fontWeight: FontWeight.w600,
        //             ),
        //           ),
        //       ],
        //     ),
        //   ),
        // ),
        InkWell(
          onTap: _openFilterSheet,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: SvgPicture.network(
              _webAsset('assets/img/icons/filter.svg'),
              width: 20,
              height: 20,
              placeholderBuilder: (_) {
                return const Icon(
                  Icons.filter_alt,
                  size: 20,
                  color: _maroon,
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _validationGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 920
            ? 4
            : width >= 620
                ? 2
                : 1;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 18,
            mainAxisSpacing: 20,
            mainAxisExtent: 505,
          ),
          itemBuilder: (context, index) {
            if (_cardsLocked) return _lockedCard();
            return _validationCard(_items[index]);
          },
        );
      },
    );
  }

  Widget _validationCard(ValidationUser user) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        GestureDetector(
          onTap: () => _openProfile(user),
          child: Container(
            margin: const EdgeInsets.only(top: 60),
            height: 425,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_maroon, _navy],
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x4D000000),
                  blurRadius: 40,
                  offset: Offset(0, 20),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 64, 16, 12),
              child: Column(
                children: [
                  InkWell(
                    onTap: () => _openProfile(user),
                    child: Text(
                      user.username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    user.age2.isNotEmpty
                        ? 'Age ${user.age} | ${user.age2}'
                        : 'Age ${user.age}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _genderIcons(user),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _pink,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      user.genderProfileType,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _locationLine(user),
                  const SizedBox(height: 10),
                  if (_loginUserId != user.id)
                    InkWell(
                      onTap: () => _chat(user),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.network(
                          _webAsset('assets/img/icons/chat.jpg'),
                          width: 30,
                          height: 30,
                          errorBuilder: (_, __, ___) {
                            return const Icon(
                              Icons.chat_bubble,
                              color: Colors.white,
                            );
                          },
                        ),
                      ),
                    ),
                  const Spacer(),
                  _validationInfo(user),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          child: GestureDetector(
            onTap: () => _openProfile(user),
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _pink,
                  width: 4,
                ),
                color: Colors.white,
              ),
              clipBehavior: Clip.antiAlias,
              child: _networkImage(
                user.primaryImage,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _validationInfo(ValidationUser user) {
    return Column(
      children: [
        if (user.validateUsername.isNotEmpty ||
            user.validationDate.isNotEmpty)
          Text.rich(
            TextSpan(
              text: 'By ',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
              ),
              children: [
                TextSpan(
                  text: user.validateUsername,
                  style: const TextStyle(
                    color: Color(0xFFD05473),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextSpan(
                  text:
                      user.validationDate.isNotEmpty ? ' ${user.validationDate}' : '',
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        const SizedBox(height: 8),
        if (user.message.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: _maroon,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              user.message,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }

  Widget _lockedCard() {
    return GestureDetector(
      onTap: _showMembershipDialog,
      child: Container(
        margin: const EdgeInsets.only(top: 60),
        height: 425,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_maroon, _navy],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x4D000000),
              blurRadius: 40,
              offset: Offset(0, 20),
            ),
          ],
        ),
        child: Center(
          child: Container(
            width: 240,
            height: 300,
            padding: const EdgeInsets.all(20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.network(
                _webAsset('assets/img/celebrity/bg-logo.jpg'),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return const Icon(
                    Icons.lock,
                    color: Colors.white,
                    size: 54,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _genderIcons(ValidationUser user) {
    final icons = <String>[];

    if (user.flag('couple_male_female_swingers')) {
      icons.add('assets/img/icons/couple-logo.svg');
    }
    if (user.flag('couple_female_female_swingers')) {
      icons.add('assets/img/icons/female-logo.svg');
    }
    if (user.flag('couple_male_male_swingers')) {
      icons.add('assets/img/icons/male-logo.svg');
    }
    if (user.flag('couple_male_swingers')) {
      icons.add('assets/img/icons/single-male.svg');
    }
    if (user.flag('couple_female_swingers')) {
      icons.add('assets/img/icons/single-female.svg');
    }
    if (user.flag('couple_transgender_swingers')) {
      icons.add('assets/img/icons/transgender-logo.svg');
    }

    if (icons.isEmpty) return const SizedBox(height: 20);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: icons.map((path) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: SvgPicture.network(
            _webAsset(path),
            width: 20,
            height: 20,
            placeholderBuilder: (_) {
              return const SizedBox(width: 20, height: 20);
            },
          ),
        );
      }).toList(),
    );
  }

  Widget _locationLine(ValidationUser user) {
    final distanceText = '${user.totalDistance} ${user.distance}'.trim();

    final parts = <String>[
      if (user.formattedAddress.isNotEmpty) user.formattedAddress,
      if (distanceText.isNotEmpty) distanceText,
    ];

    final text = parts.join(' | ');

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.location_on,
          color: Colors.white,
          size: 20,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text.trim(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _networkImage(
    String rawUrl, {
    BoxFit fit = BoxFit.cover,
  }) {
    final url = _resolveMediaUrl(rawUrl);

    if (url.isEmpty) {
      return Container(
        color: Colors.white,
        alignment: Alignment.center,
        child: const Icon(
          Icons.person,
          color: _maroon,
          size: 46,
        ),
      );
    }

    return Image.network(
      url,
      fit: fit,
      errorBuilder: (_, __, ___) {
        return Container(
          color: Colors.white,
          alignment: Alignment.center,
          child: const Icon(
            Icons.person,
            color: _maroon,
            size: 46,
          ),
        );
      },
      loadingBuilder: (context, child, loading) {
        if (loading == null) return child;

        return const Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: _maroon,
          ),
        );
      },
    );
  }

  Widget _errorBox(String message) {
    return Container(
      margin: const EdgeInsets.only(top: 30),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 42,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black87),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: _loadValidations,
            style: ElevatedButton.styleFrom(
              backgroundColor: _maroon,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _noData() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 30),
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 80,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 30,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: const BoxDecoration(
              color: Color(0x1A01529C),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_off_outlined,
              size: 62,
              color: _maroon,
            ),
          ),
          const SizedBox(height: 25),
          const Text(
            'No Validations',
            style: TextStyle(
              color: _primary,
              fontWeight: FontWeight.w600,
              fontSize: 24,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            "It looks like you don't have any validations at the moment. Why not explore and find some interesting people?",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF777777),
              fontSize: 16,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  void _showMembershipDialog() {
    showDialog<void>(
      context: context,
      builder: (_) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_maroon, _navy],
              ),
            ),
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Beat Flirt Team!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '"You have not purchased a Beat Flirt membership plan. Buy membership"',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _maroon,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    Navigator.pop(context);

                    if (widget.onOpenMembership != null) {
                      widget.onOpenMembership!();
                    } else {
                      Navigator.pushNamed(context, '/membership');
                    }
                  },
                  child: const Text('Purchase'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}