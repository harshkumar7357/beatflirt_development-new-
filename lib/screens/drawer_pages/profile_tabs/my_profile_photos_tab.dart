import 'dart:convert';
import 'dart:io';

import 'package:beatflirt/core/services/auth_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

// =============================================================================
// 1. DATA MODELS
// =============================================================================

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
    String path = (json['profile_image'] ?? json['image'] ?? '')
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
      isApproved: (json['status'] ?? '').toString() == '1',
      isMain: (json['set_profile'] ?? '').toString() == '1',
    );
  }
}

// =============================================================================
// 2. STATE & NOTIFIER
// =============================================================================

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

class PhotosTabNotifier extends Notifier<PhotosTabState> {
  static const String approvedUrl =
      'https://app.beatflirtevent.com/App/user/signle_user_profile_approve_image';

  static const String pendingUrl =
      'https://app.beatflirtevent.com/App/user/signle_user_profile_pending_image';

  static const String uploadUrl =
      'https://app.beatflirtevent.com/App/upload/imageupload';

  static const String linkProfileImageUrl =
      'https://app.beatflirtevent.com/App/user/upload_profile_image';

  static const String deleteProfileImageUrl =
      'https://app.beatflirtevent.com/App/user/delete_profile_image';

  @override
  PhotosTabState build() {
    Future.microtask(fetchPhotos);
    return const PhotosTabState();
  }

  void toggleTab(bool showApproved) {
    state = state.copyWith(showApproved: showApproved);
  }

  Future<void> fetchPhotos() async {
    state = state.copyWith(isLoading: true);

    try {
      final token = await AuthService.getToken();

      if (token == null || token.isEmpty) {
        state = state.copyWith(isLoading: false);
        return;
      }

      final headers = {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'access-token': token,
      };

      debugPrint('[PhotosTab] GET approvedUrl: $approvedUrl');

      final approvedRes = await http.get(
        Uri.parse(approvedUrl),
        headers: headers,
      );

      debugPrint(
        '[PhotosTab] GET approvedRes status: ${approvedRes.statusCode}',
      );
      debugPrint('[PhotosTab] GET approvedRes body: ${approvedRes.body}');

      debugPrint('[PhotosTab] GET pendingUrl: $pendingUrl');

      final pendingRes = await http.get(
        Uri.parse(pendingUrl),
        headers: headers,
      );

      debugPrint(
        '[PhotosTab] GET pendingRes status: ${pendingRes.statusCode}',
      );
      debugPrint('[PhotosTab] GET pendingRes body: ${pendingRes.body}');

      List<PhotoItem> approvedList = [];
      List<PhotoItem> pendingList = [];

      if (approvedRes.statusCode == 200) {
        final data = jsonDecode(approvedRes.body);

        if (data is Map && data['data'] is List) {
          approvedList = (data['data'] as List)
              .whereType<Map>()
              .map((e) => PhotoItem.fromJson(Map<String, dynamic>.from(e)))
              .where((p) => p.imageUrl.isNotEmpty)
              .toList();
        }
      }

      if (pendingRes.statusCode == 200) {
        final data = jsonDecode(pendingRes.body);

        if (data is Map && data['data'] is List) {
          pendingList = (data['data'] as List)
              .whereType<Map>()
              .map((e) => PhotoItem.fromJson(Map<String, dynamic>.from(e)))
              .where((p) => p.imageUrl.isNotEmpty)
              .toList();
        }
      }

      // Preserve local uploads that are still visible in UI
      final currentLocals = state.pendingPhotos
          .where((p) => p.localFile != null)
          .toList();

      state = state.copyWith(
        isLoading: false,
        approvedPhotos: approvedList,
        pendingPhotos: [...currentLocals, ...pendingList],
      );
    } catch (e) {
      debugPrint('[PhotosTab] Fetch error: $e');
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> uploadPhoto(XFile picked) async {
    final newItem = PhotoItem(
      id: 'local_${DateTime.now().millisecondsSinceEpoch}',
      imageUrl: picked.path,
      isApproved: false,
      localFile: File(picked.path),
    );

    // Optimistic UI update
    state = state.copyWith(
      pendingPhotos: [newItem, ...state.pendingPhotos],
      showApproved: false,
    );

    try {
      final bytes = await picked.readAsBytes();
      final base64String = base64Encode(bytes);

      final fileName = picked.path.split('/').last;
      final extension = fileName.split('.').last.toLowerCase();

      final mimeExtension = extension == 'png' ? 'png' : 'jpeg';
      final dataUri = 'data:image/$mimeExtension;base64,$base64String';

      final token = await AuthService.getToken();

      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        if (token != null && token.isNotEmpty) 'access-token': token,
      };

      debugPrint('[PhotosTab] Uploading base64 to $uploadUrl...');

      final response = await http.post(
        Uri.parse(uploadUrl),
        body: jsonEncode({'image': dataUri}),
        headers: headers,
      );

      debugPrint('[PhotosTab] Upload response status: ${response.statusCode}');
      debugPrint('[PhotosTab] Upload response body: ${response.body}');

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);

        final imageName = body is Map ? body['data']?.toString() : null;

        debugPrint('[PhotosTab] Upload returned imageName: $imageName');

        if (imageName != null && imageName.isNotEmpty) {
          debugPrint('[PhotosTab] Linking profile image: $imageName');

          final linkRes = await http.post(
            Uri.parse(linkProfileImageUrl),
            headers: headers,
            body: jsonEncode({'profile_image': imageName}),
          );

          debugPrint('[PhotosTab] Linking response: ${linkRes.body}');
        }

        await fetchPhotos();
      } else {
        state = state.copyWith(
          pendingPhotos: state.pendingPhotos
              .where((p) => p.id != newItem.id)
              .toList(),
        );
      }
    } catch (e) {
      debugPrint('[PhotosTab] Upload Error: $e');

      state = state.copyWith(
        pendingPhotos: state.pendingPhotos
            .where((p) => p.id != newItem.id)
            .toList(),
      );
    }
  }

  Future<void> removePhoto(PhotoItem item) async {
    final originalApproved = state.approvedPhotos;
    final originalPending = state.pendingPhotos;

    if (item.isApproved) {
      state = state.copyWith(
        approvedPhotos: state.approvedPhotos
            .where((p) => p.id != item.id)
            .toList(),
      );
    } else {
      state = state.copyWith(
        pendingPhotos: state.pendingPhotos
            .where((p) => p.id != item.id)
            .toList(),
      );
    }

    if (item.id.startsWith('local_')) {
      return;
    }

    try {
      final token = await AuthService.getToken();

      if (token == null || token.isEmpty) return;

      final headers = {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'access-token': token,
        'Content-Type': 'application/json',
      };

      final response = await http.post(
        Uri.parse(deleteProfileImageUrl),
        headers: headers,
        body: jsonEncode({'image_id': item.id}),
      );

      debugPrint('[PhotosTab] Delete response: ${response.body}');

      if (response.statusCode != 200) {
        state = state.copyWith(
          approvedPhotos: originalApproved,
          pendingPhotos: originalPending,
        );
      }
    } catch (e) {
      debugPrint('[PhotosTab] Delete error: $e');

      state = state.copyWith(
        approvedPhotos: originalApproved,
        pendingPhotos: originalPending,
      );
    }
  }
}

final photosTabProvider =
    NotifierProvider<PhotosTabNotifier, PhotosTabState>(
  PhotosTabNotifier.new,
);

// =============================================================================
// 3. UI SCREEN
// =============================================================================

class MyProfilePhotosTab extends ConsumerStatefulWidget {
  const MyProfilePhotosTab({super.key});

  @override
  ConsumerState<MyProfilePhotosTab> createState() => _MyProfilePhotosTabState();
}

class _MyProfilePhotosTabState extends ConsumerState<MyProfilePhotosTab> {
  final ImagePicker _picker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(photosTabProvider);
    final notifier = ref.read(photosTabProvider.notifier);

    final currentList =
        state.showApproved ? state.approvedPhotos : state.pendingPhotos;

    final sectionTitle =
        state.showApproved ? 'Approved Photos' : 'Pending Approval';

    return RefreshIndicator(
      onRefresh: () => notifier.fetchPhotos(),
      color: Colors.pink,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sub Tabs Toggle
            Container(
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF240024),
                borderRadius: BorderRadius.circular(30),
              ),
              padding: const EdgeInsets.all(3),
              child: Row(
                children: [
                  _statusPill(
                    'Approved',
                    state.showApproved,
                    () => notifier.toggleTab(true),
                  ),
                  _statusPill(
                    'Pending',
                    !state.showApproved,
                    () => notifier.toggleTab(false),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            _buildInfoStrip(),

            const SizedBox(height: 20),

            Text(
              sectionTitle,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2F1047),
              ),
            ),

            const SizedBox(height: 12),

            if (state.showApproved) _buildAddButton(notifier),

            const SizedBox(height: 20),

            if (state.isLoading && currentList.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(color: Colors.pink),
                ),
              )
            else if (currentList.isEmpty)
              _buildEmptyState(sectionTitle)
            else
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: currentList
                    .map((item) => _buildPhotoCard(item, notifier))
                    .toList(),
              ),

            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  Widget _statusPill(String label, bool isSelected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFF2D87) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoStrip() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFBF8FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE5DDF2)),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: Color(0xFF490040)),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Only high-quality images are approved. Avoid children, animals, weapons, or contact info.',
              style: TextStyle(fontSize: 11, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton(PhotosTabNotifier notifier) {
    return ElevatedButton.icon(
      onPressed: () => _handleImagePick(notifier),
      icon: const Icon(Icons.add, size: 14),
      label: const Text(
        'Add Photo',
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF19001F),
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      ),
    );
  }

  Widget _buildEmptyState(String title) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            const Icon(Icons.image_outlined, size: 40, color: Colors.grey),
            const SizedBox(height: 10),
            Text(
              'No $title available',
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoCard(PhotoItem item, PhotosTabNotifier notifier) {
    final cardWidth = (MediaQuery.of(context).size.width - 44) / 2;

    return Container(
      width: cardWidth,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8E0F2)),
      ),
      child: Column(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                child: item.localFile != null
                    ? Image.file(
                        item.localFile!,
                        height: 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : Image.network(
                        item.imageUrl,
                        height: 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            height: 150,
                            width: double.infinity,
                            color: Colors.grey[100],
                            child: const Icon(
                              Icons.image_not_supported_outlined,
                              color: Colors.grey,
                            ),
                          );
                        },
                      ),
              ),
              Positioned(
                right: 6,
                top: 6,
                child: GestureDetector(
                  onTap: () => notifier.removePhoto(item),
                  child: const CircleAvatar(
                    radius: 12,
                    backgroundColor: Color(0xFFFF4473),
                    child: Icon(
                      Icons.delete_outline,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Icon(
                  item.isApproved
                      ? Icons.check_circle
                      : Icons.access_time_filled,
                  size: 13,
                  color: Colors.black54,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    item.isApproved
                        ? (item.isMain ? 'Profile Pic' : 'Approved')
                        : 'Awaiting Approval',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleImagePick(PhotosTabNotifier notifier) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Gallery'),
                onTap: () => Navigator.pop(c, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Camera'),
                onTap: () => Navigator.pop(c, ImageSource.camera),
              ),
            ],
          ),
        );
      },
    );

    if (source != null) {
      final picked = await _picker.pickImage(source: source);

      if (picked != null) {
        await notifier.uploadPhoto(picked);
      }
    }
  }
}
