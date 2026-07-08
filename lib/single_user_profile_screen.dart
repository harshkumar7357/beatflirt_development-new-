import 'dart:convert';
import 'dart:math' as math;

import 'package:beatflirt/Api_services/api_service.dart';
import 'package:beatflirt/model/single_user_profile_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:beatflirt/screens/drawer_pages/blocklist_page.dart';
import 'core/utils/custom_snackbar.dart';
import 'package:cached_network_image/cached_network_image.dart';

const String _webBase = 'https://beatflirtevent.com/';
// const String _apiBase = 'https://app.beatflirtevent.com/App';
const String _apiAssetBase = 'https://app.beatflirtevent.com/assets/';


String _resolveMediaUrl(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return '';
  if (value.startsWith('http://') || value.startsWith('https://')) return value;
  if (value.startsWith('//')) return 'https:$value';
  if (value.startsWith('assets/')) return '$_webBase$value';
  if (value.startsWith('/assets/')) return '${_webBase}${value.substring(1)}';
  if (value.startsWith('/')) return 'https://app.beatflirtevent.com$value';
  return '$_apiAssetBase$value';
}

String _decodeUserId(String value) {
  if (value.isEmpty) return value;
  try {
    return utf8.decode(base64Decode(value));
  } catch (_) {
    return value;
  }
}

bool _okStatus(dynamic status) => status?.toString() == '200';

String _s(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  final text = value.toString();
  return text.isEmpty ? fallback : text;
}

int _i(dynamic value, [int fallback = 0]) {
  if (value == null) return fallback;
  if (value is int) return value;
  return int.tryParse(value.toString()) ?? fallback;
}

double? _d(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

class BeatSingleUserProfileScreen extends StatefulWidget {
  const BeatSingleUserProfileScreen({
    super.key,
    this.api,
    this.userId,
    this.encodedUserId,
    this.accessToken,
    this.accessSign,
    this.loginUserId,
    this.showBackButton = true,
    this.onOpenBlockedList,
  });

  /// Pass either raw userId: "424" or encodedUserId: "NDI0".
  final String? userId;
  final String? encodedUserId;

  /// If api is not passed, this screen reads Access-Token, Access-Sign and user-id
  /// from SharedPreferences, same keys used by the Angular website session storage.
  final ApiService? api;
  final String? accessToken;
  final String? accessSign;
  final String? loginUserId;
  final bool showBackButton;
  final VoidCallback? onOpenBlockedList;

  @override
  State<BeatSingleUserProfileScreen> createState() => _BeatSingleUserProfileScreenState();
}

class _BeatSingleUserProfileScreenState extends State<BeatSingleUserProfileScreen> {
  static const Color _lightBg = Color(0xFFFFF4FA);
  static const Color _maroon = Color(0xFF560827);
  static const Color _navy = Color(0xFF06032C);
  static const Color _pink = Color(0xFFE91E63);
  static const Color _optionPanelColor = Color(0xFF3F0628);

  ApiService? _api;
  String _accessToken = '';
  String _accessSign = '';
  String _userId = '';
  String _loginUserId = '';

  SingleUserProfile? _profile;
  List<ProfileImage> _images = <ProfileImage>[];
  List<ProfileAlbum> _albums = <ProfileAlbum>[];
  List<ProfileVideo> _videos = <ProfileVideo>[];
  ProfileInteractionState _interaction = const ProfileInteractionState();

  bool _loading = true;
  bool _busy = false;
  bool _blocked = false;
  String? _error;
  int _totalDistance = 0;

  @override
  void initState() {
    super.initState();
    _bootstrap();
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

      _userId = widget.userId ?? _decodeUserId(widget.encodedUserId ?? '');
      if (_userId.isEmpty) throw ApiException(message: 'Missing profile user id');

      _accessToken = token;
      _accessSign = sign;
      _api = widget.api ?? ApiService();
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _load() async {
    final api = _api;
    if (api == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final blocked = await api.checkUserBlocked(
        token: _accessToken,
        sign: _accessSign,
        profileUserId: _userId,
        loginUserId: _loginUserId,
      );
      final profile = await api.getSingleUserProfileDetail(
        token: _accessToken,
        sign: _accessSign,
        userId: _userId,
      );
      final images = await api.getProfileImages(
        token: _accessToken,
        sign: _accessSign,
        userId: _userId,
      );
      final albums = await api.getAlbums(
        token: _accessToken,
        sign: _accessSign,
        userId: _userId,
      );
      final videos = await api.getApprovedVideos(
        token: _accessToken,
        sign: _accessSign,
        userId: _userId,
      );
      var interaction = const ProfileInteractionState();
      if (_userId != _loginUserId) {
        try {
          await api.insertWhoIViewed(
            token: _accessToken,
            sign: _accessSign,
            loginUserId: _loginUserId,
            profileUserId: _userId,
          );
        } catch (_) {}
        interaction = await api.getInteractionState(
          token: _accessToken,
          sign: _accessSign,
          profileUserId: _userId,
          loginUserId: _loginUserId,
        );
      }

      if (!mounted) return;
      setState(() {
        _blocked = blocked;
        _profile = profile;
        _images = images;
        _albums = albums;
        _videos = videos;
        _interaction = interaction;
        _totalDistance = _calculateDistance(profile);
      });
      if (blocked) _showBlockedDialog();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int _calculateDistance(SingleUserProfile profile) {
    final lat = _d(profile.raw['lat']);
    final lng = _d(profile.raw['lng']);
    final lat1 = _d(profile.raw['lat_1']);
    final lng1 = _d(profile.raw['lng_1']);
    if (lat == null || lng == null || lat1 == null || lng1 == null) return _i(profile.raw['total_distance']);
    if (lat == lat1 && lng == lng1) return 0;
    final b = math.pi * lat / 180;
    final g = math.pi * lat1 / 180;
    final re = math.pi * (lng - lng1) / 180;
    var x = math.sin(b) * math.sin(g) + math.cos(b) * math.cos(g) * math.cos(re);
    if (x > 1) x = 1;
    x = math.acos(x) * 180 / math.pi * 60 * 1.1515;
    if (profile.distanceUnit.toLowerCase() == 'km') x *= 1.609344;
    if (profile.distanceUnit.toLowerCase() == 'mi') x *= .8684;
    return x.truncate();
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    CustomSnackbar.show(
      error ? 'Error' : 'Notification',
      message,
      isError: error,
    );
  }

  Future<void> _runAction(Future<String> Function(ApiService api) action) async {
    final api = _api;
    if (api == null) return;
    setState(() => _busy = true);
    try {
      final message = await action(api);
      _snack(message);
      _interaction = await api.getInteractionState(
        token: _accessToken,
        sign: _accessSign,
        profileUserId: _userId,
        loginUserId: _loginUserId,
      );
      if (mounted) setState(() {});
    } catch (e) {
      _snack(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _handleFriendAction() {
    final status = _interaction.friendStatus;
    if (status == 'accepted') return;
    _runAction((api) => api.sendFriendRequest(
          token: _accessToken,
          sign: _accessSign,
          senderId: _loginUserId,
          receivedId: _userId,
        ));
  }

  void _handleLikeAction() {
    final status = _interaction.likeStatus == 'Like' ? '1' : '0';
    _runAction((api) => api.sendLike(
          token: _accessToken,
          sign: _accessSign,
          senderId: _loginUserId,
          receivedId: _userId,
          status: status,
        ));
  }

  void _handleRememberAction() {
    _runAction((api) => api.sendRemember(
          token: _accessToken,
          sign: _accessSign,
          senderId: _loginUserId,
          receivedId: _userId,
        ));
  }

  Future<void> _showValidateDialog() async {
    final username = _profile?.username ?? '';
    final initialText = 'I hereby certify that the profile from is $username for real';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => _TextInputDialog(title: 'Validation', initialText: initialText),
    );
    if (result != null) {
      _runAction((api) => api.sendValidate(
            token: _accessToken,
            sign: _accessSign,
            senderId: _loginUserId,
            receivedId: _userId,
            message: result,
          ));
    }
  }

  Future<void> _showNotesDialog() async {
    final initialText = 'I like you profile HANDSOME';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => _TextInputDialog(title: 'Notes', initialText: initialText),
    );
    if (result != null) {
      _runAction((api) => api.sendNotes(
            token: _accessToken,
            sign: _accessSign,
            senderId: _loginUserId,
            receivedId: _userId,
            message: result,
          ));
    }
  }

  Future<void> _confirmBlock() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        content: const Text(
          'The user has been blocked. If you wish to unblock the member, you can do so from the contact/block list',
          style: TextStyle(color: Colors.black),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),style: TextButton.styleFrom(foregroundColor: Colors.black), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _maroon, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (ok == true) {
      _runAction((api) => api.sendBlock(
            token: _accessToken,
            sign: _accessSign,
            senderId: _loginUserId,
            receivedId: _userId,
          ));
      widget.onOpenBlockedList?.call();
    }
  }

  void _showBlockedDialog() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.white,
          content: const Text(
            'The user has been blocked. If you wish to unblock the member, you can do so from the contact/block list',
            style: TextStyle(color: Colors.black),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: _maroon, foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(context);
                if (widget.onOpenBlockedList != null) {
                  widget.onOpenBlockedList!();
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BlocklistPage(),
                    ),
                  );
                }
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile Details', style: TextStyle(color: Colors.black)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black ,size:20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      backgroundColor: _lightBg,
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              color: _maroon,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // if (widget.showBackButton)
                  //   Align(
                  //     alignment: Alignment.centerLeft,
                  //     child: IconButton(
                  //       onPressed: () => Navigator.maybePop(context),
                  //       icon: const Icon(Icons.arrow_back_ios_new, color: _maroon),
                  //     ),
                  //   ),
                  if (_loading && _profile == null)
                    const Padding(
                      padding: EdgeInsets.only(top: 120),
                      child: Center(child: CircularProgressIndicator(color: Colors.black)),
                    )
                  else if (_error != null)
                    _errorBox(_error!)
                  else if (_profile != null)
                    _profileLayout(_profile!),
                ],
              ),
            ),
            if (_busy || (_loading && _profile != null))
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.04),
                    alignment: Alignment.topCenter,
                    child: const LinearProgressIndicator(minHeight: 3, color: _maroon),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _profileLayout(SingleUserProfile profile) {
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 820;
          if (!wide) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _leftProfileCard(profile),
                const SizedBox(height: 18),
                _rightDetails(profile),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 285, child: _leftProfileCard(profile)),
              const SizedBox(width: 24),
              Expanded(child: _rightDetails(profile)),
            ],
          );
        },
      ),
    );
  }

  Widget _leftProfileCard(SingleUserProfile profile) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_maroon, _navy]),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTap: _images.isEmpty ? null : _showAllImages,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: AspectRatio(
                aspectRatio: 1,
                child: _image(_images.isNotEmpty ? _images.first.profileImage : '', fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            profile.username,
            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          _meta(profile.displayAgeLine),
          _meta(profile.genderProfileType),
          if (profile.address.isNotEmpty) _meta(profile.address),
          if (profile.address1.isNotEmpty) _meta('${profile.address1} | $_totalDistance ${profile.distanceUnit}'),
          const SizedBox(height: 10),
          if (_userId != _loginUserId) _optionPanel(),
          const SizedBox(height: 14),
          _bottomInfo(profile),
        ],
      ),
    );
  }

  Widget _meta(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 12)),
    );
  }

  Widget _optionPanel() {
    return Container(
      color: _optionPanelColor,
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          if (_interaction.friendStatus.isNotEmpty)
            _optionRow(
              icon: Icons.people_alt_outlined,
              text: _friendText(_interaction.friendStatus),
              count: _interaction.friendCount,
              onTap: _handleFriendAction,
            ),
          if (_interaction.likeStatus.isNotEmpty)
            _optionRow(
              icon: _interaction.likeStatus == 'Like' ? Icons.thumb_up_alt_outlined : Icons.thumb_down_alt_outlined,
              text: _interaction.likeStatus,
              count: _interaction.likeCount,
              onTap: _handleLikeAction,
            ),
          if (_interaction.validateStatus.isNotEmpty)
            _optionRow(
              icon: Icons.person_search_outlined,
              text: _validateText(_interaction.validateStatus),
              count: _interaction.validateCount,
              onTap: _showValidateDialog,
            ),
          if (_interaction.rememberStatus.isNotEmpty)
            _optionRow(
              icon: Icons.favorite_border,
              text: _rememberText(_interaction.rememberStatus),
              count: _interaction.rememberCount,
              onTap: _handleRememberAction,
            ),
          if (_interaction.notesStatus.isNotEmpty)
            _optionRow(
              icon: Icons.article_outlined,
              text: 'Notes',
              count: _interaction.notesCount,
              onTap: _showNotesDialog,
            ),
          _optionRow(icon: Icons.person_off_outlined, text: 'Block User', count: null, onTap: _confirmBlock),
        ],
      ),
    );
  }

  String _friendText(String status) {
    switch (status) {
      case 'nothere':
        return 'Friend Request';
      case 'accepted':
        return 'Request Accepted';
      case 'pending':
        return 'Request Pending';
      case 'request_pending':
        return 'Confirm';
      case 'already_friend':
        return 'Already Friends';
      default:
        return status;
    }
  }

  String _validateText(String status) {
    switch (status) {
      case 'no_request':
        return 'Validate';
      case 'accepted':
        return 'Validate Accepted';
      case 'pending':
        return 'Validate Pending';
      default:
        return status;
    }
  }

  String _rememberText(String status) {
    switch (status) {
      case 'accepted':
        return 'Remember';
      case 'pending':
        return 'Already remember';
      default:
        return status;
    }
  }

  Widget _optionRow({required IconData icon, required String text, required int? count, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 14))),
            if (count != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                child: Text('$count', style: const TextStyle(color: Colors.black, fontSize: 11)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bottomInfo(SingleUserProfile profile) {
    final showSwingers = _hasAny(profile, const [
      'couple_male_female_swingers',
      'couple_female_female_swingers',
      'couple_male_male_swingers',
      'couple_male_swingers',
      'couple_female_swingers',
      'couple_transgender_swingers',
    ]);
    final showHookups = _hasAny(profile, const [
      'couple_male_female_hookup_meetup',
      'couple_female_female_hookup_meetup',
      'couple_male_male_hookup_meetup',
      'couple_male_hookup_meetup',
      'couple_female_hookup_meetup',
      'couple_transgender_hookup_meetup',
    ]);
    final showBio = profile.text.isNotEmpty || profile.comment.isNotEmpty;

    if (!showSwingers && !showHookups && !showBio) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showSwingers)
            _interestBlock(profile, 'Swingers', const {
              'couple_male_female_swingers': 'assets/icons/couple-logo.svg',
              'couple_female_female_swingers': 'assets/icons/female-logo.svg',
              'couple_male_male_swingers': 'assets/icons/male-logo.svg',
              'couple_male_swingers': 'assets/icons/single-male.svg',
              'couple_female_swingers': 'assets/icons/single-female.svg',
              'couple_transgender_swingers': 'assets/icons/transgender-logo.svg',
            }),
          if (showHookups)
            _interestBlock(profile, 'HookUps/Meetups', const {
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
            Text('${profile.text}\n${profile.comment}'.trim(), style: const TextStyle(color: Colors.black87, fontSize: 13, height: 1.35)),
          ],
        ],
      ),
    );
  }

  bool _hasAny(SingleUserProfile profile, List<String> keys) => keys.any(profile.flag);

  Widget _interestBlock(SingleUserProfile profile, String title, Map<String, String> flags) {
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
                .where((entry) => profile.flag(entry.key))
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

  Widget _rightDetails(SingleUserProfile profile) {
    final isCouple = profile.raw['profile_type']?.toString().toLowerCase() == 'couple';
    final details = <_DetailItem>[];

    void addDetail(String label, String key, {String? typeKey}) {
      final val1 = typeKey != null 
          ? profile.valueWithType('person1_$key', typeKey) 
          : profile.value('person1_$key');
          
      if (isCouple) {
        final val2 = typeKey != null 
            ? profile.valueWithType('person2_$key', typeKey.replaceAll('1', '2')) 
            : profile.value('person2_$key');
        details.add(_DetailItem(label, val1, value2: val2));
      } else {
        details.add(_DetailItem(label, val1));
      }
    }

    addDetail('Tattoos', 'tattoos');
    addDetail('Body Hair', 'body_hair');
    addDetail('Weight', 'weight', typeKey: 'weight1_type');
    addDetail('Height', 'height', typeKey: 'height1_type');
    addDetail('Smoking', 'smoking');
    addDetail('Drinking', 'drinking');
    addDetail('Body Type', 'body_type');
    addDetail('Language Spoken', 'language_spoken');
    addDetail('Ethnic Background', 'ethnic_background');
    addDetail('Piercings', 'piercings');
    addDetail('Intelligence as importance', 'intelligence_importance');
    addDetail('Relationship Orientation', 'relationship_orientation');
    addDetail('Circumcised', 'circumcised');
    addDetail('Sexuality', 'sexuality');


    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _agePill(profile),
        const SizedBox(height: 14),
        ...details.map((item) => _detailRow(profile, item)),
        const SizedBox(height: 18),
        _mediaButtons(),
      ],
    );
  }

  Widget _agePill(SingleUserProfile profile) {
    final isCouple = profile.raw['profile_type']?.toString().toLowerCase() == 'couple';
    final genders = profile.genderProfileType.split('|').map((e) => e.trim()).toList();
    final firstGender = genders.isNotEmpty ? genders[0] : '';
    final secondGender = genders.length > 1 ? genders[1] : '';

    if (isCouple) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE6DFF0)),
          boxShadow: [
            BoxShadow(
              color: Colors.purple.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Age',
              style: TextStyle(
                color: _maroon,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      _genderCircleFor(firstGender),
                      const SizedBox(width: 8),
                      Text(
                        '${profile.firstAge} Years',
                        style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    children: [
                      _genderCircleFor(secondGender),
                      const SizedBox(width: 8),
                      Text(
                        '${profile.secondAge} Years',
                        style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6DFF0)),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              'Age',
              style: TextStyle(
                color: _maroon,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _genderCircleFor(firstGender.isNotEmpty ? firstGender : profile.genderProfileType),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: Text(
              '${profile.firstAge} Years',
              style: const TextStyle(color: Colors.black, fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(SingleUserProfile profile, _DetailItem item) {
    final isCouple = profile.raw['profile_type']?.toString().toLowerCase() == 'couple';
    final genders = profile.genderProfileType.split('|').map((e) => e.trim()).toList();
    final firstGender = genders.isNotEmpty ? genders[0] : '';
    final secondGender = genders.length > 1 ? genders[1] : '';

    Widget buildPersonValue(String value, String gender) {
      final isUnshared = value.trim().toLowerCase().contains('not comfortable sharing') || value.trim().isEmpty || value.trim().toLowerCase() == 'null' || value.trim().toLowerCase() == 'n/a';
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _genderCircleFor(gender),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isUnshared ? 'Im not comfortable sharing that' : value,
              style: TextStyle(
                color: isUnshared ? Colors.black54 : Colors.black,
                fontSize: 13,
                fontWeight: isUnshared ? FontWeight.w500 : FontWeight.w700,
              ),
            ),
          ),
        ],
      );
    }

    if (isCouple) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE6DFF0)),
          boxShadow: [
            BoxShadow(
              color: Colors.purple.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.label,
              style: TextStyle(
                color: _maroon,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: buildPersonValue(item.value, firstGender)),
                const SizedBox(width: 12),
                Expanded(child: buildPersonValue(item.value2 ?? '', secondGender)),
              ],
            ),
          ],
        ),
      );
    }

    final isSingleUnshared = item.value.trim().toLowerCase().contains("I'm not comfortable sharing that") || item.value.trim().isEmpty || item.value.trim().toLowerCase() == 'null' || item.value.trim().toLowerCase() == 'n/a';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6DFF0)),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              item.label,
              style: TextStyle(
                color: _maroon,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _genderCircleFor(firstGender.isNotEmpty ? firstGender : profile.genderProfileType),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: Text(
              isSingleUnshared ? 'Im not comfortable sharing that' : item.value,
              style: TextStyle(
                color: isSingleUnshared ? Colors.black54 : Colors.black,
                fontSize: 13,
                fontWeight: isSingleUnshared ? FontWeight.w500 : FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _genderCircleFor(String gender) {
    final asset = _genderAsset(gender);
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_maroon, _navy],
        ),
      ),
      alignment: Alignment.center,
      child: asset == null
          ? const SizedBox.shrink()
          : SvgPicture.asset(
              asset,
              width: 18,
              height: 18,
              placeholderBuilder: (_) => const SizedBox(width: 18, height: 18),
            ),
    );
  }

  String? _genderAsset(String gender) {
    if (gender == 'Female') return 'assets/icons/female.svg';
    if (gender == 'Male') return 'assets/icons/male.svg';
    if (gender == 'Transgender') return 'assets/icons/transgender.svg';
    return null;
  }

  Widget _mediaButtons() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _mediaButton(Icons.photo_library_outlined, 'Photos', _images.length, _images.isEmpty ? null : _showAllImages),
        _mediaButton(Icons.collections_bookmark_outlined, 'Albums', _albums.length, _albums.isEmpty ? null : _showAlbums),
        _mediaButton(Icons.videocam_outlined, 'Videos', _videos.length, _videos.isEmpty ? null : _showAllVideos),
      ],
    );
  }

  Widget _mediaButton(IconData icon, String label, int count, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: onTap == null ? Colors.grey.shade300 : _maroon,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: onTap == null ? Colors.black54 : Colors.white, size: 20),
            const SizedBox(width: 8),
            Text('$label ($count)', style: TextStyle(color: onTap == null ? Colors.black54 : Colors.white, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _image(String rawUrl, {BoxFit fit = BoxFit.cover}) {
    final url = _resolveMediaUrl(rawUrl);
    if (url.isEmpty) {
      return Container(color: Colors.white, alignment: Alignment.center, child: const Icon(Icons.person, color: _maroon, size: 52));
    }
    return CachedNetworkImage(
  imageUrl: url,
  fit: fit,
      errorWidget: (_, url, __) => Container(color: Colors.white, alignment: Alignment.center, child: const Icon(Icons.broken_image, color: _maroon, size: 48)),
      placeholder: (context, url) => const Center(child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2)),
    );
  }

  void _showAllImages() {
    showDialog(
      context: context,
      builder: (_) => _ProfileMediaDialog(
        title: 'Photos',
        itemCount: _images.length,
        itemBuilder: (context, index) => InteractiveViewer(
          child: CachedNetworkImage(
  imageUrl: _resolveMediaUrl(_images[index].profileImage),
  fit: BoxFit.contain,
            errorWidget: (_, url, __) => const Icon(Icons.broken_image, color: Colors.white, size: 60),
),
        ),
      ),
    );
  }

  void _showAllVideos() {
    showDialog(
      context: context,
      builder: (_) => _ProfileMediaDialog(
        title: 'Videos',
        itemCount: _videos.length,
        itemBuilder: (context, index) => _NetworkVideoPlayer(url: _resolveMediaUrl(_videos[index].profileVideo)),
      ),
    );
  }

  void _showAlbums() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: GridView.builder(
            shrinkWrap: true,
            itemCount: _albums.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: .86),
            itemBuilder: (context, index) {
              final album = _albums[index];
              return InkWell(
                onTap: () async {
                  Navigator.pop(context);
                  await _openAlbum(album);
                },
                child: Container(
                  decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(8)),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(album.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      ),
                      Expanded(child: _image(album.image, fit: BoxFit.cover)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openAlbum(ProfileAlbum album) async {
    final api = _api;
    if (api == null) return;
    setState(() => _busy = true);
    try {
      final media = await api.getAlbumMedia(
        token: _accessToken,
        sign: _accessSign,
        albumId: album.id,
        userId: _userId,
      );
      if (!mounted) return;
      if (media.isEmpty) {
        _snack('No Record Found.....', error: true);
        return;
      }
      showDialog(
        context: context,
        builder: (_) => _ProfileMediaDialog(
          title: album.name,
          itemCount: media.length,
          itemBuilder: (context, index) {
            final item = media[index];
            if (item.isVideo) return _NetworkVideoPlayer(url: _resolveMediaUrl(item.video));
            return InteractiveViewer(
              child: CachedNetworkImage(
  imageUrl: _resolveMediaUrl(item.image),
  fit: BoxFit.contain,
                errorWidget: (_, url, __) => const Icon(Icons.broken_image, color: Colors.white, size: 60),
),
            );
          },
        ),
      );
    } catch (e) {
      _snack(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
            onPressed: _load,
            style: ElevatedButton.styleFrom(backgroundColor: _maroon, foregroundColor: Colors.white),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _DetailItem {
  _DetailItem(this.label, this.value, {this.value2});
  final String label;
  final String value;
  final String? value2;
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({required this.title, required this.initialText});
  final String title;
  final String initialText;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      title: Text(widget.title, style: const TextStyle(color: Colors.black)),
      content: TextField(
        controller: _controller,
        maxLines: 4,
        style: const TextStyle(color: Colors.black),
        decoration: const InputDecoration(border: OutlineInputBorder()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, null),
          style: TextButton.styleFrom(foregroundColor: Colors.black),
          child: const Text('Cancel'),

        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF560827),
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('OK'),
        ),
      ],
    );
  }
}

class _ProfileMediaDialog extends StatefulWidget {
  const _ProfileMediaDialog({required this.title, required this.itemCount, required this.itemBuilder});

  final String title;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  State<_ProfileMediaDialog> createState() => _ProfileMediaDialogState();
}

class _ProfileMediaDialogState extends State<_ProfileMediaDialog> {
  final PageController _pageController = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
                  ),
                  Text('${_index + 1}/${widget.itemCount}', style: const TextStyle(color: Colors.white70)),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white)),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: widget.itemCount,
                onPageChanged: (v) => setState(() => _index = v),
                itemBuilder: widget.itemBuilder,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NetworkVideoPlayer extends StatefulWidget {
  const _NetworkVideoPlayer({required this.url});

  final String url;

  @override
  State<_NetworkVideoPlayer> createState() => _NetworkVideoPlayerState();
}

class _NetworkVideoPlayerState extends State<_NetworkVideoPlayer> {
  VideoPlayerController? _controller;
  Future<void>? _init;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _init = _controller!.initialize();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _init,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator(color: Colors.white));
        }
        if (snapshot.hasError || _controller == null) {
          return const Center(child: Icon(Icons.videocam_off, color: Colors.white, size: 64));
        }
        final controller = _controller!;
        return Center(
          child: GestureDetector(
            onTap: () => setState(() => controller.value.isPlaying ? controller.pause() : controller.play()),
            child: Stack(
              alignment: Alignment.center,
              children: [
                AspectRatio(aspectRatio: controller.value.aspectRatio, child: VideoPlayer(controller)),
                if (!controller.value.isPlaying)
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), shape: BoxShape.circle),
                    child: const Icon(Icons.play_arrow, color: Colors.white, size: 52),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
