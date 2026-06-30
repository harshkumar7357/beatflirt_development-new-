
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String _apiBase = 'https://app.beatflirtevent.com/App';

bool _ok(dynamic status) => status?.toString() == '200';

int _asInt(dynamic value, [int fallback = 0]) {
  if (value == null) return fallback;
  if (value is int) return value;
  return int.tryParse(value.toString()) ?? fallback;
}

bool _asBool(dynamic value) => value == true || value?.toString() == '1';

String _asString(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  final s = value.toString();
  return s.isEmpty ? fallback : s;
}

class BeatPrivacyApiException implements Exception {
  BeatPrivacyApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class PrivacySettingsData {
  PrivacySettingsData({
    this.profileShowEveryoneOrFriend = 1,
    this.profileShowCountries = false,
    this.profileShowCountriesLat = '',
    this.profileShowCountriesLng = '',
    this.showAge = true,
    this.showGender = true,
    this.showLocation = true,
    this.showRelationship = true,
    this.showInterestsPreferences = true,
    this.showLanguagePreferences = true,
    this.showProfileImage = true,
    this.showSearchResult = true,
    this.showOnlineStatus = true,
    this.showActivityVisitCommentsLike = true,
    this.showAppearInSearchResults = true,
    this.showProfileChatMessage = 1,
    this.showNotificationNewMessage = true,
    this.showNotificationLike = true,
    this.showNotificationValidation = true,
    this.showNotificationFriendRequest = true,
  });

  /// 1 = Public / everyone, 0 = Friends/Connections only
  int profileShowEveryoneOrFriend;
  bool profileShowCountries;
  String profileShowCountriesLat;
  String profileShowCountriesLng;

  bool showAge;
  bool showGender;
  bool showLocation;
  bool showRelationship;
  bool showInterestsPreferences;
  bool showLanguagePreferences;
  bool showProfileImage;
  bool showSearchResult;
  bool showOnlineStatus;
  bool showActivityVisitCommentsLike;
  bool showAppearInSearchResults;

  /// 1 = anyone can message me, 2 = friends/connections only
  int showProfileChatMessage;

  bool showNotificationNewMessage;
  bool showNotificationLike;
  bool showNotificationValidation;
  bool showNotificationFriendRequest;

  factory PrivacySettingsData.fromJson(Map<String, dynamic> json) {
    return PrivacySettingsData(
      profileShowEveryoneOrFriend: _asInt(json['profile_show_everyone_or_friend'], 1),
      profileShowCountries: _asBool(json['profile_show_countries']),
      profileShowCountriesLat: _asString(json['profile_show_countries_lat']),
      profileShowCountriesLng: _asString(json['profile_show_countries_lng']),
      showAge: _asBool(json['show_age']),
      showGender: _asBool(json['show_gender']),
      showLocation: _asBool(json['show_location']),
      showRelationship: _asBool(json['show_relationship']),
      showInterestsPreferences: _asBool(json['show_interests_preferences']),
      showLanguagePreferences: _asBool(json['show_language_preferences']),
      showProfileImage: _asBool(json['show_profile_image']),
      showSearchResult: _asBool(json['show_search_result']),
      showOnlineStatus: _asBool(json['show_online_status']),
      showActivityVisitCommentsLike: _asBool(json['show_activity_visit_comments_like']),
      showAppearInSearchResults: _asBool(json['show_appear_in_search_results']),
      showProfileChatMessage: _asInt(json['show_profile_chat_message'], 1),
      showNotificationNewMessage: _asBool(json['show_notification_new_message']),
      showNotificationLike: _asBool(json['show_notification_like']),
      showNotificationValidation: _asBool(json['show_notification_validation']),
      showNotificationFriendRequest: _asBool(json['show_notification_friend_request']),
    );
  }

  Map<String, dynamic> toUpdateJson() {
    int b(bool value) => value ? 1 : 0;

    return {
      'profile_show_everyone_or_friend': profileShowEveryoneOrFriend,
      'profile_show_countries': b(profileShowCountries),
      'profile_show_countries_lat': profileShowCountriesLat,
      'profile_show_countries_lng': profileShowCountriesLng,
      'show_age': b(showAge),
      'show_gender': b(showGender),
      'show_location': b(showLocation),
      'show_relationship': b(showRelationship),
      'show_interests_preferences': b(showInterestsPreferences),
      'show_language_preferences': b(showLanguagePreferences),
      'show_profile_image': b(showProfileImage),
      'show_search_result': b(showSearchResult),
      'show_online_status': b(showOnlineStatus),
      'show_activity_visit_comments_like': b(showActivityVisitCommentsLike),
      'show_appear_in_search_results': b(showAppearInSearchResults),

      // These 3 keys are included by the website update payload even though
      // the current UI uses show_profile_chat_message radio buttons.
      'show_chat_message_everyone': showProfileChatMessage == 1 ? 1 : 0,
      'show_chat_message_friend_connections': showProfileChatMessage == 2 ? 1 : 0,
      'show_chat_message_friend_od_friend': 0,

      'show_notification_new_message': b(showNotificationNewMessage),
      'show_notification_like': b(showNotificationLike),
      'show_notification_validation': b(showNotificationValidation),
      'show_notification_friend_request': b(showNotificationFriendRequest),
      'show_profile_chat_message': showProfileChatMessage,
    };
  }
}

class BeatPrivacyApi {
  BeatPrivacyApi({
    required this.accessToken,
    required this.accessSign,
    this.baseUrl = _apiBase,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String accessToken;
  final String accessSign;
  final String baseUrl;
  final http.Client _client;

  Map<String, String> get _headers {
    return {
      'Content-Type': 'application/json; charset=UTF-8',
      'Accept': 'application/json',
      if (accessToken.isNotEmpty) 'Access-Token': accessToken,
      if (accessSign.isNotEmpty) 'Access-Sign': accessSign,
    };
  }

  Future<Map<String, dynamic>> _decode(http.Response response) async {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw BeatPrivacyApiException('HTTP ${response.statusCode}: ${response.reasonPhrase ?? 'Request failed'}');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;
    throw BeatPrivacyApiException('Unexpected API response');
  }

  /// Website API: GET /user/privacy_details
  Future<PrivacySettingsData> getPrivacyDetails() async {
    final response = await _client.get(
      Uri.parse('$baseUrl/user/privacy_details'),
      headers: _headers,
    );
    final json = await _decode(response);
    if (_ok(json['status']) && json['data'] is Map) {
      return PrivacySettingsData.fromJson(Map<String, dynamic>.from(json['data'] as Map));
    }
    throw BeatPrivacyApiException(_asString(json['message'], 'Unable to load privacy settings'));
  }

  /// Website API: POST /user/update_privacy
  Future<String> updatePrivacy(PrivacySettingsData data) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/user/update_privacy'),
      headers: _headers,
      body: jsonEncode(data.toUpdateJson()),
    );
    final json = await _decode(response);
    final message = _asString(json['message'], _ok(json['status']) ? 'Success' : 'Request failed');
    if (!_ok(json['status'])) throw BeatPrivacyApiException(message);
    return message;
  }
}

class PrivacySettingsPage extends StatefulWidget {
  const PrivacySettingsPage({
    super.key,
    this.api,
    this.accessToken,
    this.accessSign,
  });

  final BeatPrivacyApi? api;
  final String? accessToken;
  final String? accessSign;

  @override
  State<PrivacySettingsPage> createState() => _PrivacySettingsPageState();
}

class _PrivacySettingsPageState extends State<PrivacySettingsPage> {
  static const Color _lightBg = Color(0xFFFFF4FA);
  static const Color _primary = Color(0xFF1D042A);
  static const Color _maroon = Color(0xFF560827);
  static const Color _navy = Color(0xFF06032C);
  static const Color _pink = Color(0xFFE91E63);

  BeatPrivacyApi? _api;
  PrivacySettingsData? _settings;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    _api = widget.api ??
        BeatPrivacyApi(
          accessToken: widget.accessToken ??
              prefs.getString('Access-Token') ??
              prefs.getString('auth_token') ??
              prefs.getString('token') ??
              '',
          accessSign: widget.accessSign ??
              prefs.getString('Access-Sign') ??
              prefs.getString('sign') ??
              '',
        );
    await _loadPrivacy();
  }

  Future<void> _loadPrivacy() async {
    final api = _api;
    if (api == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await api.getPrivacyDetails();
      if (!mounted) return;
      setState(() => _settings = data);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _savePrivacy() async {
    final api = _api;
    final settings = _settings;
    if (api == null || settings == null) return;
    setState(() => _saving = true);
    try {
      final message = await api.updatePrivacy(settings);
      _snack(message);
      await _loadPrivacy();
    } catch (e) {
      _snack(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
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

  void _mutate(void Function(PrivacySettingsData s) update) {
    final s = _settings;
    if (s == null) return;
    setState(() => update(s));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:AppBar(
        title: const Text('Privacy Settings',style:TextStyle(fontSize:22)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: _primary,size:20),
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: _lightBg,
        elevation: 0,
        surfaceTintColor: _lightBg,
      ),
      backgroundColor: _lightBg,
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              color: _maroon,
              onRefresh: _loadPrivacy,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // const Text(
                  //   'Privacy Settings',
                  //   style: TextStyle(color: _primary, fontSize: 28, fontWeight: FontWeight.w700),
                  // ),
                  // const SizedBox(height: 8),
                  const Text(
                    'You can change these selections at any time.',
                    style: TextStyle(color: Colors.black87, fontSize: 15),
                  ),
                  const SizedBox(height: 20),
                  if (_loading && _settings == null)
                    const Padding(
                      padding: EdgeInsets.only(top: 120),
                      child: Center(child: CircularProgressIndicator(color: _maroon)),
                    )
                  else if (_error != null)
                    _errorBox(_error!)
                  else if (_settings != null)
                    _privacyForm(_settings!),
                ],
              ),
            ),
            if (_saving || (_loading && _settings != null))
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: Colors.black.withOpacity(0.04),
                    alignment: Alignment.topCenter,
                    padding: const EdgeInsets.only(top: 8),
                    child: const LinearProgressIndicator(color: _maroon, minHeight: 3),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _privacyForm(PrivacySettingsData s) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 26, offset: Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _block(
            'Profile Visibility',
            [
              _radioTile(
                title: 'Public: Profile visible to everyone',
                value: 1,
                groupValue: s.profileShowEveryoneOrFriend,
                onChanged: (v) => _mutate((s) => s.profileShowEveryoneOrFriend = v),
              ),
              _radioTile(
                title: 'Friends/Connections Only',
                value: 0,
                groupValue: s.profileShowEveryoneOrFriend,
                onChanged: (v) => _mutate((s) => s.profileShowEveryoneOrFriend = v),
              ),
              _checkboxTile(
                title: 'Block Specific Countries/Regions',
                value: s.profileShowCountries,
                onChanged: (v) => _mutate((s) => s.profileShowCountries = v),
              ),
            ],
          ),
          _block(
            'Personal Information Privacy',
            [
              _switchTile('Age / Birthdate', s.showAge, (v) => _mutate((s) => s.showAge = v)),
              _switchTile('Gender', s.showGender, (v) => _mutate((s) => s.showGender = v)),
              _switchTile('Location / City', s.showLocation, (v) => _mutate((s) => s.showLocation = v)),
              _switchTile('Relationship Status', s.showRelationship, (v) => _mutate((s) => s.showRelationship = v)),
              _switchTile('Interests & Preferences', s.showInterestsPreferences, (v) => _mutate((s) => s.showInterestsPreferences = v)),
              _switchTile('Language Preferences', s.showLanguagePreferences, (v) => _mutate((s) => s.showLanguagePreferences = v)),
            ],
          ),
          _block(
            'Profile Picture & Cover Photo',
            [
              _switchTile('Profile Picture Visibility', s.showProfileImage, (v) => _mutate((s) => s.showProfileImage = v)),
              _switchTile('Hide from Search Results', s.showSearchResult, (v) => _mutate((s) => s.showSearchResult = v)),
            ],
          ),
          _block(
            'Activity & Status Privacy',
            [
              _switchTile('Online Status Indicator', s.showOnlineStatus, (v) => _mutate((s) => s.showOnlineStatus = v)),
              _switchTile('Recent Activity', s.showActivityVisitCommentsLike, (v) => _mutate((s) => s.showActivityVisitCommentsLike = v)),
            ],
          ),
          _block(
            'Search & Discovery',
            [
              _switchTile('Appear in Search Results', s.showAppearInSearchResults, (v) => _mutate((s) => s.showAppearInSearchResults = v)),
            ],
          ),
          _block(
            'Messaging Privacy',
            [
              _radioTile(
                title: 'Anyone can message me',
                value: 1,
                groupValue: s.showProfileChatMessage,
                onChanged: (v) => _mutate((s) => s.showProfileChatMessage = v),
              ),
              _radioTile(
                title: 'Friends / Connections only',
                value: 2,
                groupValue: s.showProfileChatMessage,
                onChanged: (v) => _mutate((s) => s.showProfileChatMessage = v),
              ),
            ],
          ),
          _block(
            'Notifications',
            [
              _switchTile('New Message', s.showNotificationNewMessage, (v) => _mutate((s) => s.showNotificationNewMessage = v)),
              _switchTile('New Like / Match', s.showNotificationLike, (v) => _mutate((s) => s.showNotificationLike = v)),
              _switchTile('New Validation', s.showNotificationValidation, (v) => _mutate((s) => s.showNotificationValidation = v)),
              _switchTile('New Friend Request', s.showNotificationFriendRequest, (v) => _mutate((s) => s.showNotificationFriendRequest = v)),
            ],
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: _saving ? null : _savePrivacy,
            style: ElevatedButton.styleFrom(
              backgroundColor: _maroon,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            ),
            child: _saving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text('Update', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          ),
        ],
      ),
    );
  }

  Widget _block(String title, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      child: Material(
        color: const Color(0xFFFFF7FC),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFF1D9E8)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: _maroon, fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              ...children,
            ],
          ),
        ),
      ),
    );
  }

  Widget _radioTile({
    required String title,
    required int value,
    required int groupValue,
    required ValueChanged<int> onChanged,
  }) {
    return RadioListTile<int>(
      dense: true,
      contentPadding: EdgeInsets.zero,
      activeColor: _maroon,
      title: Text(title, style: const TextStyle(color: Colors.black87, fontSize: 15)),
      value: value,
      groupValue: groupValue,
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }

  Widget _checkboxTile({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return CheckboxListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      activeColor: _maroon,
      title: Text(title, style: const TextStyle(color: Colors.black87, fontSize: 15)),
      value: value,
      onChanged: (v) => onChanged(v ?? false),
    );
  }

  Widget _switchTile(String title, bool value, ValueChanged<bool> onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          Expanded(child: Text(title, style: const TextStyle(color: Colors.black87, fontSize: 15))),
          Switch(
            activeColor: _pink,
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _errorBox(String message) {
    return Container(
      margin: const EdgeInsets.only(top: 30),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 42),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black87)),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: _loadPrivacy,
            style: ElevatedButton.styleFrom(backgroundColor: _maroon, foregroundColor: Colors.white),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}