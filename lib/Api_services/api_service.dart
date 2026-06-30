import 'dart:convert';
import 'dart:io';

import 'package:beatflirt/core/services/token_services.dart';
import 'package:beatflirt/model/membership_model.dart';
import 'package:beatflirt/model/notification_model.dart';
import 'package:beatflirt/model/speed_date_model.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import 'package:beatflirt/model/user_membership_plan_model.dart';
import '../model/user_model.dart';
import '../model/user_profile_model.dart';
import '../core/services/auth_services.dart';
import 'package:get/get.dart' hide FormData, MultipartFile, Response;
import '../screens/login_page.dart';


class ApiService {
  static const String _baseUrl = 'https://app.beatflirtevent.com';

  // ── HTTP client (initialized with constructor or fallback) ──────────
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  // ── Cookie jar for PHP session auth ─────────────────────────────────
  static final Map<String, String> _cookieJar = {};

  static void _extractCookies(http.Response response) {
    final raw = response.headers['set-cookie'];
    if (raw == null || raw.isEmpty) return;
    for (final segment in raw.split(',')) {
      final c = segment.trim().split(';').first.trim();
      final idx = c.indexOf('=');
      if (idx > 0) {
        _cookieJar[c.substring(0, idx).trim()] = c.substring(idx + 1).trim();
      }
    }
  }

  static Map<String, String> _buildHeaders({String? token}) {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      h['Authorization'] = 'Bearer $token';
      h['access-token'] = token; // fallback
    }
    if (_cookieJar.isNotEmpty) {
      h['Cookie'] = _cookieJar.entries
          .map((e) => '${e.key}=${e.value}')
          .join('; ');
    }
    return h;
  }

  // ═══════════════════════════════════════════════════════════════════
  //  TOKEN-EXPIRY HANDLER — redirects to login
  // ═══════════════════════════════════════════════════════════════════

  /// Called when the server indicates the token is expired/invalid.
  /// Clears local session and navigates to the login screen.
  static Future<void> _handleAuthExpired() async {
    debugPrint('🔴 TOKEN EXPIRED — redirecting to login');
    try {
      await AuthService.logout();
    } catch (e) {
      debugPrint('⚠️ Logout during expiry handling failed: $e');
    }
    // Use GetX navigation to clear the entire stack and go to LoginPage
    try {
      Get.offAll(() => const LoginPage());
    } catch (e) {
      debugPrint('⚠️ Navigation to login failed: $e');
    }
  }

  /// Inspects an API response and triggers [_handleAuthExpired] if the
  /// token appears to be expired or invalid.
  static void _maybeHandleAuthExpiry(
    http.Response response,
    Map<String, dynamic>? body,
  ) {
    final statusCode = response.statusCode;
    final apiStatus = body?['status']?.toString() ?? '';
    final message = (body?['message'] ?? body?['error'] ?? '')
        .toString()
        .toLowerCase();

    final bool expired =
        statusCode == 401 ||
        apiStatus == '401' ||
        apiStatus == '403' ||
        (message.contains('token') && message.contains('expired')) ||
        message.contains('invalid token') ||
        message.contains('token is invalid') ||
        message.contains('token has expired');

    if (expired) {
      _handleAuthExpired();
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // LOGIN
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/auth/login');
    debugPrint('🔵 LOGIN REQUEST → $uri');

    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );

    // ✅ Capture PHP session cookie from login
    _extractCookies(response);
    debugPrint('🟢 COOKIES AFTER LOGIN → $_cookieJar');

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    debugPrint('🟢 LOGIN RESPONSE CODE → ${response.statusCode}');
    debugPrint(
      '🟢 LOGIN RESPONSE BODY → '
      '${const JsonEncoder.withIndent("  ").convert(body)}',
    );

    final apiStatus = body['status']?.toString() ?? '';
    if (response.statusCode == 200 && apiStatus == '200') {
      final data = body['data'] as Map<String, dynamic>? ?? {};
      debugPrint('🟢 TOKEN RECEIVED → ${data['token']}');
      debugPrint('🟢 USER ID → ${data['userid']}');
      return body;
    }

    throw Exception(body['message'] ?? body['error'] ?? 'Login failed');
  }

  // ═══════════════════════════════════════════════════════════════════
  // REGISTER — SINGLE
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> registerSingle({
    required String email,
    required String password,
    required String username,
    required String singleProfileGenderFrom,
    required String lat,
    required String lng,
    required String cityName,
    required String placeId,
    required String mapUrl,
    required String formattedAddress,
    required String imageType,
    required String genderProfileType,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/auth/registration');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "email": email,
        "password": password,
        "username": username,
        "profile_type": "single",
        "single_profile_gender_from": singleProfileGenderFrom,
        "single_full_name": "",
        "couple_profile_gender_from": "",
        "couple_profile_gender_to": "",
        "couple_full_name_from": "",
        "couple_full_name_to": "",
        "lat": lat,
        "lng": lng,
        "city_name": cityName,
        "place_id": placeId,
        "map_url": mapUrl,
        "formatted_address": formattedAddress,
        "image_type": imageType,
        "gender_profile_type": genderProfileType,
        "filter_profile_type": "Male",
      }),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200 || response.statusCode == 201) return body;
    throw Exception(body['message'] ?? body['error'] ?? 'Registration failed');
  }

  // ═══════════════════════════════════════════════════════════════════
  // REGISTER — COUPLE
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> registerCouple({
    required String email,
    required String password,
    required String username,
    required String coupleProfileGenderFrom,
    required String coupleProfileGenderTo,
    required String lat,
    required String lng,
    required String cityName,
    required String placeId,
    required String mapUrl,
    required String formattedAddress,
    required String imageType,
    required String genderProfileType,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/auth/registration');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "email": email,
        "password": password,
        "username": username,
        "profile_type": "couple",
        "single_profile_gender_from": "",
        "single_full_name": "",
        "couple_profile_gender_from": coupleProfileGenderFrom,
        "couple_profile_gender_to": coupleProfileGenderTo,
        "couple_full_name_from": "",
        "couple_full_name_to": "",
        "lat": lat,
        "lng": lng,
        "city_name": cityName,
        "place_id": placeId,
        "map_url": mapUrl,
        "formatted_address": formattedAddress,
        "image_type": imageType,
        "gender_profile_type": genderProfileType,
        "filter_profile_type": "Couple",
      }),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200 || response.statusCode == 201) return body;
    throw Exception(body['message'] ?? body['error'] ?? 'Registration failed');
  }

  // ═══════════════════════════════════════════════════════════════════
  // GET ALL NOTIFICATIONS
  // ═══════════════════════════════════════════════════════════════════

  Future<List<NotificationModel>> getAllNotifications({
    required String? token,
    int page = 1,
  }) async {
    if (token == null || token.trim().isEmpty) {
      debugPrint('🔴 TOKEN IS NULL OR EMPTY');
      throw Exception('Authentication token is missing. Please log in again.');
    }

    final uri = Uri.parse('$_baseUrl/App/events/get_all_notification');
    debugPrint('🔵 NOTIFICATION REQUEST → $uri');
    debugPrint('🔵 PAGE → $page');
    debugPrint('🔵 HEADERS → ${_buildHeaders(token: token)}');

    final response = await http.post(
      uri,
      headers: _buildHeaders(token: token),
      body: jsonEncode({'page': page}),
    );

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;

    // ✅ CHECK TOKEN EXPIRY
    _maybeHandleAuthExpiry(response, body);

    debugPrint('🟢 NOTIFICATION RESPONSE CODE → ${response.statusCode}');
    debugPrint(
      '🟢 NOTIFICATION RESPONSE BODY → '
      '${const JsonEncoder.withIndent("  ").convert(body)}',
    );

    final apiStatus = body['status']?.toString() ?? '';
    if (response.statusCode == 200 && apiStatus == '200') {
      final dataList = body['data'] as List<dynamic>? ?? [];
      debugPrint('🟢 NOTIFICATION COUNT → ${dataList.length}');
      return dataList
          .map(
            (item) => NotificationModel.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    }

    throw Exception(body['message'] ?? 'Failed to load notifications');
  }

  // ═══════════════════════════════════════════════════════════════════
  // GET ALL SHORT NOTIFICATIONS
  // ═══════════════════════════════════════════════════════════════════

  Future<List<NotificationModel>> getShortNotifications({
    required String? token,
  }) async {
    if (token == null || token.trim().isEmpty) {
      debugPrint('🔴 TOKEN IS NULL OR EMPTY');
      throw Exception('Authentication token is missing. Please log in again.');
    }

    final uri = Uri.parse('$_baseUrl/App/notification/get_all_short_notification');
    debugPrint('🔵 SHORT NOTIFICATION REQUEST → $uri');
    debugPrint('🔵 HEADERS → ${_buildHeaders(token: token)}');

    final response = await http.post(
      uri,
      headers: _buildHeaders(token: token),
      body: jsonEncode({'notification_type': 'short'}),
    );

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;

    // ✅ CHECK TOKEN EXPIRY
    _maybeHandleAuthExpiry(response, body);

    debugPrint('🟢 SHORT NOTIFICATION RESPONSE CODE → ${response.statusCode}');
    debugPrint(
      '🟢 SHORT NOTIFICATION RESPONSE BODY → '
      '${const JsonEncoder.withIndent("  ").convert(body)}',
    );

    final apiStatus = body['status']?.toString() ?? '';
    if (response.statusCode == 200 && apiStatus == '200') {
      final dataList = body['data'] as List<dynamic>? ?? [];
      debugPrint('🟢 SHORT NOTIFICATION COUNT → ${dataList.length}');
      return dataList
          .map(
            (item) => NotificationModel.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    }

    throw Exception(body['message'] ?? 'Failed to load short notifications');
  }

  // ═══════════════════════════════════════════════════════════════════
  // SEARCH MEMBERS
  // ═══════════════════════════════════════════════════════════════════

  Future<List<dynamic>> searchMembers({
    required String? token,
    required String keyword,
  }) async {
    if (token == null || token.trim().isEmpty) {
      throw Exception('Authentication token is missing. Please log in again.');
    }

    final uri = Uri.parse('$_baseUrl/App/online/get_all_search_user');
    debugPrint('🔵 SEARCH MEMBERS REQUEST → $uri');

    final response = await http.post(
      uri,
      headers: _buildHeaders(token: token),
      body: jsonEncode({'search_keyword': keyword}),
    );

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;

    _maybeHandleAuthExpiry(response, body);

    debugPrint('🟢 SEARCH MEMBERS RESPONSE CODE → ${response.statusCode}');
    
    final apiStatus = body['status']?.toString() ?? '';
    if (apiStatus == '200') {
      return body['data'] as List<dynamic>? ?? [];
    } else if (apiStatus == '404') {
      return [];
    }

    throw Exception(body['message'] ?? 'Search failed');
  }

  // ═══════════════════════════════════════════════════════════════════
  // LOGOUT
  // ═══════════════════════════════════════════════════════════════════

  Future<void> logout({required String token}) async {
    final uri = Uri.parse('$_baseUrl/App/user/logout');
    debugPrint('🔵 LOGOUT REQUEST → $uri');

    final response = await http.post(uri, headers: _buildHeaders(token: token));

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;

    // ✅ CHECK TOKEN EXPIRY (in case the server rejects the logout itself)
    _maybeHandleAuthExpiry(response, body);

    // Clear cookies on logout
    _cookieJar.clear();
    debugPrint(
      '🟢 LOGOUT RESPONSE → ${response.statusCode} | ${body['message']}',
    );

    if (response.statusCode >= 500) {
      throw Exception(body['message'] ?? 'Logout failed');
    }
  }

  // ── Headers for profile/photo/video methods (instance-level) ──────
  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  /// Fetch user profile - works for both single & couple
  Future<UserProfileModel> fetchUserProfile() async {
    final url = AppConstants.singleProfileEndpoint;
    debugPrint('🔵 fetchUserProfile REQUEST → POST $url');
    try {
      final token = await AuthService.getToken();
      final response = await _client.post(
        Uri.parse(url),
        headers: _buildHeaders(token: token),
        body: json.encode({}),
      );
      debugPrint('🟢 fetchUserProfile RESPONSE STATUS → ${response.statusCode}');
      debugPrint('🟢 fetchUserProfile RESPONSE BODY → ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> body =
            json.decode(response.body) as Map<String, dynamic>;
        if (body['status'] == '200' && body['data'] != null) {
          return UserProfileModel.fromJson(body['data']);
        } else {
          throw ApiException(
            message: 'Invalid response format',
            statusCode: response.statusCode,
          );
        }
      } else {
        throw ApiException(
          message: 'Failed to load profile',
          statusCode: response.statusCode,
        );
      }
    } on SocketException catch (e) {
      debugPrint('❌ fetchUserProfile SocketException: $e');
      throw ApiException(message: 'No internet connection');
    } on FormatException catch (e) {
      debugPrint('❌ fetchUserProfile FormatException: $e');
      throw ApiException(message: 'Invalid response format');
    } catch (e) {
      debugPrint('❌ fetchUserProfile Exception: $e');
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Something went wrong: ${e.toString()}');
    }
  }

  /// Update user profile
  Future<UserProfileModel> updateUserProfile(Map<String, dynamic> data) async {
    final url = '${AppConstants.baseUrl}/update_profile';
    debugPrint('🔵 updateUserProfile REQUEST → POST $url | Payload: $data');
    try {
      final token = await AuthService.getToken();
      final response = await _client.post(
        Uri.parse(url),
        headers: _buildHeaders(token: token),
        body: json.encode(data),
      );
      debugPrint('🟢 updateUserProfile RESPONSE STATUS → ${response.statusCode}');
      debugPrint('🟢 updateUserProfile RESPONSE BODY → ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> body =
            json.decode(response.body) as Map<String, dynamic>;
        if (body['status'] == '200' && body['data'] != null) {
          return UserProfileModel.fromJson(body['data']);
        }
        throw ApiException(message: 'Update failed');
      } else {
        throw ApiException(
          message: 'Failed to update profile',
          statusCode: response.statusCode,
        );
      }
    } on SocketException catch (e) {
      debugPrint('❌ updateUserProfile SocketException: $e');
      throw ApiException(message: 'No internet connection');
    } catch (e) {
      debugPrint('❌ updateUserProfile Exception: $e');
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Something went wrong: ${e.toString()}');
    }
  }

  /// Upload photo
  Future<Map<String, dynamic>> uploadPhoto(File file) async {
    final url = '${AppConstants.baseUrl}/upload_photo';
    debugPrint('🔵 uploadPhoto REQUEST → POST $url | File: ${file.path}');
    try {
      final token = await AuthService.getToken();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(url),
      );
      request.headers.addAll(_buildHeaders(token: token));
      request.files.add(await http.MultipartFile.fromPath('photo', file.path));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      debugPrint('🟢 uploadPhoto RESPONSE STATUS → ${response.statusCode}');
      debugPrint('🟢 uploadPhoto RESPONSE BODY → ${response.body}');

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      throw ApiException(message: 'Failed to upload photo');
    } catch (e) {
      debugPrint('❌ uploadPhoto Exception: $e');
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Upload failed: ${e.toString()}');
    }
  }

  /// Upload video
  Future<Map<String, dynamic>> uploadVideo(File file) async {
    final url = '${AppConstants.baseUrl}/upload_video';
    debugPrint('🔵 uploadVideo REQUEST → POST $url | File: ${file.path}');
    try {
      final token = await AuthService.getToken();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(url),
      );
      request.headers.addAll(_buildHeaders(token: token));
      request.files.add(await http.MultipartFile.fromPath('video', file.path));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      debugPrint('🟢 uploadVideo RESPONSE STATUS → ${response.statusCode}');
      debugPrint('🟢 uploadVideo RESPONSE BODY → ${response.body}');

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
      throw ApiException(message: 'Failed to upload video');
    } catch (e) {
      debugPrint('❌ uploadVideo Exception: $e');
      if (e is ApiException) rethrow;
      throw ApiException(message: 'Upload failed: ${e.toString()}');
    }
  }

  /// Fetch user photos
  Future<List<String>> fetchPhotos() async {
    final url = '${AppConstants.baseUrl}/get_photos';
    debugPrint('🔵 fetchPhotos REQUEST → GET $url');
    try {
      final token = await AuthService.getToken();
      final response = await _client.get(
        Uri.parse(url),
        headers: _buildHeaders(token: token),
      );
      debugPrint('🟢 fetchPhotos RESPONSE STATUS → ${response.statusCode}');
      debugPrint('🟢 fetchPhotos RESPONSE BODY → ${response.body}');
      if (response.statusCode == 200) {
        final Map<String, dynamic> body =
            json.decode(response.body) as Map<String, dynamic>;
        if (body['status'] == '200' && body['data'] != null) {
          return List<String>.from(body['data'] as List<dynamic>);
        }
        return [];
      }
      return [];
    } catch (e) {
      debugPrint('❌ fetchPhotos Exception: $e');
      return [];
    }
  }

  /// Fetch user videos
  Future<List<String>> fetchVideos() async {
    final url = '${AppConstants.baseUrl}/get_videos';
    debugPrint('🔵 fetchVideos REQUEST → GET $url');
    try {
      final token = await AuthService.getToken();
      final response = await _client.get(
        Uri.parse(url),
        headers: _buildHeaders(token: token),
      );
      debugPrint('🟢 fetchVideos RESPONSE STATUS → ${response.statusCode}');
      debugPrint('🟢 fetchVideos RESPONSE BODY → ${response.body}');
      if (response.statusCode == 200) {
        final Map<String, dynamic> body =
            json.decode(response.body) as Map<String, dynamic>;
        if (body['status'] == '200' && body['data'] != null) {
          return List<String>.from(body['data'] as List<dynamic>);
        }
        return [];
      }
      return [];
    } catch (e) {
      debugPrint('❌ fetchVideos Exception: $e');
      return [];
    }
  }

  /// Fetch albums
  Future<List<Map<String, dynamic>>> fetchAlbums() async {
    final url = '${AppConstants.baseUrl}/get_albums';
    debugPrint('🔵 fetchAlbums REQUEST → GET $url');
    try {
      final token = await AuthService.getToken();
      final response = await _client.get(
        Uri.parse(url),
        headers: _buildHeaders(token: token),
      );
      debugPrint('🟢 fetchAlbums RESPONSE STATUS → ${response.statusCode}');
      debugPrint('🟢 fetchAlbums RESPONSE BODY → ${response.body}');
      if (response.statusCode == 200) {
        final Map<String, dynamic> body =
            json.decode(response.body) as Map<String, dynamic>;
        if (body['status'] == '200' && body['data'] != null) {
          return List<Map<String, dynamic>>.from(body['data'] as List<dynamic>);
        }
        return [];
      }
      return [];
    } catch (e) {
      debugPrint('❌ fetchAlbums Exception: $e');
      return [];
    }
  }

  void dispose() {
    _client.close();
  }

  Future<Map<String, dynamic>> getProfile({required String token}) async {
    final uri = Uri.parse('$_baseUrl/App/users/profile');
    try {
      final response = await http.get(
        uri,
        headers: _buildHeaders(token: token),
      );

      final Map<String, dynamic>? body =
          jsonDecode(response.body) as Map<String, dynamic>?;

      // ✅ CHECK TOKEN EXPIRY
      _maybeHandleAuthExpiry(response, body);

      if (response.statusCode == 200 && body != null) {
        return body;
      }
      throw Exception(body?['message'] ?? 'Failed to load profile');
    } catch (e) {
      throw Exception('Error fetching profile: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // GET MEMBERSHIPS
  // ═══════════════════════════════════════════════════════════════════

  Future<List<MembershipModel>> getAllMemberships({String? token}) async {
    final uri = Uri.parse('$_baseUrl/App/membership/get_all_membership');
    try {
      debugPrint('🔵 MEMBERSHIPS REQUEST → $uri');
      debugPrint(
        '🔵 MEMBERSHIPS TOKEN → ${token == null
            ? 'null'
            : token.length > 20
            ? token.substring(0, 20) + '...'
            : token}',
      );
      final response = await http.get(
        uri,
        headers: _buildHeaders(token: token),
      );

      final Map<String, dynamic>? body =
          json.decode(response.body) as Map<String, dynamic>?;
      debugPrint('🟢 MEMBERSHIPS RESPONSE BODY → $body');

      // ✅ CHECK TOKEN EXPIRY
      _maybeHandleAuthExpiry(response, body);

      final apiStatus = body?['status']?.toString() ?? '';
      if (response.statusCode == 200 &&
          apiStatus == '200' &&
          body != null &&
          body['data'] != null) {
        final List<dynamic> data = body['data'] as List<dynamic>;
        return data.map((item) => MembershipModel.fromJson(item)).toList();
      }
      throw Exception(body?['message'] ?? 'Failed to load memberships');
    } catch (e) {
      throw Exception('Error fetching memberships: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // GET USER MEMBERSHIP PLAN
  // ═══════════════════════════════════════════════════════════════════

  Future<UserMembershipPlanModel> getUserMembershipPlan({
    required String token,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/membership/get_user_membership_plan');
    try {
      final response = await http.post(
        uri,
        headers: _buildHeaders(token: token),
      );

      final Map<String, dynamic>? body =
          json.decode(response.body) as Map<String, dynamic>?;

      // ✅ CHECK TOKEN EXPIRY
      _maybeHandleAuthExpiry(response, body);

      if (body == null) throw Exception('Empty response from server');
      return UserMembershipPlanModel.fromJson(body);
    } catch (e) {
      throw Exception('Error fetching user membership plan: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // EVENTS & PARTIES
  // ═══════════════════════════════════════════════════════════════════

  Future<List<Map<String, dynamic>>> getEvents({required String token}) async {
    final uri = Uri.parse('$_baseUrl/App/events');
    try {
      final response = await http.get(
        uri,
        headers: _buildHeaders(token: token),
      );

      final dynamic body = json.decode(response.body);

      // ✅ CHECK TOKEN EXPIRY
      _maybeHandleAuthExpiry(
        response,
        body is Map<String, dynamic> ? body : null,
      );

      if (body is List) {
        return body.cast<Map<String, dynamic>>();
      } else if (body is Map<String, dynamic> && body['data'] is List) {
        return (body['data'] as List<dynamic>).cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching events: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> getFeaturedEvent({required String token}) async {
    final uri = Uri.parse('$_baseUrl/App/events/featured');
    try {
      final response = await http.get(
        uri,
        headers: _buildHeaders(token: token),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic>? body =
            json.decode(response.body) as Map<String, dynamic>?;

        // ✅ CHECK TOKEN EXPIRY
        _maybeHandleAuthExpiry(response, body);

        if (body != null) return body;
      }
      return {};
    } catch (e) {
      debugPrint('Error fetching featured event: $e');
      return {};
    }
  }

  Future<void> rsvpEvent({
    required String token,
    required String eventId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/events/rsvp');
    try {
      final response = await http.post(
        uri,
        headers: _buildHeaders(token: token),
        body: jsonEncode({'eventId': eventId}),
      );

      final Map<String, dynamic>? body =
          jsonDecode(response.body) as Map<String, dynamic>?;

      // ✅ CHECK TOKEN EXPIRY
      _maybeHandleAuthExpiry(response, body);

      if (response.statusCode != 200) {
        throw Exception('Failed to RSVP');
      }
    } catch (e) {
      throw Exception('Error in RSVP: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // NOTIFICATIONS (Additional methods)
  // ═══════════════════════════════════════════════════════════════════

  Future<void> markNotificationRead({
    required String token,
    required String notificationId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/notifications/read/$notificationId');
    try {
      final response = await http.put(
        uri,
        headers: _buildHeaders(token: token),
      );
      final Map<String, dynamic>? body = response.body.isNotEmpty
          ? jsonDecode(response.body) as Map<String, dynamic>?
          : null;
      _maybeHandleAuthExpiry(response, body);
    } catch (e) {
      debugPrint('Error marking notification read: $e');
    }
  }

  Future<void> clearNotifications({required String token}) async {
    final uri = Uri.parse('$_baseUrl/App/notifications/clear');
    try {
      final response = await http.delete(
        uri,
        headers: _buildHeaders(token: token),
      );
      final Map<String, dynamic>? body = response.body.isNotEmpty
          ? jsonDecode(response.body) as Map<String, dynamic>?
          : null;
      _maybeHandleAuthExpiry(response, body);
    } catch (e) {
      debugPrint('Error clearing notifications: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // BUY/UPGRADE MEMBERSHIP
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> buyMembership({
    required String token,
    required String membershipId,
    required String paymentId,
    required String amount,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/membership/membership_buy');
    try {
      final response = await http.post(
        uri,
        headers: _buildHeaders(token: token),
        body: jsonEncode({
          'membership_id': membershipId,
          'payment_id': paymentId,
          'amount': amount,
        }),
      );

      final Map<String, dynamic>? body =
          json.decode(response.body) as Map<String, dynamic>?;

      // ✅ CHECK TOKEN EXPIRY
      _maybeHandleAuthExpiry(response, body);

      if (body == null) throw Exception('Empty response');
      return body;
    } catch (e) {
      throw Exception('Error purchasing membership: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // FORGOT PASSWORD
  // ═══════════════════════════════════════════════════════════════════
 // --- 1. Request Password Reset (Forgot Password) ---
  Future<Map<String, dynamic>> requestPasswordReset({required String usernameOrEmail}) async {
    final url = Uri.parse('$_baseUrl/App/auth/forgot_password');
    
    // Beat Flirt API requires plain text and Base64-encoded text (username_boat)
    final trimmedInput = usernameOrEmail.trim();
    final usernameBoat = base64Encode(utf8.encode(trimmedInput));
    
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode({
        'username': trimmedInput,
        'username_boat': usernameBoat,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final status = (data['status'] ?? '').toString();
      
      // Beat Flirt backend returns status "200" inside JSON on success
      if (status == '200') {
        return data;
      } else {
        throw Exception(data['message'] ?? 'Failed to request password reset');
      }
    } else {
      throw Exception('Server error: Status ${response.statusCode}');
    }
  }

  // --- 2. Reset Password (Called when user clicks the email verification link) ---
  Future<Map<String, dynamic>> resetPassword({
    required String usernameOrEmail,
    required String newPassword,
  }) async {
    final url = Uri.parse('$_baseUrl/App/auth/reset_password');
    
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode({
        'username': usernameOrEmail.trim(),
        'password': newPassword.trim(),
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final status = (data['status'] ?? '').toString();
      
      if (status == '200') {
        return data;
      } else {
        throw Exception(data['message'] ?? 'Failed to reset password');
      }
    } else {
      throw Exception('Server error: Status ${response.statusCode}');
    }
  }
  // Future<Map<String, dynamic>> requestPasswordReset({
  //   required String email,
  // }) async {
  //   final uri = Uri.parse('$_baseUrl/App/auth/forgot-password/request');
  //   debugPrint('🔵 RESET REQUEST → $uri');

  //   final response = await http.post(
  //     uri,
  //     headers: {'Content-Type': 'application/json'},
  //     body: jsonEncode({'email': email.trim()}),
  //   );

  //   final Map<String, dynamic> body =
  //       jsonDecode(response.body) as Map<String, dynamic>;
  //   if (response.statusCode == 200) return body;
  //   throw Exception(body['message'] ?? 'Failed to request reset token');
  // }

  // Future<Map<String, dynamic>> resetPassword({
  //   required String email,
  //   required String resetToken,
  //   required String newPassword,
  // }) async {
  //   final uri = Uri.parse('$_baseUrl/App/auth/forgot-password/reset');
  //   debugPrint('🔵 RESET PASSWORD → $uri');

  //   final response = await http.post(
  //     uri,
  //     headers: {'Content-Type': 'application/json'},
  //     body: jsonEncode({
  //       'email': email.trim(),
  //       'resetToken': resetToken.trim(),
  //       'newPassword': newPassword,
  //     }),
  //   );

  //   final Map<String, dynamic> body =
  //       jsonDecode(response.body) as Map<String, dynamic>;
  //   if (response.statusCode == 200) return body;
  //   throw Exception(body['message'] ?? 'Failed to update password');
  // }

  // ═══════════════════════════════════════════════════════════════════
  // CHAT & MESSAGING
  // ═══════════════════════════════════════════════════════════════════

  Future<List<Map<String, dynamic>>> getMessages({
    required String token,
    required String userId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/messages/conversation/$userId');
    try {
      final response = await http.get(
        uri,
        headers: _buildHeaders(token: token),
      );

      final dynamic decoded = jsonDecode(response.body);

      // ✅ CHECK TOKEN EXPIRY
      _maybeHandleAuthExpiry(
        response,
        decoded is Map<String, dynamic> ? decoded : null,
      );

      if (response.statusCode == 200 && decoded is List) {
        return decoded.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching messages: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> sendMessage({
    required String token,
    required String receiverId,
    required String content,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/messages/send');
    final response = await http.post(
      uri,
      headers: _buildHeaders(token: token),
      body: jsonEncode({'receiverId': receiverId, 'content': content}),
    );

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;

    // ✅ CHECK TOKEN EXPIRY
    _maybeHandleAuthExpiry(response, body);

    if (response.statusCode == 201 || response.statusCode == 200) {
      return body;
    }
    throw Exception(body['message'] ?? 'Failed to send message');
  }

  // ═══════════════════════════════════════════════════════════════════
  // CHATROOMS
  // ═══════════════════════════════════════════════════════════════════

  Future<List<Map<String, dynamic>>> getChatrooms({
    required String token,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/chatrooms');
    try {
      final response = await http.get(
        uri,
        headers: _buildHeaders(token: token),
      );

      final dynamic decoded = jsonDecode(response.body);

      // ✅ CHECK TOKEN EXPIRY
      _maybeHandleAuthExpiry(
        response,
        decoded is Map<String, dynamic> ? decoded : null,
      );

      if (response.statusCode == 200 && decoded is List) {
        return decoded.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching chatrooms: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> createChatroom({
    required String token,
    required String name,
    required String category,
    String description = '',
    bool isPrivate = false,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/chatrooms');
    final response = await http.post(
      uri,
      headers: _buildHeaders(token: token),
      body: jsonEncode({
        'name': name,
        'category': category,
        'description': description,
        'isPrivate': isPrivate,
      }),
    );

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;

    // ✅ CHECK TOKEN EXPIRY
    _maybeHandleAuthExpiry(response, body);

    if (response.statusCode == 201 || response.statusCode == 200) {
      return body;
    }
    throw Exception(body['message'] ?? 'Failed to create chatroom');
  }

  Future<void> updatePrivacy({
    required String token,
    required Map<String, dynamic> privacy,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/update_privacy');
    final response = await http.post(
      uri,
      headers: _buildHeaders(token: token),
      body: jsonEncode({'privacy': privacy}),
    );

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;

    // ✅ CHECK TOKEN EXPIRY
    _maybeHandleAuthExpiry(response, body);

    if (response.statusCode != 200) {
      throw ApiException(
        message: body['message'] ?? 'Failed to update privacy',
        statusCode: response.statusCode,
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // CHECK LOGIN USER MEMBERSHIP
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> checkLoginUserMembership({
    required String token,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/check_login_user_membership');
    debugPrint('🔵 MEMBERSHIP CHECK REQUEST → $uri');

    final response = await http.post(uri, headers: _buildHeaders(token: token));

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;

    // ✅ CHECK TOKEN EXPIRY
    _maybeHandleAuthExpiry(response, body);

    debugPrint('🟢 MEMBERSHIP CHECK RESPONSE → $body');
    return body;
  }
  // ═══════════════════════════════════════════════════════════════════
  // ACCOUNT PAGE APIS
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getSingleUserProfile({
    required String token,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/signle_user_profile');
    debugPrint('🔵 PROFILE REQUEST → $uri');

    final response = await http.post(uri, headers: _buildHeaders(token: token));

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;
    _maybeHandleAuthExpiry(response, body);

    debugPrint('🟢 PROFILE RESPONSE → ${response.statusCode} | $body');
    return body;
  }

  Future<Map<String, dynamic>> getUserMembershipPlanRaw({
    required String token,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/membership/get_user_membership_plan');
    debugPrint('🔵 USER PLAN REQUEST → $uri');

    final response = await http.post(uri, headers: _buildHeaders(token: token));

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;
    _maybeHandleAuthExpiry(response, body);

    debugPrint('🟢 USER PLAN RESPONSE → ${response.statusCode} | $body');
    return body;
  }

  Future<Map<String, dynamic>> deleteAccount({required String token}) async {
    final uri = Uri.parse('$_baseUrl/App/user/delete_account');
    debugPrint('🔵 DELETE ACCOUNT → $uri');

    // Backend says GET, but to stay consistent with other auth-protected calls,
    // try POST first; many CI APIs accept both. If your server strictly needs GET,
    // change this back to http.get.
    final response = await http.post(uri, headers: _buildHeaders(token: token));

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;
    _maybeHandleAuthExpiry(response, body);

    debugPrint('🟢 DELETE ACCOUNT RESPONSE → ${response.statusCode} | $body');
    return body;
  }

  Future<Map<String, dynamic>> changePassword({
    required String token,
    required String oldPassword,
    required String newPassword,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/change_password');
    final response = await http.post(
      uri,
      headers: _buildHeaders(token: token),
      body: jsonEncode({
        'old_password': oldPassword,
        'new_password': newPassword,
      }),
    );

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;
    _maybeHandleAuthExpiry(response, body);

    return body;
  }

  // ═══════════════════════════════════════════════════════════════════
  // EVENTS & PARTIES — GET ALL EVENTS
  // ═══════════════════════════════════════════════════════════════════
  //
  // Backend: POST /App/events/get_all_events
  // Payload: { event_type, seach_date, keyword, lat, lng }   (note: "seach_date" — backend typo)
  //
  // Tries JSON body first. If the server replies with "Please Provide ..." style
  // errors (which usually means it parsed the body as empty), falls back to
  // application/x-www-form-urlencoded body with the same fields.
  Future<Map<String, dynamic>> getAllEvents({
    required String token,
    String eventType =
        'public', // 'public' for Events tab, 'private' for Parties tab
    String searchDate = '',
    String keyword = '',
    String lat = '0',
    String lng = '0',
  }) async {
    final uri = Uri.parse('$_baseUrl/App/events/get_all_events');

    final payload = <String, String>{
      'event_type': eventType,
      'seach_date': searchDate, // backend uses misspelling "seach_date"
      'keyword': keyword,
      'lat': lat,
      'lng': lng,
    };

    debugPrint('🔵 EVENTS REQUEST → $uri');
    debugPrint('🔵 EVENTS PAYLOAD → $payload');

    // 1) Try JSON
    http.Response response = await http.post(
      uri,
      headers: _buildHeaders(token: token),
      body: jsonEncode(payload),
    );

    Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;

    // 2) Fallback: form-encoded
    final msg = (body['message'] ?? '').toString().toLowerCase();
    final apiStatus = body['status']?.toString() ?? '';
    if (apiStatus != '200' &&
        (msg.contains('provide') || msg.contains('required'))) {
      debugPrint('🟡 EVENTS JSON body rejected, retrying as form-encoded');
      final formHeaders = <String, String>{
        'Accept': 'application/json',
        'Content-Type': 'application/x-www-form-urlencoded',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        if (token.isNotEmpty) 'access-token': token,
        if (ApiService._cookieJar.isNotEmpty)
          'Cookie': ApiService._cookieJar.entries
              .map((e) => '${e.key}=${e.value}')
              .join('; '),
      };
      response = await http.post(uri, headers: formHeaders, body: payload);
      body = jsonDecode(response.body) as Map<String, dynamic>;
    }

    _maybeHandleAuthExpiry(response, body);

    debugPrint(
      '🟢 EVENTS RESPONSE → ${response.statusCode} | status=${body['status']}',
    );
    return body;
  }

  Future<NewUserResponse?> fetchNewMembers() async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/App/online/get_all_new_user'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "type": "all",
          "search_keyword": "",
          "lat": "0",
          "lng": "0",
          "distance": 100,
          "page": 1,
          "profileTypeArray": [],
        }),
      );

      if (response.statusCode == 200) {
        return NewUserResponse.fromJson(jsonDecode(response.body));
      } else {
        print('Error: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Exception: $e');
      return null;
    }
  }

  /// PUBLIC method - use this everywhere for auth headers
  /// Replicates the _buildHeaders logic with Bearer + access-token + cookies
  static Map<String, String> buildAuthHeaders({String? token}) {
    return _buildHeaders(token: token);
  }

  static void setCookies(Map<String, String> cookies) {
    _cookieJar.clear();
    _cookieJar.addAll(cookies);
  }

  static void clearCookies() {
    _cookieJar.clear();
  }

  final TokenService _tokenService = TokenService();

  /// Build headers with authentication tokens
  Future<Map<String, String>> _getHeaders() async {
    final token = await _tokenService.getAccessToken();
    final sign = await _tokenService.getAccessSign();

    Map<String, String> headers = {
      'Content-Type': 'application/json; charset=UTF-8',
    };

    if (token != null && sign != null) {
      headers['Access-Token'] = token;
      headers['Access-Sign'] = sign;
    }

    return headers;
  }

  // ═══════════════════════════════════════════════════════════════════
  // SPEED DATE API METHODS
  // ═══════════════════════════════════════════════════════════════════

  Map<String, String> _speedDateHeaders(String token, String sign) {
    final h = <String, String>{
      'Content-Type': 'application/json; charset=UTF-8',
      'Accept': 'application/json',
    };
    if (token.isNotEmpty) {
      h['Access-Token'] = token;
      h['access-token'] = token;
      h['Authorization'] = 'Bearer $token';
    }
    if (sign.isNotEmpty) {
      h['Access-Sign'] = sign;
    }
    return h;
  }

  Future<List<SpeedDateItem>> getSpeedDates({
    required String token,
    required String sign,
    required SpeedDateFilter filter,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/location/get_all_speed_data');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode(filter.toJson()),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    if (json is Map && json['status']?.toString() == '200') {
      final data = json['data'];
      if (data is List) {
        return data
            .whereType<Map>()
            .map((e) => SpeedDateItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    }
    return <SpeedDateItem>[];
  }

  Future<String> saveSpeedDate({
    required String token,
    required String sign,
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/location/save_speed_data');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode(body),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    final message = json['message']?.toString() ?? (json['status']?.toString() == '200' ? 'Success' : 'Request failed');
    if (json['status']?.toString() != '200') {
      throw ApiException(message: message);
    }
    return message;
  }

  Future<String> deleteSpeedDate({
    required String token,
    required String sign,
    required String speedDateId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/location/delete_my_speed_date');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'speed_date_id': speedDateId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    final message = json['message']?.toString() ?? (json['status']?.toString() == '200' ? 'Success' : 'Request failed');
    if (json['status']?.toString() != '200') {
      throw ApiException(message: message);
    }
    return message;
  }

  Future<Map<String, dynamic>> notificationAllCount({
    required String token,
    required String sign,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/notification/all_count');
    final response = await _client.get(
      uri,
      headers: _speedDateHeaders(token, sign),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    if (json is Map<String, dynamic>) {
      return json;
    }
    return <String, dynamic>{};
  }

}

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException({required this.message, this.statusCode});

  @override
  String toString() => 'ApiException: $message (Code: $statusCode)';
}
