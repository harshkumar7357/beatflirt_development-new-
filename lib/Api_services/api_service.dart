import 'dart:convert';
import 'dart:io';

import 'package:beatflirt/core/services/token_services.dart';
import 'package:beatflirt/model/membership_model.dart';
import 'package:beatflirt/model/notification_model.dart';
import 'package:beatflirt/model/speed_date_model.dart';
import 'package:beatflirt/model/single_user_profile_model.dart';
import 'package:beatflirt/model/location_model.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../core/constants.dart';
import 'package:beatflirt/model/user_membership_plan_model.dart';
import '../model/user_model.dart';
import '../model/user_profile_model.dart';
import '../core/services/auth_services.dart';
import 'package:get/get.dart' hide FormData, MultipartFile, Response;
import '../screens/login_page.dart';
import '../core/utils/custom_snackbar.dart';

class ApiService {
  static const String _baseUrl = 'https://app.beatflirtevent.com';

  // ── HTTP client (initialized with constructor or fallback) ──────────
  final http.Client _client;

  ApiService({http.Client? client})
    : _client = client ?? LoggingClient(http.Client());

  // ── Cookie jar for PHP session auth ─────────────────────────────────
  static final Map<String, String> _cookieJar = {};
  static bool _redirectingToLogin = false;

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
    if (_redirectingToLogin) return;
    _redirectingToLogin = true;

    debugPrint('🔵 [METHOD CALLED] -> _handleAuthExpired');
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

    Future.delayed(const Duration(seconds: 3), () {
      _redirectingToLogin = false;
    });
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

    final response = await _client.post(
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
    final response = await _client.post(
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
    final response = await _client.post(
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

    final response = await _client.post(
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

    final uri = Uri.parse(
      '$_baseUrl/App/notification/get_all_short_notification',
    );
    debugPrint('🔵 SHORT NOTIFICATION REQUEST → $uri');
    debugPrint('🔵 HEADERS → ${_buildHeaders(token: token)}');

    final response = await _client.post(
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

    final response = await _client.post(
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
    debugPrint('🔵 [METHOD CALLED] -> logout');
    final uri = Uri.parse('$_baseUrl/App/user/logout');
    debugPrint('🔵 LOGOUT REQUEST → $uri');

    final response = await _client.post(
      uri,
      headers: _buildHeaders(token: token),
    );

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
  // Map<String, String> get _headers => {
  //   'Content-Type': 'application/json',
  //   'Accept': 'application/json',
  // };

  /// Fetch user profile - works for both single & couple
  Future<UserProfileModel> fetchUserProfile() async {
    debugPrint('🔵 [METHOD CALLED] -> fetchUserProfile');
    final url = AppConstants.singleProfileEndpoint;
    debugPrint('🔵 fetchUserProfile REQUEST → POST $url');
    try {
      final token = await AuthService.getToken();
      final response = await _client.post(
        Uri.parse(url),
        headers: _buildHeaders(token: token),
        body: json.encode({}),
      );
      debugPrint(
        '🟢 fetchUserProfile RESPONSE STATUS → ${response.statusCode}',
      );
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
    debugPrint('🔵 [METHOD CALLED] -> updateUserProfile');
    final url = '${AppConstants.baseUrl}/update_profile';
    debugPrint('🔵 updateUserProfile REQUEST → POST $url | Payload: $data');
    try {
      final token = await AuthService.getToken();
      final response = await _client.post(
        Uri.parse(url),
        headers: _buildHeaders(token: token),
        body: json.encode(data),
      );
      debugPrint(
        '🟢 updateUserProfile RESPONSE STATUS → ${response.statusCode}',
      );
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
      final request = http.MultipartRequest('POST', Uri.parse(url));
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
      final request = http.MultipartRequest('POST', Uri.parse(url));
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
      final response = await _client.get(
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
            ? '${token.substring(0, 20)}...'
            : token}',
      );
      final response = await _client.get(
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
    debugPrint('🔵 [METHOD CALLED] -> getUserMembershipPlan');
    final uri = Uri.parse('$_baseUrl/App/membership/get_user_membership_plan');
    try {
      final response = await _client.post(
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
      final response = await _client.get(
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
      final response = await _client.get(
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
    debugPrint('🔵 [METHOD CALLED] -> rsvpEvent');
    final uri = Uri.parse('$_baseUrl/App/events/rsvp');
    try {
      final response = await _client.post(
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
    debugPrint('🔵 [METHOD CALLED] -> markNotificationRead');
    final uri = Uri.parse('$_baseUrl/App/notifications/read/$notificationId');
    try {
      final response = await _client.put(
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
    debugPrint('🔵 [METHOD CALLED] -> clearNotifications');
    final uri = Uri.parse('$_baseUrl/App/notifications/clear');
    try {
      final response = await _client.delete(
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
      final response = await _client.post(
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
  Future<Map<String, dynamic>> requestPasswordReset({
    required String usernameOrEmail,
  }) async {
    final url = Uri.parse('$_baseUrl/App/auth/forgot_password');

    // Beat Flirt API requires plain text and Base64-encoded text (username_boat)
    final trimmedInput = usernameOrEmail.trim();
    final usernameBoat = base64Encode(utf8.encode(trimmedInput));

    final response = await _client.post(
      url,
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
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

    final response = await _client.post(
      url,
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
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

  //   final response = await _client.post(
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

  //   final response = await _client.post(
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
      final response = await _client.get(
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
    final response = await _client.post(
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
      final response = await _client.get(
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
    final response = await _client.post(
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
    debugPrint('🔵 [METHOD CALLED] -> updatePrivacy');
    final uri = Uri.parse('$_baseUrl/App/user/update_privacy');
    final response = await _client.post(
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

    final response = await _client.post(
      uri,
      headers: _buildHeaders(token: token),
    );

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

    final response = await _client.post(
      uri,
      headers: _buildHeaders(token: token),
    );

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

    final response = await _client.post(
      uri,
      headers: _buildHeaders(token: token),
    );

    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;
    _maybeHandleAuthExpiry(response, body);

    debugPrint('🟢 USER PLAN RESPONSE → ${response.statusCode} | $body');
    return body;
  }

  Future<Map<String, dynamic>> deleteAccount({required String token}) async {
    final uri = Uri.parse('$_baseUrl/App/user/delete_account');
    debugPrint('🔵 DELETE ACCOUNT → $uri');

    final response = await _client.get(
      uri,
      headers: _buildHeaders(token: token),
    );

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
    final uri = Uri.parse('$_baseUrl/App/user/update_password');
    final response = await _client.post(
      uri,
      headers: _buildHeaders(token: token),
      body: jsonEncode({'old_password': oldPassword, 'password': newPassword}),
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
    http.Response response = await _client.post(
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
      response = await _client.post(uri, headers: formHeaders, body: payload);
      body = jsonDecode(response.body) as Map<String, dynamic>;
    }

    _maybeHandleAuthExpiry(response, body);

    debugPrint(
      '🟢 EVENTS RESPONSE → ${response.statusCode} | status=${body['status']}',
    );
    return body;
  }

  Future<NewUserResponse?> fetchNewMembers() async {
    debugPrint('🔵 [METHOD CALLED] -> fetchNewMembers');
    try {
      final response = await _client.post(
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
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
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
    debugPrint('🔵 [METHOD CALLED] -> saveSpeedDate');
    final uri = Uri.parse('$_baseUrl/App/location/save_speed_data');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode(body),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    final message =
        json['message']?.toString() ??
        (json['status']?.toString() == '200' ? 'Success' : 'Request failed');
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
    debugPrint('🔵 [METHOD CALLED] -> deleteSpeedDate');
    final uri = Uri.parse('$_baseUrl/App/location/delete_my_speed_date');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'speed_date_id': speedDateId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    final message =
        json['message']?.toString() ??
        (json['status']?.toString() == '200' ? 'Success' : 'Request failed');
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
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    if (json is Map<String, dynamic>) {
      return json;
    }
    return <String, dynamic>{};
  }

  // ═══════════════════════════════════════════════════════════════════
  // SINGLE PROFILE SCREEN API METHODS
  // ═══════════════════════════════════════════════════════════════════

  Future<bool> checkUserBlocked({
    required String token,
    required String sign,
    required String profileUserId,
    required String loginUserId,
  }) async {
    debugPrint('🔵 [METHOD CALLED] -> checkUserBlocked');
    final uri = Uri.parse('$_baseUrl/App/profile/check_user_blocked');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({
        'profile_user_id': profileUserId,
        'login_user_id': loginUserId,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json['status']?.toString() == '200' &&
        json['data']?.toString() == '1';
  }

  Future<SingleUserProfile> getSingleUserProfileDetail({
    required String token,
    required String sign,
    required String userId,
  }) async {
    debugPrint('🔵 [METHOD CALLED] -> getSingleUserProfileDetail');
    final uri = Uri.parse('$_baseUrl/App/profile/signle_user_profile');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'user_id': userId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    if (json['status']?.toString() == '200') {
      return SingleUserProfile(Map<String, dynamic>.from(json['data'] as Map));
    }
    throw ApiException(
      message: json['message']?.toString() ?? 'Unable to load profile',
    );
  }

  Future<List<ProfileImage>> getProfileImages({
    required String token,
    required String sign,
    required String userId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/profile/signle_user_profile_image');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'user_id': userId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    if (json['status']?.toString() != '200') return <ProfileImage>[];
    final data = json['data'];
    if (data is! List) return <ProfileImage>[];
    return data
        .whereType<Map>()
        .map((e) => ProfileImage(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<ProfileAlbum>> getAlbums({
    required String token,
    required String sign,
    required String userId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/profile/get_all_album');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'user_id': userId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    if (json['status']?.toString() != '200') return <ProfileAlbum>[];
    final data = json['data'];
    if (data is! List) return <ProfileAlbum>[];
    return data
        .whereType<Map>()
        .map((e) => ProfileAlbum(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<ProfileVideo>> getApprovedVideos({
    required String token,
    required String sign,
    required String userId,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/App/profile/signle_user_profile_approve_video',
    );
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'user_id': userId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    if (json['status']?.toString() != '200') return <ProfileVideo>[];
    final data = json['data'];
    if (data is! List) return <ProfileVideo>[];
    return data
        .whereType<Map>()
        .map((e) => ProfileVideo(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<AlbumMedia>> getAlbumMedia({
    required String token,
    required String sign,
    required String albumId,
    required String userId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/profile/get_album_image');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'album_id': albumId, 'user_id': userId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    if (json['status']?.toString() != '200') return <AlbumMedia>[];
    final data = json['data'];
    if (data is! List) return <AlbumMedia>[];
    return data
        .whereType<Map>()
        .map((e) => AlbumMedia(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> insertWhoIViewed({
    required String token,
    required String sign,
    required String loginUserId,
    required String profileUserId,
  }) async {
    debugPrint('🔵 [METHOD CALLED] -> insertWhoIViewed');
    final uri = Uri.parse('$_baseUrl/App/profile/who_i_viewed_insert');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({
        'login_user_id': loginUserId,
        'profile_user_id': profileUserId,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
  }

  Future<ProfileInteractionState> getInteractionState({
    required String token,
    required String sign,
    required String profileUserId,
    required String loginUserId,
  }) async {
    debugPrint('🔵 [METHOD CALLED] -> getInteractionState');
    Future<Map<String, dynamic>> call(String path) async {
      final uri = Uri.parse('$_baseUrl/App$path');
      final response = await _client.post(
        uri,
        headers: _speedDateHeaders(token, sign),
        body: jsonEncode({
          'recieved_id': profileUserId,
          'login_user_id': loginUserId,
        }),
      );
      final json = jsonDecode(response.body);
      _maybeHandleAuthExpiry(
        response,
        json is Map<String, dynamic> ? json : null,
      );
      return json is Map<String, dynamic> ? json : <String, dynamic>{};
    }

    final friend = await call('/profile/view_friend_request');
    final like = await call('/profile/view_like_request');
    final validate = await call('/profile/view_validate_request');
    final remember = await call('/profile/view_remember_request');
    final notes = await call('/profile/view_notes_request');

    return ProfileInteractionState(
      friendCount: _count(friend),
      friendStatus: _requestStatus(friend),
      likeCount: _count(like),
      likeStatus: _requestStatus(like),
      validateCount: _count(validate),
      validateStatus: _requestStatus(validate),
      rememberCount: _count(remember),
      rememberStatus: _requestStatus(remember),
      notesCount: _count(notes),
      notesStatus: _requestStatus(notes),
    );
  }

  static int _count(Map<String, dynamic> json) {
    if (json['status']?.toString() != '200' || json['data'] is! Map) return 0;
    final countVal = (json['data'] as Map)['all_request_count'];
    if (countVal == null) return 0;
    if (countVal is int) return countVal;
    return int.tryParse(countVal.toString()) ?? 0;
  }

  static String _requestStatus(Map<String, dynamic> json) {
    if (json['status']?.toString() != '200' || json['data'] is! Map) return '';
    return (json['data'] as Map)['request_status']?.toString() ?? '';
  }

  Future<String> sendFriendRequest({
    required String token,
    required String sign,
    required String senderId,
    required String receivedId,
  }) {
    return _profileAction(token, sign, '/profile/send_friend_request', {
      'sendor_id': senderId,
      'recieved_id': receivedId,
    });
  }

  Future<String> sendLike({
    required String token,
    required String sign,
    required String senderId,
    required String receivedId,
    required String status,
  }) {
    return _profileAction(token, sign, '/profile/send_like', {
      'sendor_id': senderId,
      'recieved_id': receivedId,
      'status': status,
    });
  }

  Future<String> sendValidate({
    required String token,
    required String sign,
    required String senderId,
    required String receivedId,
    required String message,
  }) {
    return _profileAction(token, sign, '/profile/send_validate', {
      'sendor_id': senderId,
      'recieved_id': receivedId,
      'message': message,
    });
  }

  Future<String> deleteValidate({
    required String token,
    required String sign,
    required String senderId,
    required String receivedId,
  }) {
    return _profileAction(token, sign, '/profile/delete_validate', {
      'sendor_id': senderId,
      'recieved_id': receivedId,
    });
  }

  Future<String> sendRemember({
    required String token,
    required String sign,
    required String senderId,
    required String receivedId,
  }) {
    return _profileAction(token, sign, '/profile/send_remember', {
      'sendor_id': senderId,
      'recieved_id': receivedId,
    });
  }

  Future<String> sendNotes({
    required String token,
    required String sign,
    required String senderId,
    required String receivedId,
    required String message,
  }) {
    return _profileAction(token, sign, '/profile/send_notes', {
      'sendor_id': senderId,
      'recieved_id': receivedId,
      'message': message,
    });
  }

  Future<String?> viewSentNotes({
    required String token,
    required String sign,
    required String senderId,
    required String receivedId,
  }) async {
    debugPrint('🔵 [METHOD CALLED] -> viewSentNotes');
    final uri = Uri.parse('$_baseUrl/App/profile/view_send_notes');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'sendor_id': senderId, 'recieved_id': receivedId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    if (json['status']?.toString() == '200' && json['data'] is Map) {
      return (json['data'] as Map)['message']?.toString();
    }
    return null;
  }

  Future<String> sendBlock({
    required String token,
    required String sign,
    required String senderId,
    required String receivedId,
  }) {
    return _profileAction(token, sign, '/profile/send_block', {
      'sendor_id': senderId,
      'recieved_id': receivedId,
    });
  }

  Future<String> _profileAction(
    String token,
    String sign,
    String path,
    Map<String, dynamic> body,
  ) async {
    debugPrint('🔵 [METHOD CALLED] -> _profileAction');
    final uri = Uri.parse('$_baseUrl/App$path');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode(body),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    final message =
        json['message']?.toString() ??
        (json['status']?.toString() == '200' ? 'Success' : 'Request failed');
    if (json['status']?.toString() != '200') {
      throw ApiException(message: message);
    }
    return message;
  }

  // ═══════════════════════════════════════════════════════════════════
  // LANDING PAGE API METHODS
  // ═══════════════════════════════════════════════════════════════════

  static const String _crmBase =
      'https://crm.technoderivation.com/api/App/admin/user';
  static const String _ipApiUrl = 'https://ipapi.co/json/';

  Future<bool> subscribeNewsletter(String email) async {
    debugPrint('🔵 [METHOD CALLED] -> subscribeNewsletter');
    final body = jsonEncode({'email': email});
    try {
      final res = await _client.post(
        Uri.parse('$_crmBase/add_beatflirt_event_newsletter'),
        headers: const {'Content-Type': 'application/json'},
        body: body,
      );
      return _ok(res);
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> submitBooking({
    required String name,
    required String email,
    required String countryCode,
    required String phone,
    required String message,
  }) async {
    debugPrint('🔵 [METHOD CALLED] -> submitBooking');
    final body = jsonEncode({
      'name': name,
      'email': email,
      'coutry_code': countryCode,
      'phone': phone,
      'message': message,
    });
    try {
      final res = await _client.post(
        Uri.parse('$_crmBase/add_beatflirt_event_query'),
        headers: const {'Content-Type': 'application/json'},
        body: body,
      );
      return _ok(res);
    } catch (e) {
      rethrow;
    }
  }

  Future<String?> detectCountryCode() async {
    debugPrint('🔵 [METHOD CALLED] -> detectCountryCode');
    try {
      final res = await _client.get(Uri.parse(_ipApiUrl));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return data['country_calling_code'] as String?;
      }
    } catch (e) {
      // ignore
    }
    return null;
  }

  bool _ok(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      return false;
    }
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map && decoded['status'] != null) {
        return decoded['status'].toString() == '200';
      }
    } catch (_) {}
    return false;
  }

  // ═══════════════════════════════════════════════════════════════════
  // GOOGLE PLACES API METHODS
  // ═══════════════════════════════════════════════════════════════════

  Future<List<LocationSuggestion>> searchPlacesAutocomplete(
    String input,
  ) async {
    final uri = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/autocomplete/json?input=${Uri.encodeQueryComponent(input)}&key=AIzaSyDTYoTj_UeBdzy9d3_-kNngDpwqQIzKDJk',
    );
    final response = await _client.get(uri);
    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      if (decoded['predictions'] is List) {
        return (decoded['predictions'] as List)
            .whereType<Map>()
            .map(
              (m) => LocationSuggestion(
                name: (m['description'] ?? m['name'] ?? '').toString(),
                placeId: (m['place_id'] ?? '').toString(),
              ),
            )
            .where((e) => e.name.isNotEmpty && e.placeId.isNotEmpty)
            .toList();
      }
    }
    return <LocationSuggestion>[];
  }

  Future<Map<String, dynamic>?> getPlaceDetails(String placeId) async {
    final uri = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&fields=geometry&key=AIzaSyDTYoTj_UeBdzy9d3_-kNngDpwqQIzKDJk',
    );
    final response = await _client.get(uri);
    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      final geometry = decoded['result']?['geometry'];
      final lat = geometry?['location']?['lat']?.toString();
      final lng = geometry?['location']?['lng']?.toString();
      if (lat != null && lng != null) {
        return {
          'lat': lat,
          'lng': lng,
          'map_url': 'https://maps.google.com/?q=$lat,$lng',
        };
      }
    }
    return null;
  }

  // ═══════════════════════════════════════════════════════════════════
  // CELEBRITY PANEL API METHODS
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getChocolateFactoryData({
    required String token,
    required String sign,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/App/payperclick/get_chocolate_factory_data',
    );
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'user_type': 'me'}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getAllChocolateFactoryData({
    required String token,
    required String sign,
    required int ageMin,
    required int ageMax,
    required int heightMin,
    required int heightMax,
    required int weightMin,
    required int weightMax,
    required List<String> preferences,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/App/payperclick/get_all_chocolate_factory_data',
    );
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({
        'age_minvalue': ageMin,
        'age_maxvalue': ageMax,
        'height_minvalue': heightMin,
        'height_maxvalue': heightMax,
        'weight_minvalue': weightMin,
        'weight_maxvalue': weightMax,
        'preferencesArray': preferences,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getSingleChocolateFactoryDetail({
    required String token,
    required String sign,
    required String id,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/App/payperclick/get_single_chocolate_factory',
    );
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'id': id}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getUserCalendarDetails({
    required String token,
    required String sign,
    required String payPerId,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/App/payperclick/get_user_calender_details',
    );
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'pay_per_id': payPerId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> payPerUserApproveImage({
    required String token,
    required String sign,
    required String payPerId,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/App/payperclick/pay_per_user_approve_image',
    );
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'pay_per_id': payPerId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> payPerUserApproveVideo({
    required String token,
    required String sign,
    required String payPerId,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/App/payperclick/pay_per_user_approve_video',
    );
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'pay_per_id': payPerId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getAllReview({
    required String token,
    required String sign,
    required String payPerId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/get_all_review');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'pay_per_id': payPerId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> saveReview({
    required String token,
    required String sign,
    required String payPerId,
    required int starCount,
    required String message,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/save_review');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({
        'pay_per_id': payPerId,
        'star_count': starCount,
        'message': message,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> payPerClickTermsCondition({
    required String token,
    required String sign,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/auth/pay_per_click_terms_condition');
    final response = await _client.get(
      uri,
      headers: _speedDateHeaders(token, sign),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> checkChocolateFactoryPost({
    required String token,
    required String sign,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/App/payperclick/check_chocolate_factory_post',
    );
    final response = await _client.get(
      uri,
      headers: _speedDateHeaders(token, sign),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> checkChocolateFactoryPopup({
    required String token,
    required String sign,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/App/payperclick/check_chocolate_factory_popup',
    );
    final response = await _client.get(
      uri,
      headers: _speedDateHeaders(token, sign),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  // ═══════════════════════════════════════════════════════════════════
  // VIEWED ME API METHODS
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getViewedMe({
    required String token,
    required String sign,
    required Map<String, dynamic> filter,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/viewed_me');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode(filter),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> createChatRoom({
    required String token,
    required String sign,
    required String fromUser,
    required String toUser,
    required String lastLogin,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/create_chat_room');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({
        'from_user': fromUser,
        'to_user': toUser,
        'last_login': lastLogin,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  // ═══════════════════════════════════════════════════════════════════
  // LIKES API METHODS
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getLikes({
    required String token,
    required String sign,
    required Map<String, dynamic> filter,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/feed/get_all_like_request');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode(filter),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  // ═══════════════════════════════════════════════════════════════════
  // FAVORITES API METHODS
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getFavorites({
    required String token,
    required String sign,
    required Map<String, dynamic> filter,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/feed/get_all_remember_request');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode(filter),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  // ═══════════════════════════════════════════════════════════════════
  // BLOCKLIST API METHODS
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getBlockedUsers({
    required String token,
    required String sign,
    required Map<String, dynamic> filter,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/feed/get_all_blocked_request');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode(filter),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> unblockUser({
    required String token,
    required String sign,
    required String deleteId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/profile/user_unblock');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({'delete_id': deleteId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  // ═══════════════════════════════════════════════════════════════════
  // FRIEND API METHODS
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>> getAllFriendRequest({
    required String token,
    required String sign,
    required Map<String, dynamic> filter,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/feed/get_all_friend_request');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode(filter),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> acceptFriendRequest({
    required String token,
    required String sign,
    required String senderId,
    required String status,
    String? friendRequestId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/feed/accept_friend_request');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({
        'id': friendRequestId ?? senderId,
        'status': status,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getPendingFriendRequests({
    required String token,
    required String sign,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/feed/get_all_friend_request');
    final response = await _client.post(
      uri,
      headers: _speedDateHeaders(token, sign),
      body: jsonEncode({
        'type': 'pending',
        'search_keyword': '',
        'lat': '0',
        'lng': '0',
        'profileTypeArray': <String>[],
      }),
    );
    final json = jsonDecode(response.body);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> editSingleProfileDetails({
    required String token,
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/edit_single_profile_details');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> editCoupleProfileDetails({
    required String token,
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/edit_couple_profile_details');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getSingleUserProfileImage({
    required String token,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/signle_user_profile_image');
    final response = await _client.get(
      uri,
      headers: _buildHeaders(token: token),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getMyAlbums({required String token}) async {
    final uri = Uri.parse('$_baseUrl/App/user/get_all_album');
    final response = await _client.get(
      uri,
      headers: _buildHeaders(token: token),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getAllApprovedAlbumImages({
    required String token,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/get_all_approve_album_image');
    final response = await _client.get(
      uri,
      headers: _buildHeaders(token: token),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getAllPendingAlbumImages({
    required String token,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/get_all_pending_album_image');
    final response = await _client.get(
      uri,
      headers: _buildHeaders(token: token),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getAlbumImages({
    required String token,
    required String albumId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/get_album_image');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'album_id': albumId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> createProfileAlbum({
    required String token,
    required String name,
    required String password,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/create_profile_album');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'album_name': name, 'album_password': password}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> uploadImageMultiple({
    required String token,
    required String base64Image,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/upload/imageuploadMultiple');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'image': [
          {'image': base64Image},
        ],
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> linkImageToAlbum({
    required String token,
    required String imageName,
    required String albumId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/single_user_mutiple_album_image');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'image': imageName, 'album_id': albumId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getAlbumDetails({
    required String token,
    required String albumId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/get_album_details');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'album_id': albumId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> updateProfileAlbum({
    required String token,
    required String albumId,
    required String name,
    required String password,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/update_profile_album');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'album_id': albumId,
        'album_name': name,
        'album_password': password,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> deleteAlbum({
    required String token,
    required String albumId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/delete_album');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'album_id': albumId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getMyApprovedVideos({
    required String token,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/App/user/signle_user_profile_approve_video',
    );
    final response = await _client.get(
      uri,
      headers: _buildHeaders(token: token),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getPendingVideos({required String token}) async {
    final uri = Uri.parse(
      '$_baseUrl/App/user/signle_user_profile_pending_video',
    );
    final response = await _client.get(
      uri,
      headers: _buildHeaders(token: token),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> deleteProfileVideo({
    required String token,
    required String videoId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/delete_profile_video');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'video_id': videoId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getApprovedPhotos({
    required String token,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/App/user/signle_user_profile_approve_image',
    );
    final response = await _client.get(
      uri,
      headers: _buildHeaders(token: token),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getPendingPhotos({required String token}) async {
    final uri = Uri.parse(
      '$_baseUrl/App/user/signle_user_profile_pending_image',
    );
    final response = await _client.get(
      uri,
      headers: _buildHeaders(token: token),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> uploadImageBase64({
    required String token,
    required String base64Image,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/upload/imageupload');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'image': base64Image}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> uploadRawImage({
    required String token,
    required String filePath,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/upload/imageupload');
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_buildHeaders(token: token));
    request.files.add(await http.MultipartFile.fromPath('file', filePath));
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> linkProfileImage({
    required String token,
    required String imageName,
    required String profileType,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/upload_profile_image');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'image': imageName,
        'profile_image': imageName,
        'profile_type': profileType,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> editProfileImage({
    required String token,
    required String imageId,
    required String imageName,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/edit_profile_image');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'image_id': imageId,
        'image': imageName,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> uploadProfileVideo({
    required String token,
    required String profileVideo,
    required String profileType,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/upload_profile_video');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'video': profileVideo,
        'profile_video': profileVideo,
        'profile_type': profileType,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> deleteProfileImage({
    required String token,
    required String imageId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/delete_profile_image');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'image_id': imageId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> updateSetProfileImage({
    required String token,
    required String imageId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/update_set_profile_image');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'image_id': imageId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> setApprovedAsProfileImage({
    required String token,
    required String imageName,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/upload_profile_image');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'image': imageName}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> editSingleProfileInterest({
    required String token,
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/edit_single_profile_interest');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(
      response,
      json is Map<String, dynamic> ? json : null,
    );
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getSingleTicketBooking({
    required String token,
    required String eventId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/events/get_single_ticket_booking');
    final response = await _client.post(
      uri,
      headers: _buildHeaders(token: token),
      body: jsonEncode({'event_id': eventId}),
    );
    final Map<String, dynamic> body =
        jsonDecode(response.body) as Map<String, dynamic>;
    _maybeHandleAuthExpiry(response, body);
    return body;
  }

  // ---- MISSING APIS INTEGRATION ----

  Future<Map<String, dynamic>> getUserVerification({
    required String userId,
    required String profileType,
    required String username,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/auth/get_user_verification');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': userId,
        'profile_type': profileType,
        'username': username,
      }),
    );
    final json = jsonDecode(response.body);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getTermPolicy() async {
    final uri = Uri.parse('$_baseUrl/App/auth/term_policy');
    final response = await _client.get(uri);
    final json = jsonDecode(response.body);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getPrivacyPolicy() async {
    final uri = Uri.parse('$_baseUrl/App/auth/privecy_policy');
    final response = await _client.get(uri);
    final json = jsonDecode(response.body);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getLandingPageData() async {
    final uri = Uri.parse('$_baseUrl/App/auth/getLandingPageData');
    final response = await _client.get(uri);
    final json = jsonDecode(response.body);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> updateSingleProfileInterest({
    required String token,
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/update_single_profile_interest');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> updateCoupleProfileInterest({
    required String token,
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/update_couple_profile_interest');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getUserVideos({
    required String token,
    required String types,
    required int page,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/user/videos');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'types': types,
        'page': page,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getAllPendingFriendRequests({
    required String token,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/feed/get_all_pending_friend_request');
    final response = await _client.get(
      uri,
      headers: _buildHeaders(token: token),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> updateNotificationEventCount({
    required String token,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/notification/update_event_count');
    final response = await _client.get(
      uri,
      headers: _buildHeaders(token: token),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> uploadPayPerClickImage({
    required String token,
    required String image,
    required String price,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/upload_profile_image');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'image': image,
        'price': price,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> uploadPayPerClickVideo({
    required String token,
    required String video,
    required String price,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/upload_profile_video');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'video': video,
        'price': price,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> deletePayPerClickImage({
    required String token,
    required String imageId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/delete_profile_image');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'image_id': imageId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> deletePayPerClickVideo({
    required String token,
    required String videoId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/delete_profile_video');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'video_id': videoId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> editPayPerClickImage({
    required String token,
    required String imageId,
    required String price,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/edit_profile_image');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'image_id': imageId,
        'price': price,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getAllPayPerPrice({
    required String token,
    required String type,
    required int page,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/get_all_pay_per_price');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'type': type,
        'page': page,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> savePayPerImagePayment({
    required String token,
    required String payPerId,
    required String paymentNonce,
    required String amount,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/save_pay_per_image_payment');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'pay_per_id': payPerId,
        'paymentNonce': paymentNonce,
        'amount': amount,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> savePayPerVideoPayment({
    required String token,
    required String payPerId,
    required String paymentNonce,
    required String amount,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/save_pay_per_video_payment');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'pay_per_id': payPerId,
        'paymentNonce': paymentNonce,
        'amount': amount,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> showImageAllPayment({
    required String token,
    required String imageId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/show_image_all_payment');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'image_id': imageId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> showVideoAllPayment({
    required String token,
    required String videoId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/show_video_all_payment');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'video_id': videoId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getSingleUserProfileApproveImage({
    required String token,
    required String userId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/signle_user_profile_approve_image');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'user_id': userId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getSingleUserProfileApproveVideo({
    required String token,
    required String userId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/signle_user_profile_approve_video');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'user_id': userId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getSingleUserProfilePendingImage({
    required String token,
    required String userId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/signle_user_profile_pending_image');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'user_id': userId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getSingleUserProfilePendingVideo({
    required String token,
    required String userId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/signle_user_profile_pending_video');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'user_id': userId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> saveChocolateData({
    required String token,
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/save_chocolate_data');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> updateChocolateData({
    required String token,
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/update_chocolate_data');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> saveFeedback({
    required String token,
    required String feedback,
    required double rating,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/save_feedback');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'feedback': feedback,
        'rating': rating,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> addCalendarData({
    required String token,
    required String date,
    required String startTime,
    required String endTime,
    required String title,
    required String description,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/add_calender_data');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'date': date,
        'start_time': startTime,
        'end_time': endTime,
        'title': title,
        'description': description,
      }),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getCalendarDetails({
    required String token,
    required String date,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/get_calender_details');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'date': date}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> removeCalendarDetails({
    required String token,
    required String calendarId,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/payperclick/remove_calender_details');
    final response = await _client.post(
      uri,
      headers: {
        ..._buildHeaders(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'calender_id': calendarId}),
    );
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> uploadRawVideo({
    required String token,
    required String filePath,
  }) async {
    final uri = Uri.parse('$_baseUrl/App/upload/videoupload');
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_buildHeaders(token: token));
    request.files.add(await http.MultipartFile.fromPath('file', filePath));
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    final json = jsonDecode(response.body);
    _maybeHandleAuthExpiry(response, json is Map<String, dynamic> ? json : null);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> nodeUserLogin({
    required String username,
    required String accessToken,
    required String user,
  }) async {
    final uri = Uri.parse('https://node.technoderivation.com:3301/user/login');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'username': username,
        'Access-Token': accessToken,
        'user': user,
      },
    );
    final json = jsonDecode(response.body);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> addBeatflirtEventNewsletter({
    required String email,
  }) async {
    final uri = Uri.parse('https://crm.technoderivation.com/api/App/admin/user/add_beatflirt_event_newsletter');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );
    final json = jsonDecode(response.body);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> addBeatflirtEventQuery({
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse('https://crm.technoderivation.com/api/App/admin/user/add_beatflirt_event_query');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    final json = jsonDecode(response.body);
    return json is Map<String, dynamic> ? json : <String, dynamic>{};
  }

}

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException({required this.message, this.statusCode});

  @override
  String toString() => 'ApiException: $message (Code: $statusCode)';
}

class LoggingClient extends http.BaseClient {
  final http.Client _inner;

  LoggingClient(this._inner);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    debugPrint('🔵 [METHOD CALLED] -> send');
    debugPrint('🔵 [API REQUEST] -> ${request.method} ${request.url}');
    debugPrint('🔵 [HEADERS] -> ${request.headers}');
    if (request is http.Request) {
      if (request.body.isNotEmpty && request.body.length < 5000) {
        debugPrint('🔵 [BODY] -> ${request.body}');
      }
    }

    http.StreamedResponse response;
    try {
      response = await _inner.send(request);
    } catch (e) {
      if (e is SocketException ||
          e.toString().contains('SocketException') ||
          e.toString().contains('Failed host lookup') ||
          e.toString().contains('Network is unreachable') ||
          e.toString().contains('Connection timed out') ||
          e.toString().contains('Connection refused')) {
        CustomSnackbar.show(
          'Connection Error',
          'Check your internet connection and try again.',
          isError: true,
        );
      }
      rethrow;
    }

    // To read the response body, we must read the stream and create a new response
    final bytes = await response.stream.toBytes();
    final bodyString = utf8.decode(bytes);

    debugPrint('🟢 [API RESPONSE] -> Status ${response.statusCode}');
    if (bodyString.length < 10000) {
      debugPrint('🟢 [RESPONSE BODY] -> $bodyString');
    } else {
      debugPrint(
        '🟢 [RESPONSE BODY] -> (Too large to print, ${bodyString.length} bytes)',
      );
    }

    return http.StreamedResponse(
      Stream.fromIterable([bytes]),
      response.statusCode,
      contentLength: response.contentLength,
      request: response.request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }
}
