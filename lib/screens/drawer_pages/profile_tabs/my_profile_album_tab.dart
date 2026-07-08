import 'dart:convert';
import 'dart:io';
import 'package:beatflirt/Api_services/api_service.dart';
import 'package:beatflirt/providers/profile_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

// Native Imports from BeatFlirt project structure
import 'package:beatflirt/core/services/token_services.dart';
import '../../../core/utils/custom_snackbar.dart';
import 'package:cached_network_image/cached_network_image.dart';

// ==========================================
// 1. DATA MODELS
// ==========================================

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

// ==========================================
// 2. NATIVE-INTEGRATED ALBUM SERVICE (WITH TRIPLE-SAFEGUARDS)
// ==========================================

class AlbumService {
  static const String baseUrl = 'https://app.beatflirtevent.com/App';
  final TokenService _tokenService = TokenService();

  // Bulletproof token retriever (inspects TokenService & scans SharedPreferences fallback)
  Future<String?> _getToken() async {
    // 1. Try native TokenService first
    try {
      final token = await _tokenService.getAccessToken();
      if (token != null && token.trim().isNotEmpty) {
        debugPrint('🔑 [AlbumService] Active token from TokenService: $token');
        return token;
      }
    } catch (e) {
      debugPrint('⚠️ [AlbumService] TokenService lookup error: $e');
    }

    // 2. Fallback: Automatically search SharedPreferences for any token key
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      debugPrint('ℹ️ [AlbumService] SharedPreferences active keys list: $keys');

      for (final key in keys) {
        if (key.toLowerCase().contains('token')) {
          final val = prefs.get(key);
          if (val is String && val.trim().isNotEmpty) {
            debugPrint(
              '🔑 [AlbumService] Fallback token found in SharedPreferences [$key]: $val',
            );
            return val;
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ [AlbumService] SharedPreferences lookup error: $e');
    }

    debugPrint(
      '❌ [AlbumService] Could not find any active authentication token!',
    );
    return null;
  }

  // Generates complete authorization header payload with custom tokens, signs, and session cookies
  Future<Map<String, String>> _getHeaders() async {
    final token = await _getToken();

    // Core standard JSON headers
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (token != null && token.isNotEmpty) {
      h['Authorization'] = 'Bearer $token';
      h['access-token'] = token;
      h['Access-Token'] = token;
      h['token'] = token;
      h['Token'] = token;
    }

    // Capture Native cryptographic access-sign if available
    try {
      final sign = await _tokenService.getAccessSign();
      if (sign != null && sign.isNotEmpty) {
        h['Access-Sign'] = sign;
        h['access-sign'] = sign;
      }
    } catch (e) {
      debugPrint('⚠️ [AlbumService] AccessSign retrieval error: $e');
    }

    // Merge in ApiService Cookies / session data
    try {
      final nativeHeaders = ApiService.buildAuthHeaders(token: token);
      if (nativeHeaders.containsKey('Cookie')) {
        h['Cookie'] = nativeHeaders['Cookie']!;
      }
    } catch (e) {
      debugPrint('⚠️ [AlbumService] ApiService Cookie building error: $e');
    }

    debugPrint('➡️ [AlbumService Headers] Outgoing payload headers: $h');
    return h;
  }

  // 1. Get all albums (GET)
  Future<List<AlbumModel>> getAllAlbums() async {
    final url = '$baseUrl/user/get_all_album';
    debugPrint('➡️ [AlbumService GET] URL: $url');
    try {
      final headers = await _getHeaders();
      final response = await http.get(Uri.parse(url), headers: headers);
      debugPrint(
        '⬅️ [AlbumService GET] Response (${response.statusCode}): ${response.body}',
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded['status'] == '200' && decoded['data'] is List) {
          return (decoded['data'] as List)
              .map((item) => AlbumModel.fromJson(item))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('❌ [AlbumService GET] Exception: $e');
    }
    return [];
  }

  // 2. Get all approved album images (GET)
  Future<List<String>> getAllApprovedAlbumImages() async {
    final url = '$baseUrl/user/get_all_approve_album_image';
    try {
      final headers = await _getHeaders();
      final response = await http.get(Uri.parse(url), headers: headers);
      debugPrint(
        '⬅️ [AlbumService Approved Images] Response (${response.statusCode}): ${response.body}',
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded['status'] == '200' && decoded['data'] is List) {
          return (decoded['data'] as List)
              .map((e) => e['image'].toString())
              .toList();
        }
      }
    } catch (e) {
      debugPrint('❌ [AlbumService GET] Exception: $e');
    }
    return [];
  }

  // 3. Get all pending album images (GET)
  Future<List<String>> getAllPendingAlbumImages() async {
    final url = '$baseUrl/user/get_all_pending_album_image';
    try {
      final headers = await _getHeaders();
      final response = await http.get(Uri.parse(url), headers: headers);
      debugPrint(
        '⬅️ [AlbumService Pending Images] Response (${response.statusCode}): ${response.body}',
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded['status'] == '200' && decoded['data'] is List) {
          return (decoded['data'] as List)
              .map((e) => e['image'].toString())
              .toList();
        }
      }
    } catch (e) {
      debugPrint('❌ [AlbumService GET] Exception: $e');
    }
    return [];
  }

  // Get pending album images for a specific album (GET filtered)
  Future<List<AlbumImageModel>> getPendingAlbumImages(String albumId) async {
    final url = '$baseUrl/user/get_all_pending_album_image';
    try {
      final headers = await _getHeaders();
      final response = await http.get(Uri.parse(url), headers: headers);
      debugPrint(
        '⬅️ [AlbumService Pending Images] Response (${response.statusCode}): ${response.body}',
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded['status'] == '200' && decoded['data'] is List) {
          return (decoded['data'] as List)
              .map((item) => AlbumImageModel.fromJson(item))
              .where((item) => item.albumId == albumId)
              .toList();
        }
      }
    } catch (e) {
      debugPrint('❌ [AlbumService GET Pending] Exception: $e');
    }
    return [];
  }

  // 4 & View. Get album images for a specific album (POST - JSON payload)
  Future<List<AlbumImageModel>> getAlbumImages(String albumId) async {
    final url = '$baseUrl/user/get_album_image';
    final payload = {'album_id': albumId};
    debugPrint('➡️ [AlbumService POST] URL: $url | Payload: $payload');
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(payload),
      );
      debugPrint(
        '⬅️ [AlbumService POST] Response (${response.statusCode}): ${response.body}',
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded['status'] == '200' && decoded['data'] is List) {
          return (decoded['data'] as List)
              .map((item) => AlbumImageModel.fromJson(item))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('❌ [AlbumService POST] Exception: $e');
    }
    return [];
  }

  // 5. Create profile album (POST - JSON payload)
  Future<bool> createProfileAlbum(String name, String password) async {
    final url = '$baseUrl/user/create_profile_album';
    final payload = {'album_name': name, 'album_password': password};
    debugPrint('➡️ [AlbumService POST] URL: $url | Payload: $payload');
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(payload),
      );
      debugPrint(
        '⬅️ [AlbumService POST] Response (${response.statusCode}): ${response.body}',
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return decoded['status'] == '200';
      }
    } catch (e) {
      debugPrint('❌ [AlbumService POST] Exception: $e');
    }
    return false;
  }

  // Popup Action 1: Upload image base64 (POST - JSON payload)
  Future<List<String>> uploadImageMultiple(List<String> base64Images) async {
    final url = '$baseUrl/upload/imageuploadMultiple';
    final payload = {
      'image': base64Images.map((b) => {'image': b}).toList(),
    };
    debugPrint(
      '➡️ [AlbumService JSON POST] URL: $url | Payload snippet: ${jsonEncode(payload).substring(0, 100)}...',
    );
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(payload),
      );
      debugPrint(
        '⬅️ [AlbumService JSON POST] Response (${response.statusCode}): ${response.body}',
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if ((decoded['status'] == '200' || decoded['status']?.toString() == '200') &&
            decoded['data'] is List) {
          return (decoded['data'] as List)
              .map((e) => e['image_name']?.toString() ?? '')
              .where((name) => name.isNotEmpty)
              .toList();
        }
      }
    } catch (e) {
      debugPrint('❌ [AlbumService JSON POST] Exception: $e');
    }
    return [];
  }

  // Popup Action 2: Link image to album (POST - JSON payload)
  Future<bool> linkImageToAlbum(String imageName, String albumId) async {
    final url = '$baseUrl/user/single_user_mutiple_album_image';
    final payload = {'image': imageName, 'album_id': albumId};
    debugPrint('➡️ [AlbumService POST] URL: $url | Payload: $payload');
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(payload),
      );
      debugPrint(
        '⬅️ [AlbumService POST] Response (${response.statusCode}): ${response.body}',
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return decoded['status'] == '200';
      }
    } catch (e) {
      debugPrint('❌ [AlbumService POST] Exception: $e');
    }
    return false;
  }

  // Popup Action 3: Get album details (POST - JSON payload)
  Future<AlbumDetailsModel?> getAlbumDetails(String albumId) async {
    final url = '$baseUrl/user/get_album_details';
    final payload = {'album_id': albumId};
    debugPrint('➡️ [AlbumService POST] URL: $url | Payload: $payload');
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(payload),
      );
      debugPrint(
        '⬅️ [AlbumService POST] Response (${response.statusCode}): ${response.body}',
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded['status'] == '200' && decoded['data'] != null) {
          return AlbumDetailsModel.fromJson(decoded['data']);
        }
      }
    } catch (e) {
      debugPrint('❌ [AlbumService POST] Exception: $e');
    }
    return null;
  }

  // Popup Action 4: Upload video binary (POST - multipart)
  Future<String?> uploadVideo(File videoFile) async {
    final url = '$baseUrl/upload/video_upload';
    debugPrint('➡️ [AlbumService MULTIPART POST] URL: $url');
    try {
      final request = http.MultipartRequest('POST', Uri.parse(url));
      final headers = await _getHeaders();
      headers.removeWhere((k, v) => k.toLowerCase() == 'content-type');
      headers.forEach((key, val) => request.headers[key] = val);
      request.files.add(
        await http.MultipartFile.fromPath('video', videoFile.path),
      );
      debugPrint('➡️ [AlbumService Multipart Request Actual Headers]: ${request.headers}');
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      debugPrint(
        '⬅️ [AlbumService MULTIPART POST] Response (${response.statusCode}): ${response.body}',
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded['status'] == '200' || decoded['status']?.toString() == '200') {
          final data = decoded['data'];
          if (data is String) {
            return data;
          } else if (data is Map) {
            return data['file_name']?.toString() ?? data['image_name']?.toString();
          }
        }
      }
    } catch (e) {
      debugPrint('❌ [AlbumService MULTIPART POST] Exception: $e');
    }
    return null;
  }

  // Popup Action 4.5: Link video to album (POST - JSON payload)
  Future<bool> linkVideoToAlbum(String videoName, String albumId) async {
    final url = '$baseUrl/user/upload_profile_album_video';
    final payload = {'video': videoName, 'album_id': albumId};
    debugPrint('➡️ [AlbumService POST] URL: $url | Payload: $payload');
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(payload),
      );
      debugPrint(
        '⬅️ [AlbumService POST] Response (${response.statusCode}): ${response.body}',
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return decoded['status'] == '200' || decoded['status']?.toString() == '200';
      }
    } catch (e) {
      debugPrint('❌ [AlbumService POST] Exception: $e');
    }
    return false;
  }

  // Popup Action 5: Update profile album (POST - JSON payload)
  Future<bool> updateProfileAlbum(
    String albumId,
    String name,
    String password,
  ) async {
    final url = '$baseUrl/user/update_profile_album';
    final payload = {
      'album_id': albumId,
      'album_name': name,
      'album_password': password,
    };
    debugPrint('➡️ [AlbumService POST] URL: $url | Payload: $payload');
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(payload),
      );
      debugPrint(
        '⬅️ [AlbumService POST] Response (${response.statusCode}): ${response.body}',
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return decoded['status'] == '200';
      }
    } catch (e) {
      debugPrint('❌ [AlbumService POST] Exception: $e');
    }
    return false;
  }

  // 6. Delete album (POST - JSON payload)
  Future<bool> deleteAlbum(String albumId) async {
    final url = '$baseUrl/user/delete_album';
    final payload = {'album_id': albumId};
    debugPrint('➡️ [AlbumService POST] URL: $url | Payload: $payload');
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(payload),
      );
      debugPrint(
        '⬅️ [AlbumService POST] Response (${response.statusCode}): ${response.body}',
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return decoded['status'] == '200';
      }
    } catch (e) {
      debugPrint('❌ [AlbumService POST] Exception: $e');
    }
    return false;
  }
}

// // ==========================================
// // 3. RIVERPOD PROVIDERS
// // ==========================================

// final albumServiceProvider = Provider<AlbumService>((ref) => AlbumService());

// // State provider for active toggles (true = Approved, false = Pending)
// final albumTabProvider = StateProvider<bool>((ref) => true);

// class AlbumsNotifier extends StateNotifier<AsyncValue<List<AlbumModel>>> {
//   final AlbumService _service;

//   AlbumsNotifier(this._service) : super(const AsyncValue.loading()) {
//     fetchAlbums();
//   }

//   Future<void> fetchAlbums() async {
//     state = const AsyncValue.loading();
//     try {
//       final list = await _service.getAllAlbums();
//       state = AsyncValue.data(list);
//     } catch (e, stack) {
//       state = AsyncValue.error(e, stack);
//     }
//   }

//   Future<bool> createAlbum(String name, String password) async {
//     try {
//       final success = await _service.createProfileAlbum(name, password);
//       if (success) {
//         await fetchAlbums();
//       }
//       return success;
//     } catch (e) {
//       return false;
//     }
//   }

//   Future<bool> updateAlbum(String id, String name, String password) async {
//     try {
//       final success = await _service.updateProfileAlbum(id, name, password);
//       if (success) {
//         await fetchAlbums();
//       }
//       return success;
//     } catch (e) {
//       return false;
//     }
//   }

//   Future<bool> deleteAlbum(String id) async {
//     try {
//       final success = await _service.deleteAlbum(id);
//       if (success) {
//         await fetchAlbums();
//       }
//       return success;
//     } catch (e) {
//       return false;
//     }
//   }
// }

// final albumsProvider = StateNotifierProvider<AlbumsNotifier, AsyncValue<List<AlbumModel>>>((ref) {
//   return AlbumsNotifier(ref.watch(albumServiceProvider));
// });

// final approvedAlbumsProvider = Provider<List<AlbumModel>>((ref) {
//   final state = ref.watch(albumsProvider);
//   return state.maybeWhen(
//     data: (list) => list.where((album) => album.status == '1').toList(),
//     orElse: () => [],
//   );
// });

// final pendingAlbumsProvider = Provider<List<AlbumModel>>((ref) {
//   final state = ref.watch(albumsProvider);
//   return state.maybeWhen(
//     data: (list) => list.where((album) => album.status != '1').toList(),
//     orElse: () => [],
//   );
// });

// ==========================================
// 3. RIVERPOD PROVIDERS
// ==========================================

final albumServiceProvider = Provider<AlbumService>((ref) {
  return AlbumService();
});

// State provider replacement for Riverpod 3
// true = Approved, false = Pending
class AlbumTabNotifier extends Notifier<bool> {
  @override
  bool build() {
    return true;
  }

  void setShowApproved(bool value) {
    state = value;
  }
}

final albumTabProvider = NotifierProvider<AlbumTabNotifier, bool>(
  AlbumTabNotifier.new,
);

class SelectedAlbumNotifier extends Notifier<AlbumModel?> {
  @override
  AlbumModel? build() {
    return null;
  }

  void select(AlbumModel? album) {
    state = album;
  }
}

final selectedAlbumProvider =
    NotifierProvider<SelectedAlbumNotifier, AlbumModel?>(
      SelectedAlbumNotifier.new,
    );

class AlbumsNotifier extends AsyncNotifier<List<AlbumModel>> {
  AlbumService get _service => ref.read(albumServiceProvider);

  @override
  Future<List<AlbumModel>> build() async {
    return _service.getAllAlbums();
  }

  Future<void> fetchAlbums() async {
    state = const AsyncValue.loading();

    try {
      final list = await _service.getAllAlbums();
      state = AsyncValue.data(list);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<bool> createAlbum(String name, String password) async {
    try {
      final success = await _service.createProfileAlbum(name, password);

      if (success) {
        await fetchAlbums();
      }

      return success;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateAlbum(String id, String name, String password) async {
    try {
      final success = await _service.updateProfileAlbum(id, name, password);

      if (success) {
        await fetchAlbums();
      }

      return success;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteAlbum(String id) async {
    try {
      final success = await _service.deleteAlbum(id);

      if (success) {
        await fetchAlbums();
      }

      return success;
    } catch (e) {
      return false;
    }
  }
}

final albumsProvider = AsyncNotifierProvider<AlbumsNotifier, List<AlbumModel>>(
  AlbumsNotifier.new,
);

final approvedAlbumsProvider = Provider<List<AlbumModel>>((ref) {
  final state = ref.watch(albumsProvider);

  return state.maybeWhen(
    data: (list) {
      return list.where((album) => album.status == '1').toList();
    },
    orElse: () => [],
  );
});

final pendingAlbumsProvider = Provider<List<AlbumModel>>((ref) {
  final state = ref.watch(albumsProvider);

  return state.maybeWhen(
    data: (list) {
      return list.where((album) => album.status != '1').toList();
    },
    orElse: () => [],
  );
});
// ==========================================
// 4. MAIN WIDGET: MyProfileAlbumTab
// ==========================================

class MyProfileAlbumTab extends ConsumerWidget {
  const MyProfileAlbumTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showApproved = ref.watch(albumTabProvider);
    final albumsState = ref.watch(albumsProvider);
    final selectedAlbum = ref.watch(selectedAlbumProvider);

    final approvedItems = ref.watch(approvedAlbumsProvider);
    final pendingItems = ref.watch(pendingAlbumsProvider);

    final currentList = showApproved ? approvedItems : pendingItems;

    final width = MediaQuery.of(context).size.width;
    final isCompact = width < 380;
    final cardWidth = isCompact ? width - 48 : 220.0;

    if (selectedAlbum != null) {
      return _buildAlbumDetailsView(context, ref, selectedAlbum);
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(albumsProvider.notifier).fetchAlbums(),
      color: Colors.pink,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status toggle tabs (Approved / Pending)
            _buildStatusTabs(context, ref, showApproved),
            const SizedBox(height: 16),

            // Quality Info Strip
            if (showApproved) ...[
              _buildInfoStrip(),
              const SizedBox(height: 16),
            ],

            // Section Title & Action
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your Private\nAlbums',
                    style: TextStyle(
                      fontSize: isCompact ? 26 : 30,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF19001F),
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => _showAddAlbumDialog(context, ref),
                    icon: const Icon(
                      Icons.create_new_folder_outlined,
                      size: 18,
                    ),
                    label: const Text(
                      'Create Album',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF220027),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Albums list or state rendering
            albumsState.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(40.0),
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Color(0xFFFF2D87),
                    ),
                  ),
                ),
              ),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 40,
                      ),
                      const SizedBox(height: 10),
                      Text('Error loading albums: $error'),
                      TextButton(
                        onPressed: () =>
                            ref.read(albumsProvider.notifier).fetchAlbums(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (_) {
                if (currentList.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48.0),
                      child: Text(
                        showApproved
                            ? 'No approved albums found.'
                            : 'No pending albums found.',
                        style: TextStyle(color: Colors.grey[600], fontSize: 16),
                      ),
                    ),
                  );
                }

                return Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: currentList
                      .map(
                        (item) =>
                            _buildAlbumCard(context, ref, item, cardWidth),
                      )
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlbumDetailsView(
    BuildContext context,
    WidgetRef ref,
    AlbumModel album,
  ) {
    final showApproved = ref.watch(albumTabProvider);

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status toggle tabs (Approved / Pending) - exactly below main tab bar like Screenshot 2
          _buildStatusTabs(context, ref, showApproved),
          const SizedBox(height: 16),

          // Back button
          InkWell(
            onTap: () => ref.read(selectedAlbumProvider.notifier).select(null),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.chevron_left, color: Colors.black87, size: 24),
                  SizedBox(width: 4),
                  Text(
                    'Go Back',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Fetch images
          FutureBuilder<List<AlbumImageModel>>(
            future: showApproved
                ? ref.read(albumServiceProvider).getAlbumImages(album.id)
                : ref
                      .read(albumServiceProvider)
                      .getPendingAlbumImages(album.id),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40.0),
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Color(0xFFFF2D87),
                      ),
                    ),
                  ),
                );
              }

              final images = snapshot.data ?? [];

              if (images.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 80.0),
                    child: Text(
                      'No Record Found.....',
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: images.length,
                itemBuilder: (context, index) {
                  return _buildGridItem(context, images[index]);
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatusTabs(
    BuildContext context,
    WidgetRef ref,
    bool showApproved,
  ) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF19001F), Color(0xFF490040)],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildPillTab(
              label: 'Approved',
              selected: showApproved,
              onTap: () {
                ref.read(albumTabProvider.notifier).setShowApproved(true);
              },
            ),
          ),
          Expanded(
            child: _buildPillTab(
              label: 'Pending',
              selected: !showApproved,
              onTap: () {
                ref.read(albumTabProvider.notifier).setShowApproved(false);
              },
            ),
          ),
        ],
      ),
    );
  }
  // // Approved vs Pending toggle
  // Widget _buildStatusTabs(BuildContext context, WidgetRef ref, bool showApproved) {
  //   return Container(
  //     height: 44,
  //     padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
  //     decoration: BoxDecoration(
  //       borderRadius: BorderRadius.circular(22),
  //       gradient: const LinearGradient(
  //         colors: [Color(0xFF19001F), Color(0xFF490040)],
  //       ),
  //     ),
  //     child: Row(
  //       children: [
  //         Expanded(
  //           child: _buildPillTab(
  //             label: 'Approved',
  //             selected: showApproved,
  //             onTap: () => ref.read(albumTabProvider.notifier).state = true,
  //           ),
  //         ),
  //         Expanded(
  //           child: _buildPillTab(
  //             label: 'Pending',
  //             selected: !showApproved,
  //             onTap: () => ref.read(albumTabProvider.notifier).state = false,
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  Widget _buildPillTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFF2D87) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildInfoStrip() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF2D1935)),
        color: const Color(0xFFFDF8FD),
      ),
      child: const Row(
        children: [
          Icon(Icons.collections_outlined, size: 18, color: Color(0xFF490040)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Only high-quality album photos are approved. Avoid contact info in images.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF490040),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Individual Album Card layout
  Widget _buildAlbumCard(
    BuildContext context,
    WidgetRef ref,
    AlbumModel item,
    double cardWidth,
  ) {
    return GestureDetector(
      onTap: () {
        ref.read(selectedAlbumProvider.notifier).select(item);
      },
      child: Container(
        width: cardWidth,
        height: 250,
        decoration: BoxDecoration(
          color: const Color(0xFF2E3539), // Slate grey background
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Card Header: Title & Edit pencil
            Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF19001F), Color(0xFF490040)],
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item.albumName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTapDown: (details) => _showCardPopupMenu(
                      context,
                      ref,
                      item,
                      details.globalPosition,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(4.0),
                      child: Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Card Body: Centered Private Lock Icon
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 64,
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                    if (item.status != '1') ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF2D87).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: const Color(0xFFFF2D87),
                            width: 0.5,
                          ),
                        ),
                        child: const Text(
                          'PENDING',
                          style: TextStyle(
                            color: Color(0xFFFF2D87),
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Precise popup menu overlay positioning
  void _showCardPopupMenu(
    BuildContext context,
    WidgetRef ref,
    AlbumModel item,
    Offset position,
  ) async {
    final result = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx - 100,
        position.dy,
        position.dx,
        position.dy + 100,
      ),
      color: Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: Color(0xFFE0E0E0)),
      ),
      items: [
        const PopupMenuItem<String>(
          value: 'add_photo',
          child: Text(
            'Add Photo',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
          ),
        ),
        const PopupMenuItem<String>(
          value: 'add_video',
          child: Text(
            'Add Video',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
          ),
        ),
        const PopupMenuItem<String>(
          value: 'name_password',
          child: Text(
            'Name & Password',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
          ),
        ),
        const PopupMenuItem<String>(
          value: 'view',
          child: Text(
            'View',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
          ),
        ),
        const PopupMenuItem<String>(
          value: 'delete',
          child: Text(
            'Delete',
            style: TextStyle(
              color: Colors.redAccent,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );

    if (result == null) return;

    switch (result) {
      case 'add_photo':
        _handlePopupAddPhoto(context, ref, item);
        break;
      case 'add_video':
        _handlePopupAddVideo(context, ref, item);
        break;
      case 'name_password':
        _handlePopupNamePassword(context, ref, item);
        break;
      case 'view':
        _handlePopupView(context, ref, item);
        break;
      case 'delete':
        _handlePopupDelete(context, ref, item);
        break;
    }
  }

  // ==========================================
  // 5. POPUP OPTION HANDLERS
  // ==========================================

  // Add Photo: Picker -> Base64 -> Multiple Image Upload -> Link to Album ID -> Refetch
  Future<void> _handlePopupAddPhoto(
    BuildContext context,
    WidgetRef ref,
    AlbumModel item,
  ) async {
    final source = await _chooseMediaSource(context, isVideo: false);
    if (source == null) return;

    List<XFile> pickedFiles = [];
    if (source == ImageSource.gallery) {
      final List<XFile> files = await ImagePicker().pickMultiImage();
      if (files.isEmpty) return;

      // Validation Check: Max 5 images
      if (files.length > 5) {
        CustomSnackbar.show(
          'Validation Error',
          'Maximum 5 images accepted',
          isError: true,
        );
        return;
      }
      pickedFiles = files;
    } else {
      final XFile? file = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
      );
      if (file == null) return;
      pickedFiles = [file];
    }

    final navigator = Navigator.of(context);
    _showLoadingOverlay(context);

    try {
      final service = ref.read(albumServiceProvider);
      List<String> dataUris = [];
      for (final file in pickedFiles) {
        final bytes = await file.readAsBytes();
        final base64Str = base64Encode(bytes);
        final ext = file.path.split('.').last.toLowerCase();
        final mimeType = ext == 'png' ? 'image/png' : 'image/jpeg';
        dataUris.add('data:$mimeType;base64,$base64Str');
      }

      final imageNames = await service.uploadImageMultiple(dataUris);

      if (imageNames.isNotEmpty) {
        bool allLinked = true;
        for (final name in imageNames) {
          final success = await service.linkImageToAlbum(name, item.id);
          if (!success) {
            allLinked = false;
          }
        }
        navigator.pop(); // Dismiss loader safely

        if (allLinked) {
          CustomSnackbar.show(
            'Success',
            'Photo(s) uploaded and linked to album successfully.',
            isError: false,
          );
          ref.read(albumsProvider.notifier).fetchAlbums();
        } else {
          CustomSnackbar.show(
            'Error',
            'Photo(s) uploaded but some links failed.',
            isError: true,
          );
        }
      } else {
        navigator.pop(); // Dismiss loader safely
        CustomSnackbar.show(
          'Error',
          'Failed to upload photo(s).',
          isError: true,
        );
      }
    } catch (e) {
      navigator.pop(); // Dismiss loader safely
      CustomSnackbar.show(
        'Error',
        'Error uploading photo(s): $e',
        isError: true,
      );
    }
  }

  // Add Video: Pick -> Multipart Video Upload -> Refetch
  Future<void> _handlePopupAddVideo(
    BuildContext context,
    WidgetRef ref,
    AlbumModel item,
  ) async {
    final pickedFile = await ImagePicker().pickVideo(
      source: ImageSource.gallery,
    );
    if (pickedFile == null) return;

    // 1. Format validation
    final ext = pickedFile.path.split('.').last.toLowerCase();
    final allowedExtensions = ['avi', 'wmv', 'mov', 'mp4'];
    if (!allowedExtensions.contains(ext)) {
      CustomSnackbar.show(
        'Validation Error',
        'Invalid video format. Supported formats: AVI, WMV, MOV, MP4.',
        isError: true,
      );
      return;
    }

    // 2. Profile-type specific Size validation
    final profileType = ref.read(profileProvider).profile?.profileType ?? 'single';
    final maxMb = (profileType == 'couple') ? 2 : 10;

    final file = File(pickedFile.path);
    final sizeInBytes = await file.length();
    final sizeInMb = sizeInBytes / (1024 * 1024);
    if (sizeInMb > maxMb) {
      CustomSnackbar.show(
        'Validation Error',
        'Video size exceeds $maxMb MB limit for $profileType profiles. Selected file size: ${sizeInMb.toStringAsFixed(1)} MB.',
        isError: true,
      );
      return;
    }

    final navigator = Navigator.of(context);
    _showLoadingOverlay(context);

    try {
      final service = ref.read(albumServiceProvider);
      final fileName = await service.uploadVideo(File(pickedFile.path));
      navigator
          .pop(); // Dismiss loader safely using captured navigator reference

      if (fileName != null) {
        final linkSuccess = await service.linkVideoToAlbum(fileName, item.id);
        if (linkSuccess) {
          _showSnackBar(
            context,
            'Video uploaded and linked to album successfully.',
          );
          ref.read(albumsProvider.notifier).fetchAlbums();
        } else {
          _showSnackBar(context, 'Video uploaded but link failed.');
        }
      } else {
        _showSnackBar(context, 'Failed to upload video.');
      }
    } catch (e) {
      navigator
          .pop(); // Dismiss loader safely using captured navigator reference
      _showSnackBar(context, 'Error uploading video: $e');
    }
  }

  // Name & Password: Fetch details -> Prefill custom Dialog -> Update -> Refetch
  Future<void> _handlePopupNamePassword(
    BuildContext context,
    WidgetRef ref,
    AlbumModel item,
  ) async {
    final navigator = Navigator.of(context);
    _showLoadingOverlay(context);

    try {
      final service = ref.read(albumServiceProvider);
      final details = await service.getAlbumDetails(item.id);
      navigator
          .pop(); // Dismiss loader safely using captured navigator reference

      if (details != null) {
        _showAddAlbumDialog(context, ref, editDetails: details);
      } else {
        _showSnackBar(context, 'Failed to load album details.');
      }
    } catch (e) {
      navigator
          .pop(); // Dismiss loader safely using captured navigator reference
      _showSnackBar(context, 'Error: $e');
    }
  }

  // View: Fetch images for this album -> Render elegant bottom sheet
  Future<void> _handlePopupView(
    BuildContext context,
    WidgetRef ref,
    AlbumModel item,
  ) async {
    final navigator = Navigator.of(context);
    _showLoadingOverlay(context);

    try {
      final service = ref.read(albumServiceProvider);
      final images = await service.getAlbumImages(item.id);
      navigator
          .pop(); // Dismiss loader safely using captured navigator reference

      if (images.isEmpty) {
        _showSnackBar(context, 'No images found in this album.');
        return;
      }

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.black87,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (context) {
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.6,
            maxChildSize: 0.9,
            builder: (context, scrollController) {
              return Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text(
                      'Album Photos',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: GridView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                      itemCount: images.length,
                      itemBuilder: (context, index) {
                        return _buildGridItem(context, images[index]);
                      },
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
    } catch (e) {
      navigator
          .pop(); // Dismiss loader safely using captured navigator reference
      _showSnackBar(context, 'Error retrieving images: $e');
    }
  }

  // Delete Album: Confirms -> Deletes -> Refetch
  Future<void> _handlePopupDelete(
    BuildContext context,
    WidgetRef ref,
    AlbumModel item,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Album'),
          content: const Text(
            'Are you sure Want to delete?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
              ),
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    final navigator = Navigator.of(context);
    _showLoadingOverlay(context);

    try {
      final success = await ref
          .read(albumsProvider.notifier)
          .deleteAlbum(item.id);
      navigator
          .pop(); // Dismiss loader safely using captured navigator reference

      if (success) {
        _showSnackBar(context, 'Album deleted successfully.');
      } else {
        _showSnackBar(context, 'Failed to delete album.');
      }
    } catch (e) {
      navigator
          .pop(); // Dismiss loader safely using captured navigator reference
      _showSnackBar(context, 'Error deleting album: $e');
    }
  }

  // ==========================================
  // 6. HELPER OVERLAYS AND DIALOGS
  // ==========================================

  Future<ImageSource?> _chooseMediaSource(
    BuildContext context, {
    required bool isVideo,
  }) async {
    return showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
              if (!isVideo)
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Take Photo'),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
            ],
          ),
        );
      },
    );
  }

  void _showLoadingOverlay(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF2D87)),
        ),
      ),
    );
  }

  // Edit / Add Album Form Dialog (Matches third screenshot perfectly and handles async safely)
  void _showAddAlbumDialog(
    BuildContext context,
    WidgetRef ref, {
    AlbumDetailsModel? editDetails,
  }) {
    final nameController = TextEditingController(
      text: editDetails?.albumName ?? '',
    );
    final passwordController = TextEditingController(
      text: editDetails?.albumPassword ?? '',
    );
    final isEditing = editDetails != null;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        bool isLoading = false;

        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header Bar (Matches design exactly)
                    Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF19001F), Color(0xFF490040)],
                        ),
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.create_new_folder_outlined,
                            color: Colors.white,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isEditing ? 'Edit Album' : 'Add Album',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          if (!isLoading)
                            IconButton(
                              onPressed: () => Navigator.pop(dialogContext),
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 20,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                        ],
                      ),
                    ),

                    // Form Textfields
                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Album Name',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: nameController,
                            enabled: !isLoading,
                            decoration: InputDecoration(
                              hintText: 'Enter album name',
                              fillColor: const Color(0xFFF2F4F7),
                              filled: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Album Password',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: passwordController,
                            enabled: !isLoading,
                            obscureText:
                                false, // Visible text matching screenshot
                            decoration: InputDecoration(
                              hintText: 'Enter password',
                              fillColor: const Color(0xFFF2F4F7),
                              filled: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Save Button or Loading Spinner
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (isLoading)
                                const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 24.0,
                                  ),
                                  child: CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Color(0xFFFF2D87),
                                    ),
                                  ),
                                )
                              else
                                ElevatedButton(
                                  onPressed: () async {
                                    final name = nameController.text.trim();
                                    final password = passwordController.text
                                        .trim();

                                    if (name.isEmpty) {
                                      CustomSnackbar.show(
                                        'Validation Error',
                                        'Enter album name',
                                        isError: true,
                                      );
                                      return;
                                    }
                                    if (password.isEmpty) {
                                      CustomSnackbar.show(
                                        'Validation Error',
                                        'Enter album password',
                                        isError: true,
                                      );
                                      return;
                                    }

                                    setState(() {
                                      isLoading = true;
                                    });

                                    bool success;
                                    try {
                                      if (isEditing) {
                                        success = await ref
                                            .read(albumsProvider.notifier)
                                            .updateAlbum(
                                              editDetails.id,
                                              name,
                                              password,
                                            );
                                      } else {
                                        success = await ref
                                            .read(albumsProvider.notifier)
                                            .createAlbum(name, password);
                                      }
                                    } catch (_) {
                                      success = false;
                                    }

                                    if (success) {
                                      Navigator.pop(
                                        dialogContext,
                                      ); // Safely close the dialog
                                      _showSnackBar(
                                        context, // Show on parent context safely
                                        isEditing
                                            ? 'Album updated successfully!'
                                            : 'Album created successfully!',
                                      );
                                    } else {
                                      setState(() {
                                        isLoading = false;
                                      });
                                      _showSnackBar(
                                        dialogContext,
                                        'Failed to save album.',
                                      );
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF220027),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 12,
                                    ),
                                  ),
                                  child: const Text(
                                    'Save',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildGridItem(BuildContext context, AlbumImageModel item) {
    return GestureDetector(
      onTap: () {
        if (item.isVideo) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => _AlbumVideoPlayerPage(videoUrl: item.video),
            ),
          );
        } else {
          showDialog(
            context: context,
            builder: (context) => Dialog(
              backgroundColor: Colors.transparent,
              child: Stack(
                alignment: Alignment.topRight,
                children: [
                  InteractiveViewer(
                    child: CachedNetworkImage(
                      imageUrl: item.image,
                      fit: BoxFit.contain,
                      errorWidget: (_, __, ___) => const Center(
                        child: Icon(Icons.broken_image, color: Colors.white, size: 50),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: CircleAvatar(
                      backgroundColor: Colors.black54,
                      child: IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: item.image,
              fit: BoxFit.cover,
              errorWidget: (_, url, __) => Container(
                color: Colors.grey[800],
                child: const Icon(
                  Icons.image_not_supported,
                  color: Colors.white38,
                ),
              ),
            ),
            if (item.isVideo)
              Container(
                color: Colors.black26,
                child: const Center(
                  child: Icon(
                    Icons.play_circle_fill,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(BuildContext context, String message) {
    CustomSnackbar.show(
      'Notification',
      message,
      isError: message.toLowerCase().contains('failed') || message.toLowerCase().contains('error'),
    );
  }
}

class _AlbumVideoPlayerPage extends StatefulWidget {
  final String videoUrl;
  const _AlbumVideoPlayerPage({required this.videoUrl});

  @override
  State<_AlbumVideoPlayerPage> createState() => _AlbumVideoPlayerPageState();
}

class _AlbumVideoPlayerPageState extends State<_AlbumVideoPlayerPage> {
  late VideoPlayerController _controller;
  bool _isInitializing = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize().then((_) {
        if (mounted) {
          setState(() {
            _isInitializing = false;
          });
          _controller.play();
        }
      }).catchError((e) {
        if (mounted) {
          setState(() {
            _isInitializing = false;
            _error = e.toString();
          });
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: _isInitializing
            ? const CircularProgressIndicator(color: Color(0xFFFF2D87))
            : _error != null
                ? Text('Error playing video: $_error', style: const TextStyle(color: Colors.white))
                : AspectRatio(
                    aspectRatio: _controller.value.aspectRatio,
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        VideoPlayer(_controller),
                        VideoProgressIndicator(_controller, allowScrubbing: true),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _controller.value.isPlaying ? _controller.pause() : _controller.play();
                            });
                          },
                          child: Center(
                            child: AnimatedOpacity(
                              opacity: _controller.value.isPlaying ? 0.0 : 1.0,
                              duration: const Duration(milliseconds: 300),
                              child: const Icon(Icons.play_circle_fill, color: Colors.white, size: 64),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}
