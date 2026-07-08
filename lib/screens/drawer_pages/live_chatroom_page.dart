
import '../../core/utils/custom_snackbar.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:beatflirt/single_user_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:url_launcher/url_launcher.dart';
import 'upgrade_page.dart';
import 'package:cached_network_image/cached_network_image.dart';

// import 'beat_single_user_profile_screen.dart';

const String _webBase = 'https://beatflirtevent.com/';
const String _apiBase = 'https://app.beatflirtevent.com/App';
const String _socketBase = 'https://node.technoderivation.com:3301/';
const String _chatImageBase = 'https://app.beatflirtevent.com/assets/';

String _resolveChatImage(String raw) {
  final value = raw.trim();
  if (value.isEmpty || value == 'undefined' || value == 'null') return '';
  if (value.startsWith('http://') || value.startsWith('https://')) return value;
  if (value.startsWith('//')) return 'https:$value';
  if (value.startsWith('assets/')) return '$_webBase$value';
  if (value.startsWith('/')) return 'https://app.beatflirtevent.com$value';
  return '${_chatImageBase}images/$value';
}

String _string(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  final s = value.toString();
  return s.isEmpty ? fallback : s;
}

DateTime? _date(dynamic value) {
  final raw = _string(value);
  if (raw.isEmpty) return null;
  return DateTime.tryParse(raw);
}

String _timeLabel(dynamic value) {
  final date = _date(value);
  if (date == null) return '';
  final hour = date.hour > 12 ? date.hour - 12 : (date.hour == 0 ? 12 : date.hour);
  final minute = date.minute.toString().padLeft(2, '0');
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $suffix';
}

String _dayLabel(dynamic value) {
  final date = _date(value);
  if (date == null) return '';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${months[date.month - 1]} ${date.day}';
}

String _btoa(String value) => base64Encode(utf8.encode(value));

bool _ok(dynamic status) => status?.toString() == '200' || status == true || status?.toString() == 'true';

class _BadCertificateHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.badCertificateCallback = (cert, host, port) => true;
    return client;
  }
}

class LiveChatApiException implements Exception {
  LiveChatApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class ChatCurrentUser {
  ChatCurrentUser({
    required this.userId,
    required this.email,
    required this.username,
    required this.profileImage,
  });

  final String userId;
  final String email;
  final String username;
  final String profileImage;

  factory ChatCurrentUser.fromPrefs(SharedPreferences prefs) {
    final raw = prefs.getString('chatapp_user_data') ?? '';
    if (raw.isNotEmpty) {
      try {
        final json = jsonDecode(raw);
        if (json is Map) {
          return ChatCurrentUser(
            userId: _string(json['userid'], _string(json['id'], prefs.getString('user-id') ?? '')),
            email: _string(json['email'], prefs.getString('email') ?? ''),
            username: _string(json['username'], prefs.getString('username') ?? 'You'),
            profileImage: _string(json['profile_image'], prefs.getString('profile_image') ?? ''),
          );
        }
      } catch (_) {}
    }

    return ChatCurrentUser(
      userId: prefs.getString('user-id') ?? prefs.getString('chatapp_user_id') ?? '',
      email: prefs.getString('email') ?? '',
      username: prefs.getString('username') ?? 'You',
      profileImage: prefs.getString('profile_image') ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'userid': userId,
        'email': email,
        'username': username,
        'profile_image': profileImage,
      };
}

class ChatUser {
  ChatUser({
    required this.raw,
    required this.id,
    required this.email,
    required this.username,
    required this.profileImage,
    required this.lastMessage,
    required this.messageDateTime,
    required this.lastLogin,
    required this.blockUser,
  });

  final Map<String, dynamic> raw;
  final String id;
  final String email;
  final String username;
  final String profileImage;
  final String lastMessage;
  final String messageDateTime;
  final String lastLogin;
  final String blockUser;

  factory ChatUser.fromJson(Map<String, dynamic> json) => ChatUser(
        raw: json,
        id: _string(json['id'], _string(json['userid'])),
        email: _string(json['email']),
        username: _string(json['username'], _string(json['name'], 'User')),
        profileImage: _string(json['profile_image']),
        lastMessage: _string(json['last_message']),
        messageDateTime: _string(json['message_date_time']),
        lastLogin: _string(json['last_login']),
        blockUser: _string(json['block_user'], '0'),
      );

  bool get isBlocked => blockUser == '1';
  bool get isOnline => lastLogin != '0' && lastLogin.isNotEmpty;

  ChatUser copyWith({String? blockUser, String? lastMessage, String? messageDateTime}) => ChatUser(
        raw: raw,
        id: id,
        email: email,
        username: username,
        profileImage: profileImage,
        lastMessage: lastMessage ?? this.lastMessage,
        messageDateTime: messageDateTime ?? this.messageDateTime,
        lastLogin: lastLogin,
        blockUser: blockUser ?? this.blockUser,
      );
}

class ChatMessage {
  ChatMessage({
    required this.raw,
    required this.fromUser,
    required this.toUser,
    required this.user,
    required this.profileImage,
    required this.message,
    required this.image,
    required this.room,
    required this.createdAt,
  });

  final Map<String, dynamic> raw;
  final String fromUser;
  final String toUser;
  final String user;
  final String profileImage;
  final String message;
  final String image;
  final String room;
  final String createdAt;

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        raw: json,
        fromUser: _string(json['from_user']),
        toUser: _string(json['to_user']),
        user: _string(json['user']),
        profileImage: _string(json['profile_image']),
        message: _string(json['message'], _string(json['text'])),
        image: _string(json['image']),
        room: _string(json['room']),
        createdAt: _string(json['created_at'], DateTime.now().toIso8601String()),
      );

  bool isMine(ChatCurrentUser current) {
    if (fromUser.isNotEmpty) return fromUser == current.userId;
    return user == current.username;
  }

  bool get hasText => message.isNotEmpty && message != 'undefined' && message != 'null';
  bool get hasImage => image.isNotEmpty && image != 'undefined' && image != 'null';

  Map<String, dynamic> toSocketPayload() => {
        'user': user,
        'profile_image': profileImage,
        'image': image.isEmpty ? 'undefined' : image,
        'room': room,
        'message': message.isEmpty ? 'undefined' : message,
        'from_user': fromUser,
        'to_user': toUser,
        'created_at': createdAt,
      };
}

class LiveChatApi {
  LiveChatApi({
    required this.accessToken,
    required this.accessSign,
    required this.chatAppUserId,
    required this.chatAppCookie,
    this.appBaseUrl = _apiBase,
    this.socketBaseUrl = _socketBase,
    this.allowBadCertificates = true,
    http.Client? appClient,
    http.Client? nodeClient,
  })  : _appClient = appClient ?? http.Client(),
        _nodeClient = nodeClient ?? _buildNodeClient(allowBadCertificates);

  final String accessToken;
  final String accessSign;
  final String chatAppUserId;
  final String chatAppCookie;
  final String appBaseUrl;
  final String socketBaseUrl;
  final bool allowBadCertificates;
  final http.Client _appClient;
  final http.Client _nodeClient;

  static http.Client _buildNodeClient(bool allowBadCertificates) {
    if (!allowBadCertificates) return http.Client();
    final httpClient = HttpClient()..badCertificateCallback = (cert, host, port) => true;
    return IOClient(httpClient);
  }

  Map<String, String> get _appHeaders {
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

  Future<Map<String, dynamic>> _appPost(String path, Map<String, dynamic> body) async {
    final response = await _appClient.post(
      Uri.parse('$appBaseUrl$path'),
      headers: _appHeaders,
      body: jsonEncode(body),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> _nodePost(String path, Map<String, String> body) async {
    final response = await _nodeClient.post(
      Uri.parse('$socketBaseUrl$path'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: body,
    );
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw LiveChatApiException('HTTP ${response.statusCode}: ${response.reasonPhrase ?? 'Request failed'}');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;
    throw LiveChatApiException('Unexpected response');
  }

  Future<List<ChatUser>> getAllUsers(String currentUserId) async {
    final json = await _nodePost('user/allusers', {
      'username': chatAppUserId,
      'Access-Token': accessToken,
      'user': currentUserId,
    });

    if (_string(json['result']) == 'success') {
      final data = json['data'];
      if (data is List) return data.whereType<Map>().map((e) => ChatUser.fromJson(Map<String, dynamic>.from(e))).toList();
      return <ChatUser>[];
    }
    return <ChatUser>[];
  }

  Future<Map<String, String>> getRoomIds(String currentUserId) async {
    final json = await _nodePost('user/allusers', {
      'username': chatAppUserId,
      'Access-Token': accessToken,
      'user': currentUserId,
    });
    final rooms = json['room_ids'];
    if (rooms is Map) {
      return rooms.map((key, value) => MapEntry(key.toString(), value.toString()));
    }
    return <String, String>{};
  }

  Future<List<ChatMessage>> getAllMessages({
    required String user1,
    required String user2,
    required Map<String, ChatUser> userById,
    required ChatCurrentUser currentUser,
  }) async {
    final json = await _nodePost('messages/getAllMessages', {
      'id': chatAppUserId,
      'cookie': chatAppCookie,
      'user1': user1,
      'user2': user2,
    });

    if (_string(json['result']) != 'success') return <ChatMessage>[];
    final data = json['data'];
    if (data is! List) return <ChatMessage>[];

    final messages = <ChatMessage>[];
    for (final item in data.whereType<Map>()) {
      final map = Map<String, dynamic>.from(item);
      final fromUser = _string(map['from_user']);
      final user = fromUser == currentUser.userId ? null : userById[fromUser];
      map['user'] = fromUser == currentUser.userId ? currentUser.username : (user?.username ?? _string(map['user']));
      map['profile_image'] = fromUser == currentUser.userId ? currentUser.profileImage : (user?.profileImage ?? _string(map['profile_image']));
      map['message'] = _string(map['text'], _string(map['message']));
      messages.add(ChatMessage.fromJson(map));
    }

    messages.sort((a, b) {
      final da = _date(a.createdAt) ?? DateTime.fromMillisecondsSinceEpoch(0);
      final db = _date(b.createdAt) ?? DateTime.fromMillisecondsSinceEpoch(0);
      return da.compareTo(db);
    });
    return messages;
  }

  Future<String> uploadImageDataUrl(String dataUrl) async {
    final json = await _appPost('/upload/imageupload', {'image': dataUrl});
    if (_ok(json['status'])) return _string(json['data']);
    throw LiveChatApiException(_string(json['message'], 'Image upload failed'));
  }

  Future<String> sendChatBlock({
    required String senderId,
    required String receivedId,
    required String status,
  }) async {
    final json = await _appPost('/user/send_chat_block', {
      'sendor_id': senderId,
      'recieved_id': receivedId,
      'status': status,
    });
    if (_ok(json['status'])) return _string(json['message'], 'Success');
    throw LiveChatApiException(_string(json['message'], 'Request failed'));
  }

  Future<Map<String, dynamic>> generateRtcToken(String channelName) async {
    final json = await _appPost('/agora/generateRTCToken', {
      'channelName': channelName,
      'uid': 0,
    });
    if (_ok(json['status'])) return json;
    throw LiveChatApiException(_string(json['message'], 'Unable to start video call'));
  }

  Future<String?> checkLoginUserMembership() async {
    final json = await _appPost('/user/check_login_user_membership', {});
    return json['membership_expire']?.toString();
  }
}

class LiveChatSocketService {
  LiveChatSocketService({
    required this.socketBaseUrl,
    required this.currentUserId,
    this.allowBadCertificates = true,
  });

  final String socketBaseUrl;
  final String currentUserId;
  final bool allowBadCertificates;

  IO.Socket? _socket;
  final _messageController = StreamController<ChatMessage>.broadcast();
  Stream<ChatMessage> get messages => _messageController.stream;

  void connect() {
    if (allowBadCertificates) HttpOverrides.global = _BadCertificateHttpOverrides();

    _socket = IO.io(
      socketBaseUrl,
      IO.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .enableForceNew()
          .disableAutoConnect()
          .build(),
    );

    _socket!.onConnect((_) {
      _socket!.emit('login', {'userId': currentUserId});
    });

    _socket!.on('new message', (data) {
      if (data is Map) {
        _messageController.add(ChatMessage.fromJson(Map<String, dynamic>.from(data)));
      }
    });

    _socket!.connect();
  }

  void joinRoom({required String user, required String room}) {
    _socket?.emit('join', {'user': user, 'room': room});
  }

  void sendMessage(ChatMessage message) {
    _socket?.emit('message', message.toSocketPayload());
  }

  void dispose() {
    _socket?.dispose();
    _messageController.close();
  }
}

class LiveChatroomPage extends StatefulWidget {
  const LiveChatroomPage({
    super.key,
    this.api,
    this.accessToken,
    this.accessSign,
    this.initialUserEmail,
    this.encodedInitialUserEmail,
    this.allowBadCertificates = true,
    this.autoCheckMembership = true,
    this.onOpenMembership,
  });

  final LiveChatApi? api;
  final String? accessToken;
  final String? accessSign;
  final String? initialUserEmail;
  final String? encodedInitialUserEmail;
  final bool allowBadCertificates;
  final bool autoCheckMembership;
  final VoidCallback? onOpenMembership;

  @override
  State<LiveChatroomPage> createState() => _LiveChatroomPageState();
}

class _LiveChatroomPageState extends State<LiveChatroomPage> {
  static const Color _maroon = Color(0xFF560827);
  static const Color _deepPink = Color(0xFFA00D41);
  static const Color _lightBg = Color(0xFFFFF4FA);

  final _messageController = TextEditingController();
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _picker = ImagePicker();

  LiveChatApi? _api;
  LiveChatSocketService? _socket;
  StreamSubscription<ChatMessage>? _messageSub;

  ChatCurrentUser? _currentUser;
  List<ChatUser> _users = <ChatUser>[];
  List<ChatUser> _filteredUsers = <ChatUser>[];
  Map<String, String> _roomIds = <String, String>{};
  Map<String, ChatUser> _userById = <String, ChatUser>{};
  ChatUser? _selectedUser;
  List<ChatMessage> _messages = <ChatMessage>[];

  bool _loadingShell = true;
  bool _loadingMessages = false;
  bool _sending = false;
  String? _error;
  String _membershipValue = '';

  bool get _membershipLocked => _membershipValue == 'Yes';

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    _messageSub?.cancel();
    _socket?.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = ChatCurrentUser.fromPrefs(prefs);
      _currentUser = current;
      _membershipValue = prefs.getString('membership') ?? '';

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

      _api = widget.api ??
          LiveChatApi(
            accessToken: token,
            accessSign: sign,
            chatAppUserId: prefs.getString('chatapp_user_id') ?? current.userId,
            chatAppCookie: prefs.getString('chatapp_cookie') ?? '',
            allowBadCertificates: widget.allowBadCertificates,
          );

      if (widget.autoCheckMembership) {
        try {
          final m = await _api!.checkLoginUserMembership();
          if (m != null) {
            _membershipValue = m;
            await prefs.setString('membership', m);
          }
        } catch (_) {}
      }

      _socket = LiveChatSocketService(
        socketBaseUrl: _socketBase,
        currentUserId: current.userId,
        allowBadCertificates: widget.allowBadCertificates,
      );
      _socket!.connect();
      _messageSub = _socket!.messages.listen(_onSocketMessage);

      await _loadUsers();
      if (!mounted) return;
      setState(() => _loadingShell = false);

      final initialEmail = widget.initialUserEmail ?? _decodeBase64Nullable(widget.encodedInitialUserEmail);
      if (initialEmail != null && initialEmail.isNotEmpty) {
        final match = _users.where((u) => u.email == initialEmail).toList();
        if (match.isNotEmpty) await _selectUser(match.first);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingShell = false;
        _error = e.toString();
      });
    }
  }

  String? _decodeBase64Nullable(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      return utf8.decode(base64Decode(value));
    } catch (_) {
      return value;
    }
  }

  Future<void> _loadUsers() async {
    final api = _api;
    final current = _currentUser;
    if (api == null || current == null) return;

    final users = await api.getAllUsers(current.userId);
    final rooms = await api.getRoomIds(current.userId);

    users.sort((a, b) {
      final da = _date(a.messageDateTime) ?? DateTime.fromMillisecondsSinceEpoch(0);
      final db = _date(b.messageDateTime) ?? DateTime.fromMillisecondsSinceEpoch(0);
      return db.compareTo(da);
    });

    _userById = {for (final u in users) u.id: u};
    _roomIds = rooms;
    _users = users;
    _filteredUsers = users;
  }

  Future<void> _refreshUsers() async {
    setState(() => _loadingShell = true);
    try {
      await _loadUsers();
    } catch (e) {
      _snack(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _loadingShell = false);
    }
  }

  Future<void> _selectUser(ChatUser user) async {
    final api = _api;
    final current = _currentUser;
    if (api == null || current == null) return;

    setState(() {
      _selectedUser = user;
      _loadingMessages = true;
      _messages = <ChatMessage>[];
    });

    try {
      final messages = await api.getAllMessages(
        user1: current.userId,
        user2: user.id,
        userById: _userById,
        currentUser: current,
      );

      final room = _roomIds[user.id] ?? user.raw['room_id']?.toString() ?? '';
      if (room.isNotEmpty) _socket?.joinRoom(user: current.username, room: room);

      if (!mounted) return;
      setState(() => _messages = messages);
      _scrollToBottom();
    } catch (e) {
      _snack(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _loadingMessages = false);
    }
  }

  void _onSocketMessage(ChatMessage message) {
    final selected = _selectedUser;
    if (selected == null) return;
    final room = _roomIds[selected.id] ?? '';
    if (message.room != room) return;

    setState(() => _messages.add(message));
    _scrollToBottom();
  }

  void _filterUsers(String keyword) {
    final q = keyword.toLowerCase().trim();
    setState(() {
      if (q.isEmpty) {
        _filteredUsers = _users;
      } else {
        _filteredUsers = _users.where((u) {
          return u.username.toLowerCase().contains(q) ||
              u.email.toLowerCase().contains(q) ||
              u.lastMessage.toLowerCase().contains(q);
        }).toList();
      }
    });
  }

  Future<void> _sendText() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _selectedUser == null || _currentUser == null) return;
    if (_selectedUser!.isBlocked) return;

    final room = _roomIds[_selectedUser!.id] ?? '';
    final message = ChatMessage(
      raw: const {},
      fromUser: _currentUser!.userId,
      toUser: _selectedUser!.id,
      user: _currentUser!.username,
      profileImage: _currentUser!.profileImage,
      message: text,
      image: 'undefined',
      room: room,
      createdAt: DateTime.now().toIso8601String(),
    );

    setState(() {
      _sending = true;
      _messages.add(message);
      _messageController.clear();
    });
    _scrollToBottom();

    try {
      _socket?.sendMessage(message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickAndSendImage() async {
    if (_selectedUser == null || _currentUser == null || _selectedUser!.isBlocked) return;
    final api = _api;
    if (api == null) return;

    final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 82);
    if (picked == null) return;

    setState(() => _sending = true);
    try {
      final bytes = await picked.readAsBytes();
      final ext = picked.name.toLowerCase().endsWith('.png') ? 'png' : 'jpeg';
      final dataUrl = 'data:image/$ext;base64,${base64Encode(bytes)}';
      final fileName = await api.uploadImageDataUrl(dataUrl);
      final room = _roomIds[_selectedUser!.id] ?? '';

      final message = ChatMessage(
        raw: const {},
        fromUser: _currentUser!.userId,
        toUser: _selectedUser!.id,
        user: _currentUser!.username,
        profileImage: _currentUser!.profileImage,
        message: 'undefined',
        image: fileName,
        room: room,
        createdAt: DateTime.now().toIso8601String(),
      );

      setState(() => _messages.add(message));
      _socket?.sendMessage(message);
      _scrollToBottom();
    } catch (e) {
      _snack(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _blockOrUnblockSelected() async {
    final api = _api;
    final selected = _selectedUser;
    final current = _currentUser;
    if (api == null || selected == null || current == null) return;

    final nextStatus = selected.isBlocked ? '0' : '1';
    setState(() => _sending = true);
    try {
      final msg = await api.sendChatBlock(
        senderId: current.userId,
        receivedId: selected.id,
        status: nextStatus,
      );
      _snack(msg);
      final updated = selected.copyWith(blockUser: nextStatus);
      setState(() {
        _selectedUser = updated;
        _users = _users.map((u) => u.id == updated.id ? updated : u).toList();
        _filteredUsers = _filteredUsers.map((u) => u.id == updated.id ? updated : u).toList();
      });
    } catch (e) {
      _snack(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _startVideoCall() async {
    final api = _api;
    final selected = _selectedUser;
    final current = _currentUser;
    if (api == null || selected == null || current == null) return;

    try {
      final channel = 'channel_${DateTime.now().millisecondsSinceEpoch}${DateTime.now().microsecond % 1000}';
      final token = await api.generateRtcToken(channel);
      final appId = _string(token['appId']);
      final channelName = _string(token['channelName'], channel);
      final liveToken = _string(token['token']);
      final url = Uri.parse(
        'https://beatflirtevent.com/agora_video/?appid=${Uri.encodeComponent(appId)}'
        '&channel=${Uri.encodeComponent(channelName)}'
        '&token=${Uri.encodeComponent(liveToken)}'
        '&user_name=${Uri.encodeComponent(current.email)}'
        '&return_url=${Uri.encodeComponent('https://beatflirtevent.com/messenger')}',
      );
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      _snack(e.toString(), error: true);
    }
  }

  void _openSelectedProfile() {
    final selected = _selectedUser;
    if (selected == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BeatSingleUserProfileScreen(userId: selected.id),
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    CustomSnackbar.show(
          'Notification',
          message,
          isError: false,
        );
  }

  @override
  Widget build(BuildContext context) {
    if (_membershipLocked) return _membershipLockedScreen();

    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent,elevation: 0,
      leading: IconButton(onPressed: (){Get.back();}, icon: Icon(Icons.arrow_back_ios,color: Colors.black,size: 20,)),),
      backgroundColor: _lightBg,
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: _mainContent(),
            ),
            if (_loadingShell)
              Positioned.fill(
                child: Container(
                  color: Colors.white.withValues(alpha: 0.55),
                  child: const Center(child: CircularProgressIndicator(color: _maroon)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _mainContent() {
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 42),
            const SizedBox(height: 10),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _refreshUsers,
              style: ElevatedButton.styleFrom(backgroundColor: _maroon, foregroundColor: Colors.white),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_users.isEmpty && !_loadingShell) return _emptyNoMessages();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 30, offset: Offset(0, 10))],
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 760;
          if (wide) {
            return Row(
              children: [
                SizedBox(width: 330, child: _chatList()),
                Expanded(child: _chatPane(showBack: false)),
              ],
            );
          }

          if (_selectedUser == null) return _chatList();
          return _chatPane(showBack: true);
        },
      ),
    );
  }

  Widget _chatList() {
    return Container(
      color: const Color(0xFFF8F9FA),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: TextField(
              controller: _searchController,
              onChanged: _filterUsers,
              decoration: InputDecoration(
                hintText: 'Search...',
                filled: true,
                fillColor: const Color(0xFFFDFDFD),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: const BorderSide(color: Color(0xFFEEEEEE))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: const BorderSide(color: Color(0xFFEEEEEE))),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: _maroon,
              onRefresh: _refreshUsers,
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: _filteredUsers.length,
                itemBuilder: (context, index) {
                  final user = _filteredUsers[index];
                  final active = _selectedUser?.email == user.email;
                  return _userTile(user, active);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _userTile(ChatUser user, bool active) {
    return InkWell(
      onTap: () => _selectUser(user),
      child: Container(
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          border: Border(left: BorderSide(color: active ? _maroon : Colors.transparent, width: 4)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            _avatar(user.profileImage, size: 50),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.username, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF333333), fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(user.lastMessage, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF888888), fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(_dayLabel(user.messageDateTime), style: const TextStyle(color: Color(0xFFAAAAAA), fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _chatPane({required bool showBack}) {
    final selected = _selectedUser;
    if (selected == null) return _emptyStartChat();

    return Column(
      children: [
        _chatHeader(selected, showBack: showBack),
        Expanded(
          child: _loadingMessages
              ? const Center(child: CircularProgressIndicator(color: _maroon))
              : _messageList(),
        ),
        if (selected.isBlocked)
          _blockedFooter(selected)
        else
          _chatFooter(),
      ],
    );
  }

  Widget _chatHeader(ChatUser user, {required bool showBack}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [_maroon, _deepPink]),
        boxShadow: [BoxShadow(color: Color(0x26000000), blurRadius: 15, offset: Offset(0, 4))],
      ),
      child: Row(
        children: [
          if (showBack)
            IconButton(
              onPressed: () => setState(() => _selectedUser = null),
              icon: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          InkWell(onTap: _openSelectedProfile, child: _avatar(user.profileImage, size: 45)),
          const SizedBox(width: 14),
          Expanded(
            child: InkWell(
              onTap: _openSelectedProfile,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.username, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
                  Text(user.isOnline ? 'Online' : 'Offline', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: _startVideoCall,
            icon: const Icon(Icons.videocam, color: Colors.white),
          ),
          PopupMenuButton<String>(
            color: Colors.white,
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (_) => _blockOrUnblockSelected(),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'block', child: Text(user.isBlocked ? 'Unblock' : 'Block')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _messageList() {
    return Container(
      color: const Color(0xFFE5DDD5),
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(15),
        itemCount: _messages.length,
        itemBuilder: (context, index) => _messageBubble(_messages[index]),
      ),
    );
  }

  Widget _messageBubble(ChatMessage message) {
    final current = _currentUser;
    final isMine = current != null && message.isMine(current);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isMine ? const Color(0xFFDCF8C6) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(isMine ? 8 : 0),
            topRight: Radius.circular(isMine ? 0 : 8),
            bottomLeft: const Radius.circular(8),
            bottomRight: const Radius.circular(8),
          ),
          boxShadow: const [BoxShadow(color: Color(0x21000000), blurRadius: 1, offset: Offset(0, 1))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message.hasImage)
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: CachedNetworkImage(
  imageUrl: _resolveChatImage(message.image),
  width: 230,
                  fit: BoxFit.cover,
                  errorWidget: (_, url, __) => const SizedBox(width: 180, height: 120, child: Icon(Icons.broken_image)),
),
              ),
            if (message.hasText)
              Padding(
                padding: EdgeInsets.only(top: message.hasImage ? 6 : 0),
                child: Text(message.message, style: const TextStyle(color: Color(0xFF303030), fontSize: 14.5, height: 1.35)),
              ),
            const SizedBox(height: 3),
            Text(_timeLabel(message.createdAt), style: const TextStyle(color: Colors.black45, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _chatFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      color: const Color(0xFFF0F0F0),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(25), boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 1)]),
              child: Row(
                children: [
                  InkWell(
                    onTap: _pickAndSendImage,
                    child: const SizedBox(width: 34, height: 34, child: Icon(Icons.attach_file, color: Color(0xFF919191))),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 4,
                      onSubmitted: (_) => _sendText(),
                      decoration: const InputDecoration(hintText: 'Type a message...', border: InputBorder.none),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 45,
            height: 45,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF008069), foregroundColor: Colors.white, shape: const CircleBorder(), padding: EdgeInsets.zero),
              onPressed: _sending ? null : _sendText,
              child: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _blockedFooter(ChatUser user) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: const Color(0xFFFFF5F5),
      child: Text(
        "Can't send a message to blocked contact ${user.username}.",
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _emptyStartChat() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Opacity(opacity: .5, child: CachedNetworkImage(
  imageUrl: '${_webBase}assets/img/logo/logo.png',
  width: 120, errorWidget: (_, url, __) => const Icon(Icons.chat, size: 80, color: _maroon)
)),
            const SizedBox(height: 18),
            const Text('Send and Receive Messages, start chat!', style: TextStyle(color: Colors.black54, fontSize: 16)),
          ],
        ),
      ),
    );
  }

  Widget _emptyNoMessages() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(opacity: .65, child: CachedNetworkImage(
  imageUrl: '${_webBase}assets/img/logo/logo.png',
  width: 110, errorWidget: (_, url, __) => const Icon(Icons.forum_outlined, size: 80, color: _maroon)
)),
            const SizedBox(height: 14),
            const Text('No Messages Yet', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: _maroon)),
            const SizedBox(height: 6),
            const Text("Looks like you haven't started any conversations. Start exploring and say hi to someone!", textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
          ],
        ),
      ),
    );
  }

  Widget _membershipLockedScreen() {
    return Scaffold(
      backgroundColor: _lightBg,
      body: Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_maroon, Color(0xFF06032C)]),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Beat Flirt Team!', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              const Text('"You have not purchased a Beat Flirt membership plan. Buy membership"', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 15)),
              const SizedBox(height: 18),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: _maroon, foregroundColor: Colors.white),
                 onPressed: widget.onOpenMembership ?? () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const UpgradePage()),
                  );
                },
                child: const Text('Purchase'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatar(String image, {double size = 50}) {
    return ClipOval(
      child: CachedNetworkImage(
  imageUrl: _resolveChatImage(image),
  width: size,
        height: size,
        fit: BoxFit.cover,
        errorWidget: (_, url, __) => Container(
          width: size,
          height: size,
          color: Colors.white,
          alignment: Alignment.center,
          child: Icon(Icons.person, color: _maroon, size: size * .55),
        ),
),
    );
  }
}


// /// ============================================================
// /// BEAT FLIRT - COMPLETE CHATROOM IMPLEMENTATION
// /// ============================================================
// /// This file contains:
// /// - Models: User, Message, Conversation, ChatRoom, Attachment
// /// - API Service: All chat-related API endpoints
// /// - Provider: State management with ChangeNotifier
// /// - UI Screens: Complete chat interface with all features
// /// 
// /// Based on: https://web.beatflirtevent.com/messenger
// /// Platform: Events, Nightlife & Dating
// /// ============================================================

// import 'dart:async';
// import 'dart:convert';
// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'package:image_picker/image_picker.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:web_socket_channel/web_socket_channel.dart';

// // ============================================================
// // SECTION 1: DATA MODELS
// // ============================================================

// /// User Model - Represents a user in the chat system
// class User {
//   final String id;
//   final String username;
//   final String displayName;
//   final String email;
//   final String? avatarUrl;
//   final String? bio;
//   final bool isOnline;
//   final DateTime lastSeen;
//   final UserType userType;
//   final List<String> interests;
//   final String? eventId; // Associated event if applicable
//   final DateTime createdAt;
//   final DateTime updatedAt;

//   User({
//     required this.id,
//     required this.username,
//     required this.displayName,
//     required this.email,
//     this.avatarUrl,
//     this.bio,
//     this.isOnline = false,
//     required this.lastSeen,
//     this.userType = UserType.user,
//     this.interests = const [],
//     this.eventId,
//     required this.createdAt,
//     required this.updatedAt,
//   });

//   factory User.fromJson(Map<String, dynamic> json) {
//     return User(
//       id: json['id'] ?? '',
//       username: json['username'] ?? '',
//       displayName: json['display_name'] ?? json['displayName'] ?? '',
//       email: json['email'] ?? '',
//       avatarUrl: json['avatar_url'] ?? json['avatarUrl'],
//       bio: json['bio'],
//       isOnline: json['is_online'] ?? json['isOnline'] ?? false,
//       lastSeen: json['last_seen'] != null
//           ? DateTime.parse(json['last_seen'])
//           : json['lastSeen'] != null
//               ? DateTime.parse(json['lastSeen'])
//               : DateTime.now(),
//       userType: UserType.values.firstWhere(
//         (e) => e.name == (json['user_type'] ?? json['userType'] ?? 'user'),
//         orElse: () => UserType.user,
//       ),
//       interests: List<String>.from(json['interests'] ?? []),
//       eventId: json['event_id'] ?? json['eventId'],
//       createdAt: json['created_at'] != null
//           ? DateTime.parse(json['created_at'])
//           : json['createdAt'] != null
//               ? DateTime.parse(json['createdAt'])
//               : DateTime.now(),
//       updatedAt: json['updated_at'] != null
//           ? DateTime.parse(json['updated_at'])
//           : json['updatedAt'] != null
//               ? DateTime.parse(json['updatedAt'])
//               : DateTime.now(),
//     );
//   }

//   Map<String, dynamic> toJson() {
//     return {
//       'id': id,
//       'username': username,
//       'display_name': displayName,
//       'email': email,
//       'avatar_url': avatarUrl,
//       'bio': bio,
//       'is_online': isOnline,
//       'last_seen': lastSeen.toIso8601String(),
//       'user_type': userType.name,
//       'interests': interests,
//       'event_id': eventId,
//       'created_at': createdAt.toIso8601String(),
//       'updated_at': updatedAt.toIso8601String(),
//     };
//   }

//   User copyWith({
//     String? id,
//     String? username,
//     String? displayName,
//     String? email,
//     String? avatarUrl,
//     String? bio,
//     bool? isOnline,
//     DateTime? lastSeen,
//     UserType? userType,
//     List<String>? interests,
//     String? eventId,
//     DateTime? createdAt,
//     DateTime? updatedAt,
//   }) {
//     return User(
//       id: id ?? this.id,
//       username: username ?? this.username,
//       displayName: displayName ?? this.displayName,
//       email: email ?? this.email,
//       avatarUrl: avatarUrl ?? this.avatarUrl,
//       bio: bio ?? this.bio,
//       isOnline: isOnline ?? this.isOnline,
//       lastSeen: lastSeen ?? this.lastSeen,
//       userType: userType ?? this.userType,
//       interests: interests ?? this.interests,
//       eventId: eventId ?? this.eventId,
//       createdAt: createdAt ?? this.createdAt,
//       updatedAt: updatedAt ?? this.updatedAt,
//     );
//   }
// }

// /// User Type Enum
// enum UserType {
//   user,
//   vip,
//   admin,
//   organizer,
//   celebrity,
// }

// /// Message Model - Represents a chat message
// class Message {
//   final String id;
//   final String conversationId;
//   final String senderId;
//   final String? recipientId;
//   final MessageType type;
//   final String content;
//   final String? attachmentUrl;
//   final AttachmentType? attachmentType;
//   final String? attachmentName;
//   final int? attachmentSize;
//   final MessageStatus status;
//   final bool isRead;
//   final DateTime readAt;
//   final DateTime createdAt;
//   final DateTime updatedAt;
//   final MessageReply? replyTo;
//   final LocationData? location;
//   final List<String> reactions;
//   final bool isDeleted;
//   final bool isEdited;

//   Message({
//     required this.id,
//     required this.conversationId,
//     required this.senderId,
//     this.recipientId,
//     this.type = MessageType.text,
//     required this.content,
//     this.attachmentUrl,
//     this.attachmentType,
//     this.attachmentName,
//     this.attachmentSize,
//     this.status = MessageStatus.sent,
//     this.isRead = false,
//     required this.readAt,
//     required this.createdAt,
//     required this.updatedAt,
//     this.replyTo,
//     this.location,
//     this.reactions = const [],
//     this.isDeleted = false,
//     this.isEdited = false,
//   });

//   factory Message.fromJson(Map<String, dynamic> json) {
//     return Message(
//       id: json['id'] ?? '',
//       conversationId: json['conversation_id'] ?? json['conversationId'] ?? '',
//       senderId: json['sender_id'] ?? json['senderId'] ?? '',
//       recipientId: json['recipient_id'] ?? json['recipientId'],
//       type: MessageType.values.firstWhere(
//         (e) => e.name == (json['type'] ?? 'text'),
//         orElse: () => MessageType.text,
//       ),
//       content: json['content'] ?? '',
//       attachmentUrl: json['attachment_url'] ?? json['attachmentUrl'],
//       attachmentType: json['attachment_type'] != null || json['attachmentType'] != null
//           ? AttachmentType.values.firstWhere(
//               (e) => e.name == (json['attachment_type'] ?? json['attachmentType']),
//               orElse: () => AttachmentType.file,
//             )
//           : null,
//       attachmentName: json['attachment_name'] ?? json['attachmentName'],
//       attachmentSize: json['attachment_size'] ?? json['attachmentSize'],
//       status: MessageStatus.values.firstWhere(
//         (e) => e.name == (json['status'] ?? 'sent'),
//         orElse: () => MessageStatus.sent,
//       ),
//       isRead: json['is_read'] ?? json['isRead'] ?? false,
//       readAt: json['read_at'] != null
//           ? DateTime.parse(json['read_at'])
//           : json['readAt'] != null
//               ? DateTime.parse(json['readAt'])
//               : DateTime.now(),
//       createdAt: json['created_at'] != null
//           ? DateTime.parse(json['created_at'])
//           : json['createdAt'] != null
//               ? DateTime.parse(json['createdAt'])
//               : DateTime.now(),
//       updatedAt: json['updated_at'] != null
//           ? DateTime.parse(json['updated_at'])
//           : json['updatedAt'] != null
//               ? DateTime.parse(json['updatedAt'])
//               : DateTime.now(),
//       replyTo: json['reply_to'] != null || json['replyTo'] != null
//           ? MessageReply.fromJson(json['reply_to'] ?? json['replyTo'])
//           : null,
//       location: json['location'] != null
//           ? LocationData.fromJson(json['location'])
//           : null,
//       reactions: List<String>.from(json['reactions'] ?? []),
//       isDeleted: json['is_deleted'] ?? json['isDeleted'] ?? false,
//       isEdited: json['is_edited'] ?? json['isEdited'] ?? false,
//     );
//   }

//   Map<String, dynamic> toJson() {
//     return {
//       'id': id,
//       'conversation_id': conversationId,
//       'sender_id': senderId,
//       'recipient_id': recipientId,
//       'type': type.name,
//       'content': content,
//       'attachment_url': attachmentUrl,
//       'attachment_type': attachmentType?.name,
//       'attachment_name': attachmentName,
//       'attachment_size': attachmentSize,
//       'status': status.name,
//       'is_read': isRead,
//       'read_at': readAt.toIso8601String(),
//       'created_at': createdAt.toIso8601String(),
//       'updated_at': updatedAt.toIso8601String(),
//       'reply_to': replyTo?.toJson(),
//       'location': location?.toJson(),
//       'reactions': reactions,
//       'is_deleted': isDeleted,
//       'is_edited': isEdited,
//     };
//   }

//   Message copyWith({
//     String? id,
//     String? conversationId,
//     String? senderId,
//     String? recipientId,
//     MessageType? type,
//     String? content,
//     String? attachmentUrl,
//     AttachmentType? attachmentType,
//     String? attachmentName,
//     int? attachmentSize,
//     MessageStatus? status,
//     bool? isRead,
//     DateTime? readAt,
//     DateTime? createdAt,
//     DateTime? updatedAt,
//     MessageReply? replyTo,
//     LocationData? location,
//     List<String>? reactions,
//     bool? isDeleted,
//     bool? isEdited,
//   }) {
//     return Message(
//       id: id ?? this.id,
//       conversationId: conversationId ?? this.conversationId,
//       senderId: senderId ?? this.senderId,
//       recipientId: recipientId ?? this.recipientId,
//       type: type ?? this.type,
//       content: content ?? this.content,
//       attachmentUrl: attachmentUrl ?? this.attachmentUrl,
//       attachmentType: attachmentType ?? this.attachmentType,
//       attachmentName: attachmentName ?? this.attachmentName,
//       attachmentSize: attachmentSize ?? this.attachmentSize,
//       status: status ?? this.status,
//       isRead: isRead ?? this.isRead,
//       readAt: readAt ?? this.readAt,
//       createdAt: createdAt ?? this.createdAt,
//       updatedAt: updatedAt ?? this.updatedAt,
//       replyTo: replyTo ?? this.replyTo,
//       location: location ?? this.location,
//       reactions: reactions ?? this.reactions,
//       isDeleted: isDeleted ?? this.isDeleted,
//       isEdited: isEdited ?? this.isEdited,
//     );
//   }
// }

// /// Message Type Enum
// enum MessageType {
//   text,
//   image,
//   video,
//   audio,
//   file,
//   location,
//   iceBreaker,
//   system,
//   event,
//   gift,
// }

// /// Message Status Enum
// enum MessageStatus {
//   sending,
//   sent,
//   delivered,
//   read,
//   failed,
// }

// /// Attachment Type Enum
// enum AttachmentType {
//   image,
//   video,
//   audio,
//   file,
//   gif,
//   sticker,
// }

// /// Message Reply Model
// class MessageReply {
//   final String id;
//   final String messageId;
//   final String senderId;
//   final String content;
//   final MessageType type;
//   final String? attachmentUrl;

//   MessageReply({
//     required this.id,
//     required this.messageId,
//     required this.senderId,
//     required this.content,
//     this.type = MessageType.text,
//     this.attachmentUrl,
//   });

//   factory MessageReply.fromJson(Map<String, dynamic> json) {
//     return MessageReply(
//       id: json['id'] ?? '',
//       messageId: json['message_id'] ?? json['messageId'] ?? '',
//       senderId: json['sender_id'] ?? json['senderId'] ?? '',
//       content: json['content'] ?? '',
//       type: MessageType.values.firstWhere(
//         (e) => e.name == (json['type'] ?? 'text'),
//         orElse: () => MessageType.text,
//       ),
//       attachmentUrl: json['attachment_url'] ?? json['attachmentUrl'],
//     );
//   }

//   Map<String, dynamic> toJson() {
//     return {
//       'id': id,
//       'message_id': messageId,
//       'sender_id': senderId,
//       'content': content,
//       'type': type.name,
//       'attachment_url': attachmentUrl,
//     };
//   }
// }

// /// Location Data Model
// class LocationData {
//   final double latitude;
//   final double longitude;
//   final String? address;
//   final String? name;

//   LocationData({
//     required this.latitude,
//     required this.longitude,
//     this.address,
//     this.name,
//   });

//   factory LocationData.fromJson(Map<String, dynamic> json) {
//     return LocationData(
//       latitude: (json['latitude'] ?? 0.0).toDouble(),
//       longitude: (json['longitude'] ?? 0.0).toDouble(),
//       address: json['address'],
//       name: json['name'],
//     );
//   }

//   Map<String, dynamic> toJson() {
//     return {
//       'latitude': latitude,
//       'longitude': longitude,
//       'address': address,
//       'name': name,
//     };
//   }
// }

// /// Conversation Model - Represents a chat conversation
// class Conversation {
//   final String id;
//   final ConversationType type;
//   final String name;
//   final String? avatarUrl;
//   final List<String> participantIds;
//   final List<User> participants;
//   final String? eventId;
//   final String? lastMessageId;
//   final Message? lastMessage;
//   final int unreadCount;
//   final bool isPinned;
//   final bool isMuted;
//   final bool isArchived;
//   final bool isStarred;
//   final bool isBlocked;
//   final bool hasIceBreakers;
//   final DateTime lastActivityAt;
//   final DateTime createdAt;
//   final DateTime updatedAt;

//   Conversation({
//     required this.id,
//     this.type = ConversationType.private,
//     required this.name,
//     this.avatarUrl,
//     this.participantIds = const [],
//     this.participants = const [],
//     this.eventId,
//     this.lastMessageId,
//     this.lastMessage,
//     this.unreadCount = 0,
//     this.isPinned = false,
//     this.isMuted = false,
//     this.isArchived = false,
//     this.isStarred = false,
//     this.isBlocked = false,
//     this.hasIceBreakers = false,
//     required this.lastActivityAt,
//     required this.createdAt,
//     required this.updatedAt,
//   });

//   factory Conversation.fromJson(Map<String, dynamic> json) {
//     return Conversation(
//       id: json['id'] ?? '',
//       type: ConversationType.values.firstWhere(
//         (e) => e.name == (json['type'] ?? 'private'),
//         orElse: () => ConversationType.private,
//       ),
//       name: json['name'] ?? '',
//       avatarUrl: json['avatar_url'] ?? json['avatarUrl'],
//       participantIds: List<String>.from(json['participant_ids'] ?? json['participantIds'] ?? []),
//       participants: (json['participants'] as List<dynamic>?)
//               ?.map((p) => User.fromJson(p))
//               .toList() ??
//           [],
//       eventId: json['event_id'] ?? json['eventId'],
//       lastMessageId: json['last_message_id'] ?? json['lastMessageId'],
//       lastMessage: json['last_message'] != null || json['lastMessage'] != null
//           ? Message.fromJson(json['last_message'] ?? json['lastMessage'])
//           : null,
//       unreadCount: json['unread_count'] ?? json['unreadCount'] ?? 0,
//       isPinned: json['is_pinned'] ?? json['isPinned'] ?? false,
//       isMuted: json['is_muted'] ?? json['isMuted'] ?? false,
//       isArchived: json['is_archived'] ?? json['isArchived'] ?? false,
//       isStarred: json['is_starred'] ?? json['isStarred'] ?? false,
//       isBlocked: json['is_blocked'] ?? json['isBlocked'] ?? false,
//       hasIceBreakers: json['has_ice_breakers'] ?? json['hasIceBreakers'] ?? false,
//       lastActivityAt: json['last_activity_at'] != null
//           ? DateTime.parse(json['last_activity_at'])
//           : json['lastActivityAt'] != null
//               ? DateTime.parse(json['lastActivityAt'])
//               : DateTime.now(),
//       createdAt: json['created_at'] != null
//           ? DateTime.parse(json['created_at'])
//           : json['createdAt'] != null
//               ? DateTime.parse(json['createdAt'])
//               : DateTime.now(),
//       updatedAt: json['updated_at'] != null
//           ? DateTime.parse(json['updated_at'])
//           : json['updatedAt'] != null
//               ? DateTime.parse(json['updatedAt'])
//               : DateTime.now(),
//     );
//   }

//   Map<String, dynamic> toJson() {
//     return {
//       'id': id,
//       'type': type.name,
//       'name': name,
//       'avatar_url': avatarUrl,
//       'participant_ids': participantIds,
//       'participants': participants.map((p) => p.toJson()).toList(),
//       'event_id': eventId,
//       'last_message_id': lastMessageId,
//       'last_message': lastMessage?.toJson(),
//       'unread_count': unreadCount,
//       'is_pinned': isPinned,
//       'is_muted': isMuted,
//       'is_archived': isArchived,
//       'is_starred': isStarred,
//       'is_blocked': isBlocked,
//       'has_ice_breakers': hasIceBreakers,
//       'last_activity_at': lastActivityAt.toIso8601String(),
//       'created_at': createdAt.toIso8601String(),
//       'updated_at': updatedAt.toIso8601String(),
//     };
//   }

//   Conversation copyWith({
//     String? id,
//     ConversationType? type,
//     String? name,
//     String? avatarUrl,
//     List<String>? participantIds,
//     List<User>? participants,
//     String? eventId,
//     String? lastMessageId,
//     Message? lastMessage,
//     int? unreadCount,
//     bool? isPinned,
//     bool? isMuted,
//     bool? isArchived,
//     bool? isStarred,
//     bool? isBlocked,
//     bool? hasIceBreakers,
//     DateTime? lastActivityAt,
//     DateTime? createdAt,
//     DateTime? updatedAt,
//   }) {
//     return Conversation(
//       id: id ?? this.id,
//       type: type ?? this.type,
//       name: name ?? this.name,
//       avatarUrl: avatarUrl ?? this.avatarUrl,
//       participantIds: participantIds ?? this.participantIds,
//       participants: participants ?? this.participants,
//       eventId: eventId ?? this.eventId,
//       lastMessageId: lastMessageId ?? this.lastMessageId,
//       lastMessage: lastMessage ?? this.lastMessage,
//       unreadCount: unreadCount ?? this.unreadCount,
//       isPinned: isPinned ?? this.isPinned,
//       isMuted: isMuted ?? this.isMuted,
//       isArchived: isArchived ?? this.isArchived,
//       isStarred: isStarred ?? this.isStarred,
//       isBlocked: isBlocked ?? this.isBlocked,
//       hasIceBreakers: hasIceBreakers ?? this.hasIceBreakers,
//       lastActivityAt: lastActivityAt ?? this.lastActivityAt,
//       createdAt: createdAt ?? this.createdAt,
//       updatedAt: updatedAt ?? this.updatedAt,
//     );
//   }
// }

// /// Conversation Type Enum
// enum ConversationType {
//   private,
//   group,
//   event,
//   speedDating,
//   vip,
// }

// /// Ice Breaker Model - Pre-defined conversation starters
// class IceBreaker {
//   final String id;
//   final String category;
//   final String question;
//   final List<String> quickReplies;
//   final bool isActive;

//   IceBreaker({
//     required this.id,
//     required this.category,
//     required this.question,
//     this.quickReplies = const [],
//     this.isActive = true,
//   });

//   factory IceBreaker.fromJson(Map<String, dynamic> json) {
//     return IceBreaker(
//       id: json['id'] ?? '',
//       category: json['category'] ?? '',
//       question: json['question'] ?? '',
//       quickReplies: List<String>.from(json['quick_replies'] ?? json['quickReplies'] ?? []),
//       isActive: json['is_active'] ?? json['isActive'] ?? true,
//     );
//   }

//   Map<String, dynamic> toJson() {
//     return {
//       'id': id,
//       'category': category,
//       'question': question,
//       'quick_replies': quickReplies,
//       'is_active': isActive,
//     };
//   }
// }

// /// Notification Settings Model
// class NotificationSettings {
//   final bool pushEnabled;
//   final bool soundEnabled;
//   final bool vibrationEnabled;
//   final bool showPreview;
//   final Map<String, bool> conversationSettings;

//   NotificationSettings({
//     this.pushEnabled = true,
//     this.soundEnabled = true,
//     this.vibrationEnabled = true,
//     this.showPreview = true,
//     this.conversationSettings = const {},
//   });

//   factory NotificationSettings.fromJson(Map<String, dynamic> json) {
//     return NotificationSettings(
//       pushEnabled: json['push_enabled'] ?? json['pushEnabled'] ?? true,
//       soundEnabled: json['sound_enabled'] ?? json['soundEnabled'] ?? true,
//       vibrationEnabled: json['vibration_enabled'] ?? json['vibrationEnabled'] ?? true,
//       showPreview: json['show_preview'] ?? json['showPreview'] ?? true,
//       conversationSettings: Map<String, bool>.from(
//         json['conversation_settings'] ?? json['conversationSettings'] ?? {},
//       ),
//     );
//   }

//   Map<String, dynamic> toJson() {
//     return {
//       'push_enabled': pushEnabled,
//       'sound_enabled': soundEnabled,
//       'vibration_enabled': vibrationEnabled,
//       'show_preview': showPreview,
//       'conversation_settings': conversationSettings,
//     };
//   }
// }

// // ============================================================
// // SECTION 2: API SERVICE
// // ============================================================

// /// API Response wrapper
// class ApiResponse<T> {
//   final bool success;
//   final T? data;
//   final String? message;
//   final String? error;
//   final int statusCode;
//   final PaginationInfo? pagination;

//   ApiResponse({
//     required this.success,
//     this.data,
//     this.message,
//     this.error,
//     this.statusCode = 200,
//     this.pagination,
//   });

//   factory ApiResponse.fromJson(
//     Map<String, dynamic> json,
//     T Function(dynamic)? fromJsonT,
//   ) {
//     return ApiResponse(
//       success: json['success'] ?? true,
//       data: json['data'] != null && fromJsonT != null
//           ? fromJsonT(json['data'])
//           : json['data'],
//       message: json['message'],
//       error: json['error'],
//       statusCode: json['status_code'] ?? json['statusCode'] ?? 200,
//       pagination: json['pagination'] != null
//           ? PaginationInfo.fromJson(json['pagination'])
//           : null,
//     );
//   }
// }

// /// Pagination Info
// class PaginationInfo {
//   final int currentPage;
//   final int totalPages;
//   final int totalItems;
//   final int itemsPerPage;
//   final bool hasNextPage;
//   final bool hasPreviousPage;

//   PaginationInfo({
//     this.currentPage = 1,
//     this.totalPages = 1,
//     this.totalItems = 0,
//     this.itemsPerPage = 20,
//     this.hasNextPage = false,
//     this.hasPreviousPage = false,
//   });

//   factory PaginationInfo.fromJson(Map<String, dynamic> json) {
//     return PaginationInfo(
//       currentPage: json['current_page'] ?? json['currentPage'] ?? 1,
//       totalPages: json['total_pages'] ?? json['totalPages'] ?? 1,
//       totalItems: json['total_items'] ?? json['totalItems'] ?? 0,
//       itemsPerPage: json['items_per_page'] ?? json['itemsPerPage'] ?? 20,
//       hasNextPage: json['has_next_page'] ?? json['hasNextPage'] ?? false,
//       hasPreviousPage: json['has_previous_page'] ?? json['hasPreviousPage'] ?? false,
//     );
//   }
// }

// /// Chat API Service - All API endpoints for chat functionality
// class ChatApiService {
//   // Base URL - Replace with actual API endpoint
//   static const String baseUrl = 'https://api.beatflirtevent.com/v1';
  
//   // WebSocket URL for real-time messaging
//   static const String wsUrl = 'wss://api.beatflirtevent.com/ws';

//   // Auth token - should be set after login
//   String? _authToken;
//   String? _userId;

//   // HTTP Client
//   final http.Client _client = http.Client();

//   // Set auth credentials
//   void setCredentials(String token, String userId) {
//     _authToken = token;
//     _userId = userId;
//   }

//   // Clear credentials on logout
//   void clearCredentials() {
//     _authToken = null;
//     _userId = null;
//   }

//   // Get headers for requests
//   Map<String, String> get _headers {
//     final headers = {
//       'Content-Type': 'application/json',
//       'Accept': 'application/json',
//     };
//     if (_authToken != null) {
//       headers['Authorization'] = 'Bearer $_authToken';
//     }
//     return headers;
//   }

//   // =====================================================
//   // CONVERSATION ENDPOINTS
//   // =====================================================

//   /// Get all conversations for the current user
//   /// Endpoint: GET /conversations
//   /// Query params: page, limit, type, is_pinned, is_archived
//   Future<ApiResponse<List<Conversation>>> getConversations({
//     int page = 1,
//     int limit = 20,
//     ConversationType? type,
//     bool? isPinned,
//     bool? isArchived,
//   }) async {
//     try {
//       final queryParams = {
//         'page': page.toString(),
//         'limit': limit.toString(),
//         if (type != null) 'type': type.name,
//         if (isPinned != null) 'is_pinned': isPinned.toString(),
//         if (isArchived != null) 'is_archived': isArchived.toString(),
//       };

//       final uri = Uri.parse('$baseUrl/conversations').replace(
//         queryParameters: queryParams,
//       );

//       final response = await _client.get(uri, headers: _headers);

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         final conversations = (data['data'] as List<dynamic>?)
//                 ?.map((c) => Conversation.fromJson(c))
//                 .toList() ??
//             [];
//         return ApiResponse(
//           success: true,
//           data: conversations,
//           pagination: data['pagination'] != null
//               ? PaginationInfo.fromJson(data['pagination'])
//               : null,
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to fetch conversations',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Get a single conversation by ID
//   /// Endpoint: GET /conversations/{id}
//   Future<ApiResponse<Conversation>> getConversation(String conversationId) async {
//     try {
//       final response = await _client.get(
//         Uri.parse('$baseUrl/conversations/$conversationId'),
//         headers: _headers,
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: Conversation.fromJson(data['data']),
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to fetch conversation',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Create a new conversation
//   /// Endpoint: POST /conversations
//   Future<ApiResponse<Conversation>> createConversation({
//     required String name,
//     required ConversationType type,
//     required List<String> participantIds,
//     String? eventId,
//     String? avatarUrl,
//     bool hasIceBreakers = false,
//   }) async {
//     try {
//       final body = json.encode({
//         'name': name,
//         'type': type.name,
//         'participant_ids': participantIds,
//         if (eventId != null) 'event_id': eventId,
//         if (avatarUrl != null) 'avatar_url': avatarUrl,
//         'has_ice_breakers': hasIceBreakers,
//       });

//       final response = await _client.post(
//         Uri.parse('$baseUrl/conversations'),
//         headers: _headers,
//         body: body,
//       );

//       if (response.statusCode == 201 || response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: Conversation.fromJson(data['data']),
//           message: data['message'],
//         );
//       } else {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: false,
//           error: data['error'] ?? 'Failed to create conversation',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Start a private chat with another user
//   /// Endpoint: POST /conversations/private
//   Future<ApiResponse<Conversation>> startPrivateChat(String userId) async {
//     try {
//       final body = json.encode({
//         'user_id': userId,
//       });

//       final response = await _client.post(
//         Uri.parse('$baseUrl/conversations/private'),
//         headers: _headers,
//         body: body,
//       );

//       if (response.statusCode == 201 || response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: Conversation.fromJson(data['data']),
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to start private chat',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Update conversation settings
//   /// Endpoint: PATCH /conversations/{id}
//   Future<ApiResponse<Conversation>> updateConversation(
//     String conversationId, {
//     String? name,
//     String? avatarUrl,
//     bool? isPinned,
//     bool? isMuted,
//     bool? isArchived,
//     bool? isStarred,
//   }) async {
//     try {
//       final body = json.encode({
//         if (name != null) 'name': name,
//         if (avatarUrl != null) 'avatar_url': avatarUrl,
//         if (isPinned != null) 'is_pinned': isPinned,
//         if (isMuted != null) 'is_muted': isMuted,
//         if (isArchived != null) 'is_archived': isArchived,
//         if (isStarred != null) 'is_starred': isStarred,
//       });

//       final response = await _client.patch(
//         Uri.parse('$baseUrl/conversations/$conversationId'),
//         headers: _headers,
//         body: body,
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: Conversation.fromJson(data['data']),
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to update conversation',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Delete/archive a conversation
//   /// Endpoint: DELETE /conversations/{id}
//   Future<ApiResponse<bool>> deleteConversation(String conversationId) async {
//     try {
//       final response = await _client.delete(
//         Uri.parse('$baseUrl/conversations/$conversationId'),
//         headers: _headers,
//       );

//       if (response.statusCode == 200 || response.statusCode == 204) {
//         return ApiResponse(
//           success: true,
//           data: true,
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to delete conversation',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Leave a group conversation
//   /// Endpoint: POST /conversations/{id}/leave
//   Future<ApiResponse<bool>> leaveConversation(String conversationId) async {
//     try {
//       final response = await _client.post(
//         Uri.parse('$baseUrl/conversations/$conversationId/leave'),
//         headers: _headers,
//       );

//       return ApiResponse(
//         success: response.statusCode == 200,
//         data: response.statusCode == 200,
//         statusCode: response.statusCode,
//       );
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Add participants to a group conversation
//   /// Endpoint: POST /conversations/{id}/participants
//   Future<ApiResponse<Conversation>> addParticipants(
//     String conversationId,
//     List<String> userIds,
//   ) async {
//     try {
//       final body = json.encode({
//         'user_ids': userIds,
//       });

//       final response = await _client.post(
//         Uri.parse('$baseUrl/conversations/$conversationId/participants'),
//         headers: _headers,
//         body: body,
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: Conversation.fromJson(data['data']),
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to add participants',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Remove a participant from a group conversation
//   /// Endpoint: DELETE /conversations/{id}/participants/{userId}
//   Future<ApiResponse<bool>> removeParticipant(
//     String conversationId,
//     String userId,
//   ) async {
//     try {
//       final response = await _client.delete(
//         Uri.parse('$baseUrl/conversations/$conversationId/participants/$userId'),
//         headers: _headers,
//       );

//       return ApiResponse(
//         success: response.statusCode == 200,
//         data: response.statusCode == 200,
//         statusCode: response.statusCode,
//       );
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Block/unblock a user
//   /// Endpoint: POST /conversations/{id}/block
//   Future<ApiResponse<bool>> blockUser(
//     String conversationId, {
//     bool block = true,
//   }) async {
//     try {
//       final body = json.encode({
//         'block': block,
//       });

//       final response = await _client.post(
//         Uri.parse('$baseUrl/conversations/$conversationId/block'),
//         headers: _headers,
//         body: body,
//       );

//       return ApiResponse(
//         success: response.statusCode == 200,
//         data: response.statusCode == 200,
//         statusCode: response.statusCode,
//       );
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   // =====================================================
//   // MESSAGE ENDPOINTS
//   // =====================================================

//   /// Get messages for a conversation
//   /// Endpoint: GET /conversations/{id}/messages
//   /// Query params: page, limit, before (timestamp), after (timestamp)
//   Future<ApiResponse<List<Message>>> getMessages(
//     String conversationId, {
//     int page = 1,
//     int limit = 50,
//     DateTime? before,
//     DateTime? after,
//   }) async {
//     try {
//       final queryParams = {
//         'page': page.toString(),
//         'limit': limit.toString(),
//         if (before != null) 'before': before.toIso8601String(),
//         if (after != null) 'after': after.toIso8601String(),
//       };

//       final uri = Uri.parse('$baseUrl/conversations/$conversationId/messages')
//           .replace(queryParameters: queryParams);

//       final response = await _client.get(uri, headers: _headers);

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         final messages = (data['data'] as List<dynamic>?)
//                 ?.map((m) => Message.fromJson(m))
//                 .toList() ??
//             [];
//         return ApiResponse(
//           success: true,
//           data: messages,
//           pagination: data['pagination'] != null
//               ? PaginationInfo.fromJson(data['pagination'])
//               : null,
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to fetch messages',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Send a message
//   /// Endpoint: POST /conversations/{id}/messages
//   Future<ApiResponse<Message>> sendMessage(
//     String conversationId, {
//     required String content,
//     MessageType type = MessageType.text,
//     String? attachmentUrl,
//     AttachmentType? attachmentType,
//     String? attachmentName,
//     int? attachmentSize,
//     String? replyToId,
//     LocationData? location,
//   }) async {
//     try {
//       final body = json.encode({
//         'content': content,
//         'type': type.name,
//         if (attachmentUrl != null) 'attachment_url': attachmentUrl,
//         if (attachmentType != null) 'attachment_type': attachmentType.name,
//         if (attachmentName != null) 'attachment_name': attachmentName,
//         if (attachmentSize != null) 'attachment_size': attachmentSize,
//         if (replyToId != null) 'reply_to_id': replyToId,
//         if (location != null) 'location': location.toJson(),
//       });

//       final response = await _client.post(
//         Uri.parse('$baseUrl/conversations/$conversationId/messages'),
//         headers: _headers,
//         body: body,
//       );

//       if (response.statusCode == 201 || response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: Message.fromJson(data['data']),
//           message: data['message'],
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to send message',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Edit a message
//   /// Endpoint: PATCH /conversations/{conversationId}/messages/{messageId}
//   Future<ApiResponse<Message>> editMessage(
//     String conversationId,
//     String messageId, {
//     required String content,
//   }) async {
//     try {
//       final body = json.encode({
//         'content': content,
//       });

//       final response = await _client.patch(
//         Uri.parse('$baseUrl/conversations/$conversationId/messages/$messageId'),
//         headers: _headers,
//         body: body,
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: Message.fromJson(data['data']),
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to edit message',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Delete a message
//   /// Endpoint: DELETE /conversations/{conversationId}/messages/{messageId}
//   Future<ApiResponse<bool>> deleteMessage(
//     String conversationId,
//     String messageId,
//   ) async {
//     try {
//       final response = await _client.delete(
//         Uri.parse('$baseUrl/conversations/$conversationId/messages/$messageId'),
//         headers: _headers,
//       );

//       return ApiResponse(
//         success: response.statusCode == 200,
//         data: response.statusCode == 200,
//         statusCode: response.statusCode,
//       );
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Mark messages as read
//   /// Endpoint: POST /conversations/{id}/read
//   Future<ApiResponse<bool>> markAsRead(
//     String conversationId, {
//     String? messageId,
//   }) async {
//     try {
//       final body = json.encode({
//         if (messageId != null) 'message_id': messageId,
//       });

//       final response = await _client.post(
//         Uri.parse('$baseUrl/conversations/$conversationId/read'),
//         headers: _headers,
//         body: body,
//       );

//       return ApiResponse(
//         success: response.statusCode == 200,
//         data: response.statusCode == 200,
//         statusCode: response.statusCode,
//       );
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// React to a message
//   /// Endpoint: POST /conversations/{conversationId}/messages/{messageId}/reactions
//   Future<ApiResponse<Message>> addReaction(
//     String conversationId,
//     String messageId,
//     String reaction,
//   ) async {
//     try {
//       final body = json.encode({
//         'reaction': reaction,
//       });

//       final response = await _client.post(
//         Uri.parse(
//             '$baseUrl/conversations/$conversationId/messages/$messageId/reactions'),
//         headers: _headers,
//         body: body,
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: Message.fromJson(data['data']),
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to add reaction',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Remove reaction from a message
//   /// Endpoint: DELETE /conversations/{conversationId}/messages/{messageId}/reactions
//   Future<ApiResponse<Message>> removeReaction(
//     String conversationId,
//     String messageId,
//     String reaction,
//   ) async {
//     try {
//       final uri = Uri.parse(
//         '$baseUrl/conversations/$conversationId/messages/$messageId/reactions',
//       ).replace(queryParameters: {'reaction': reaction});

//       final response = await _client.delete(uri, headers: _headers);

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: Message.fromJson(data['data']),
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to remove reaction',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   // =====================================================
//   // FILE UPLOAD ENDPOINTS
//   // =====================================================

//   /// Upload attachment (image, video, audio, file)
//   /// Endpoint: POST /upload
//   Future<ApiResponse<String>> uploadAttachment(File file) async {
//     try {
//       final request = http.MultipartRequest(
//         'POST',
//         Uri.parse('$baseUrl/upload'),
//       );

//       request.headers.addAll(_headers);
//       request.files.add(await http.MultipartFile.fromPath('file', file.path));

//       final streamedResponse = await request.send();
//       final response = await http.Response.fromStream(streamedResponse);

//       if (response.statusCode == 200 || response.statusCode == 201) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: data['url'],
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to upload file',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Delete an uploaded attachment
//   /// Endpoint: DELETE /upload/{filename}
//   Future<ApiResponse<bool>> deleteAttachment(String filename) async {
//     try {
//       final response = await _client.delete(
//         Uri.parse('$baseUrl/upload/$filename'),
//         headers: _headers,
//       );

//       return ApiResponse(
//         success: response.statusCode == 200,
//         data: response.statusCode == 200,
//         statusCode: response.statusCode,
//       );
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   // =====================================================
//   // ICE BREAKER ENDPOINTS
//   // =====================================================

//   /// Get ice breakers for a conversation
//   /// Endpoint: GET /conversations/{id}/ice-breakers
//   Future<ApiResponse<List<IceBreaker>>> getIceBreakers(String conversationId) async {
//     try {
//       final response = await _client.get(
//         Uri.parse('$baseUrl/conversations/$conversationId/ice-breakers'),
//         headers: _headers,
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         final iceBreakers = (data['data'] as List<dynamic>?)
//                 ?.map((ib) => IceBreaker.fromJson(ib))
//                 .toList() ??
//             [];
//         return ApiResponse(
//           success: true,
//           data: iceBreakers,
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to fetch ice breakers',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Use an ice breaker to start conversation
//   /// Endpoint: POST /conversations/{id}/ice-breakers/use
//   Future<ApiResponse<Message>> useIceBreaker(
//     String conversationId,
//     String iceBreakerId, {
//     String? quickReply,
//   }) async {
//     try {
//       final body = json.encode({
//         'ice_breaker_id': iceBreakerId,
//         if (quickReply != null) 'quick_reply': quickReply,
//       });

//       final response = await _client.post(
//         Uri.parse('$baseUrl/conversations/$conversationId/ice-breakers/use'),
//         headers: _headers,
//         body: body,
//       );

//       if (response.statusCode == 200 || response.statusCode == 201) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: Message.fromJson(data['data']),
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to use ice breaker',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   // =====================================================
//   // USER ENDPOINTS
//   // =====================================================

//   /// Get user profile
//   /// Endpoint: GET /users/{id}
//   Future<ApiResponse<User>> getUserProfile(String userId) async {
//     try {
//       final response = await _client.get(
//         Uri.parse('$baseUrl/users/$userId'),
//         headers: _headers,
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: User.fromJson(data['data']),
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to fetch user profile',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Search users
//   /// Endpoint: GET /users/search
//   Future<ApiResponse<List<User>>> searchUsers({
//     String? query,
//     List<String>? interests,
//     String? eventId,
//     int page = 1,
//     int limit = 20,
//   }) async {
//     try {
//       final queryParams = {
//         if (query != null) 'q': query,
//         if (interests != null && interests.isNotEmpty)
//           'interests': interests.join(','),
//         if (eventId != null) 'event_id': eventId,
//         'page': page.toString(),
//         'limit': limit.toString(),
//       };

//       final uri = Uri.parse('$baseUrl/users/search')
//           .replace(queryParameters: queryParams);

//       final response = await _client.get(uri, headers: _headers);

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         final users = (data['data'] as List<dynamic>?)
//                 ?.map((u) => User.fromJson(u))
//                 .toList() ??
//             [];
//         return ApiResponse(
//           success: true,
//           data: users,
//           pagination: data['pagination'] != null
//               ? PaginationInfo.fromJson(data['pagination'])
//               : null,
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to search users',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Get online users
//   /// Endpoint: GET /users/online
//   Future<ApiResponse<List<User>>> getOnlineUsers({int limit = 50}) async {
//     try {
//       final uri = Uri.parse('$baseUrl/users/online').replace(
//         queryParameters: {'limit': limit.toString()},
//       );

//       final response = await _client.get(uri, headers: _headers);

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         final users = (data['data'] as List<dynamic>?)
//                 ?.map((u) => User.fromJson(u))
//                 .toList() ??
//             [];
//         return ApiResponse(
//           success: true,
//           data: users,
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to fetch online users',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Update online status
//   /// Endpoint: POST /users/status
//   Future<ApiResponse<bool>> updateOnlineStatus(bool isOnline) async {
//     try {
//       final body = json.encode({
//         'is_online': isOnline,
//       });

//       final response = await _client.post(
//         Uri.parse('$baseUrl/users/status'),
//         headers: _headers,
//         body: body,
//       );

//       return ApiResponse(
//         success: response.statusCode == 200,
//         data: response.statusCode == 200,
//         statusCode: response.statusCode,
//       );
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   // =====================================================
//   // TYPING INDICATOR & PRESENCE
//   // =====================================================

//   /// Send typing indicator
//   /// Endpoint: POST /conversations/{id}/typing
//   Future<ApiResponse<bool>> sendTypingIndicator(
//     String conversationId, {
//     bool isTyping = true,
//   }) async {
//     try {
//       final body = json.encode({
//         'is_typing': isTyping,
//       });

//       final response = await _client.post(
//         Uri.parse('$baseUrl/conversations/$conversationId/typing'),
//         headers: _headers,
//         body: body,
//       );

//       return ApiResponse(
//         success: response.statusCode == 200,
//         data: response.statusCode == 200,
//         statusCode: response.statusCode,
//       );
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Get typing status in a conversation
//   /// Endpoint: GET /conversations/{id}/typing
//   Future<ApiResponse<Map<String, bool>>> getTypingStatus(
//     String conversationId,
//   ) async {
//     try {
//       final response = await _client.get(
//         Uri.parse('$baseUrl/conversations/$conversationId/typing'),
//         headers: _headers,
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: Map<String, bool>.from(data['data'] ?? {}),
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to get typing status',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   // =====================================================
//   // NOTIFICATION SETTINGS
//   // =====================================================

//   /// Get notification settings
//   /// Endpoint: GET /settings/notifications
//   Future<ApiResponse<NotificationSettings>> getNotificationSettings() async {
//     try {
//       final response = await _client.get(
//         Uri.parse('$baseUrl/settings/notifications'),
//         headers: _headers,
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: NotificationSettings.fromJson(data['data']),
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to fetch notification settings',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Update notification settings
//   /// Endpoint: PATCH /settings/notifications
//   Future<ApiResponse<NotificationSettings>> updateNotificationSettings(
//     NotificationSettings settings,
//   ) async {
//     try {
//       final body = json.encode(settings.toJson());

//       final response = await _client.patch(
//         Uri.parse('$baseUrl/settings/notifications'),
//         headers: _headers,
//         body: body,
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: NotificationSettings.fromJson(data['data']),
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to update notification settings',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   // =====================================================
//   // UNREAD COUNTS & STATS
//   // =====================================================

//   /// Get total unread message count
//   /// Endpoint: GET /messages/unread-count
//   Future<ApiResponse<int>> getUnreadCount() async {
//     try {
//       final response = await _client.get(
//         Uri.parse('$baseUrl/messages/unread-count'),
//         headers: _headers,
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: data['count'] ?? 0,
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to get unread count',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   /// Get chat statistics
//   /// Endpoint: GET /stats/chat
//   Future<ApiResponse<Map<String, dynamic>>> getChatStats() async {
//     try {
//       final response = await _client.get(
//         Uri.parse('$baseUrl/stats/chat'),
//         headers: _headers,
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return ApiResponse(
//           success: true,
//           data: data['data'],
//         );
//       } else {
//         return ApiResponse(
//           success: false,
//           error: 'Failed to get chat stats',
//           statusCode: response.statusCode,
//         );
//       }
//     } catch (e) {
//       return ApiResponse(
//         success: false,
//         error: e.toString(),
//       );
//     }
//   }

//   // =====================================================
//   // WEBSOCKET CONNECTION
//   // =====================================================

//   /// Create WebSocket channel for real-time messaging
//   WebSocketChannel createWebSocketChannel() {
//     final wsUri = Uri.parse(wsUrl);
//     return WebSocketChannel.connect(wsUri);
//   }

//   /// Close the client
//   void dispose() {
//     _client.close();
//   }
// }

// // ============================================================
// // SECTION 3: STATE MANAGEMENT PROVIDER
// // ============================================================

// /// Chat Provider - State management for all chat functionality
// class ChatProvider extends ChangeNotifier {
//   final ChatApiService _apiService = ChatApiService();

//   // Current user
//   User? _currentUser;
//   User? get currentUser => _currentUser;

//   // Conversations
//   List<Conversation> _conversations = [];
//   List<Conversation> get conversations => _conversations;

//   // Current active conversation
//   Conversation? _activeConversation;
//   Conversation? get activeConversation => _activeConversation;

//   // Messages for current conversation
//   List<Message> _messages = [];
//   List<Message> get messages => _messages;

//   // Typing users in current conversation
//   Map<String, bool> _typingUsers = {};
//   Map<String, bool> get typingUsers => _typingUsers;

//   // Online users
//   List<User> _onlineUsers = [];
//   List<User> get onlineUsers => _onlineUsers;

//   // Ice breakers for current conversation
//   List<IceBreaker> _iceBreakers = [];
//   List<IceBreaker> get iceBreakers => _iceBreakers;

//   // Search results
//   List<User> _searchResults = [];
//   List<User> get searchResults => _searchResults;

//   // Loading states
//   bool _isLoadingConversations = false;
//   bool get isLoadingConversations => _isLoadingConversations;

//   bool _isLoadingMessages = false;
//   bool get isLoadingMessages => _isLoadingMessages;

//   bool _isSendingMessage = false;
//   bool get isSendingMessage => _isSendingMessage;

//   bool _isSearching = false;
//   bool get isSearching => _isSearching;

//   // Pagination
//   int _conversationPage = 1;
//   int _messagePage = 1;
//   bool _hasMoreConversations = true;
//   bool _hasMoreMessages = true;
//   bool _isLoadingMore = false;

//   // Filters
//   ConversationType? _conversationFilter;
//   ConversationType? get conversationFilter => _conversationFilter;

//   bool _showPinned = false;
//   bool get showPinned => _showPinned;

//   bool _showArchived = false;
//   bool get showArchived => _showArchived;

//   // Unread count
//   int _totalUnreadCount = 0;
//   int get totalUnreadCount => _totalUnreadCount;

//   // Error state
//   String? _error;
//   String? get error => _error;

//   // WebSocket channel for real-time updates
//   WebSocketChannel? _wsChannel;
//   StreamSubscription? _wsSubscription;

//   // Image picker
//   final ImagePicker _imagePicker = ImagePicker();

//   // Timer for debouncing
//   Timer? _typingTimer;
//   bool _isTyping = false;

//   // =====================================================
//   // INITIALIZATION
//   // =====================================================

//   /// Initialize the chat provider with auth credentials
//   Future<void> initialize(String authToken, String userId) async {
//     _apiService.setCredentials(authToken, userId);
//     await loadConversations();
//     await loadOnlineUsers();
//     await loadUnreadCount();
//     _connectWebSocket();
//   }

//   /// Set current user
//   void setCurrentUser(User user) {
//     _currentUser = user;
//     notifyListeners();
//   }

//   /// Clear all data (logout)
//   Future<void> clearAll() async {
//     _currentUser = null;
//     _conversations = [];
//     _activeConversation = null;
//     _messages = [];
//     _typingUsers = {};
//     _onlineUsers = [];
//     _iceBreakers = [];
//     _searchResults = [];
//     _totalUnreadCount = 0;
//     _error = null;
//     _disconnectWebSocket();
//     _apiService.clearCredentials();
//     notifyListeners();
//   }

//   // =====================================================
//   // CONVERSATION METHODS
//   // =====================================================

//   /// Load all conversations
//   Future<void> loadConversations({bool refresh = false}) async {
//     if (refresh) {
//       _conversationPage = 1;
//       _hasMoreConversations = true;
//     }

//     if (!_hasMoreConversations && !refresh) return;
//     _isLoadingConversations = true;
//     _error = null;
//     notifyListeners();

//     try {
//       final response = await _apiService.getConversations(
//         page: _conversationPage,
//         type: _conversationFilter,
//         isPinned: _showPinned ? true : null,
//         isArchived: _showArchived ? true : null,
//       );

//       if (response.success && response.data != null) {
//         if (refresh || _conversationPage == 1) {
//           _conversations = response.data!;
//         } else {
//           _conversations.addAll(response.data!);
//         }
//         _hasMoreConversations = response.pagination?.hasNextPage ?? false;
//         _conversationPage++;
//       } else {
//         _error = response.error;
//       }
//     } catch (e) {
//       _error = e.toString();
//     }

//     _isLoadingConversations = false;
//     notifyListeners();
//   }

//   /// Load more conversations (pagination)
//   Future<void> loadMoreConversations() async {
//     if (_isLoadingMore || !_hasMoreConversations) return;
//     _isLoadingMore = true;
//     notifyListeners();

//     await loadConversations();

//     _isLoadingMore = false;
//     notifyListeners();
//   }

//   /// Set conversation filter
//   void setConversationFilter(ConversationType? type) {
//     _conversationFilter = type;
//     loadConversations(refresh: true);
//   }

//   /// Toggle pinned conversations
//   void toggleShowPinned() {
//     _showPinned = !_showPinned;
//     loadConversations(refresh: true);
//   }

//   /// Toggle archived conversations
//   void toggleShowArchived() {
//     _showArchived = !_showArchived;
//     loadConversations(refresh: true);
//   }

//   /// Start a private chat with a user
//   Future<Conversation?> startPrivateChat(String userId) async {
//     try {
//       final response = await _apiService.startPrivateChat(userId);
//       if (response.success && response.data != null) {
//         // Add to conversations if not exists
//         final existingIndex =
//             _conversations.indexWhere((c) => c.id == response.data!.id);
//         if (existingIndex >= 0) {
//           _conversations[existingIndex] = response.data!;
//         } else {
//           _conversations.insert(0, response.data!);
//         }
//         notifyListeners();
//         return response.data;
//       } else {
//         _error = response.error;
//         notifyListeners();
//         return null;
//       }
//     } catch (e) {
//       _error = e.toString();
//       notifyListeners();
//       return null;
//     }
//   }

//   /// Create a new group conversation
//   Future<Conversation?> createGroupConversation({
//     required String name,
//     required List<String> participantIds,
//     String? eventId,
//     bool hasIceBreakers = false,
//   }) async {
//     try {
//       final response = await _apiService.createConversation(
//         name: name,
//         type: ConversationType.group,
//         participantIds: participantIds,
//         eventId: eventId,
//         hasIceBreakers: hasIceBreakers,
//       );

//       if (response.success && response.data != null) {
//         _conversations.insert(0, response.data!);
//         notifyListeners();
//         return response.data;
//       } else {
//         _error = response.error;
//         notifyListeners();
//         return null;
//       }
//     } catch (e) {
//       _error = e.toString();
//       notifyListeners();
//       return null;
//     }
//   }

//   /// Pin/unpin a conversation
//   Future<void> togglePinConversation(String conversationId) async {
//     final index = _conversations.indexWhere((c) => c.id == conversationId);
//     if (index < 0) return;

//     final conversation = _conversations[index];
//     final newPinned = !conversation.isPinned;

//     // Optimistic update
//     _conversations[index] = conversation.copyWith(isPinned: newPinned);
//     notifyListeners();

//     try {
//       final response = await _apiService.updateConversation(
//         conversationId,
//         isPinned: newPinned,
//       );

//       if (!response.success) {
//         // Revert on failure
//         _conversations[index] = conversation;
//         _error = response.error;
//         notifyListeners();
//       }
//     } catch (e) {
//       _conversations[index] = conversation;
//       _error = e.toString();
//       notifyListeners();
//     }
//   }

//   /// Mute/unmute a conversation
//   Future<void> toggleMuteConversation(String conversationId) async {
//     final index = _conversations.indexWhere((c) => c.id == conversationId);
//     if (index < 0) return;

//     final conversation = _conversations[index];
//     final newMuted = !conversation.isMuted;

//     // Optimistic update
//     _conversations[index] = conversation.copyWith(isMuted: newMuted);
//     notifyListeners();

//     try {
//       final response = await _apiService.updateConversation(
//         conversationId,
//         isMuted: newMuted,
//       );

//       if (!response.success) {
//         _conversations[index] = conversation;
//         _error = response.error;
//         notifyListeners();
//       }
//     } catch (e) {
//       _conversations[index] = conversation;
//       _error = e.toString();
//       notifyListeners();
//     }
//   }

//   /// Archive/unarchive a conversation
//   Future<void> toggleArchiveConversation(String conversationId) async {
//     final index = _conversations.indexWhere((c) => c.id == conversationId);
//     if (index < 0) return;

//     final conversation = _conversations[index];
//     final newArchived = !conversation.isArchived;

//     // Optimistic update
//     _conversations[index] = conversation.copyWith(isArchived: newArchived);
//     notifyListeners();

//     try {
//       final response = await _apiService.updateConversation(
//         conversationId,
//         isArchived: newArchived,
//       );

//       if (!response.success) {
//         _conversations[index] = conversation;
//         _error = response.error;
//         notifyListeners();
//       }
//     } catch (e) {
//       _conversations[index] = conversation;
//       _error = e.toString();
//       notifyListeners();
//     }
//   }

//   /// Star/unstar a conversation
//   Future<void> toggleStarConversation(String conversationId) async {
//     final index = _conversations.indexWhere((c) => c.id == conversationId);
//     if (index < 0) return;

//     final conversation = _conversations[index];
//     final newStarred = !conversation.isStarred;

//     // Optimistic update
//     _conversations[index] = conversation.copyWith(isStarred: newStarred);
//     notifyListeners();

//     try {
//       final response = await _apiService.updateConversation(
//         conversationId,
//         isStarred: newStarred,
//       );

//       if (!response.success) {
//         _conversations[index] = conversation;
//         _error = response.error;
//         notifyListeners();
//       }
//     } catch (e) {
//       _conversations[index] = conversation;
//       _error = e.toString();
//       notifyListeners();
//     }
//   }

//   /// Delete a conversation
//   Future<void> deleteConversation(String conversationId) async {
//     final index = _conversations.indexWhere((c) => c.id == conversationId);
//     if (index < 0) return;

//     final conversation = _conversations[index];

//     // Optimistic update
//     _conversations.removeAt(index);
//     if (_activeConversation?.id == conversationId) {
//       _activeConversation = null;
//       _messages = [];
//     }
//     notifyListeners();

//     try {
//       final response = await _apiService.deleteConversation(conversationId);
//       if (!response.success) {
//         // Revert on failure
//         _conversations.insert(index, conversation);
//         _error = response.error;
//         notifyListeners();
//       }
//     } catch (e) {
//       _conversations.insert(index, conversation);
//       _error = e.toString();
//       notifyListeners();
//     }
//   }

//   /// Leave a group conversation
//   Future<void> leaveConversation(String conversationId) async {
//     await deleteConversation(conversationId);
//     try {
//       await _apiService.leaveConversation(conversationId);
//     } catch (_) {}
//   }

//   /// Block/unblock a user in conversation
//   Future<void> toggleBlockUser(String conversationId) async {
//     final index = _conversations.indexWhere((c) => c.id == conversationId);
//     if (index < 0) return;

//     final conversation = _conversations[index];
//     final newBlocked = !conversation.isBlocked;

//     _conversations[index] = conversation.copyWith(isBlocked: newBlocked);
//     notifyListeners();

//     try {
//       await _apiService.blockUser(conversationId, block: newBlocked);
//     } catch (e) {
//       _conversations[index] = conversation;
//       _error = e.toString();
//       notifyListeners();
//     }
//   }

//   /// Add participants to a group
//   Future<void> addParticipants(
//     String conversationId,
//     List<String> userIds,
//   ) async {
//     try {
//       final response = await _apiService.addParticipants(
//         conversationId,
//         userIds,
//       );
//       if (response.success && response.data != null) {
//         final index =
//             _conversations.indexWhere((c) => c.id == conversationId);
//         if (index >= 0) {
//           _conversations[index] = response.data!;
//           if (_activeConversation?.id == conversationId) {
//             _activeConversation = response.data;
//           }
//           notifyListeners();
//         }
//       }
//     } catch (e) {
//       _error = e.toString();
//       notifyListeners();
//     }
//   }

//   /// Remove participant from group
//   Future<void> removeParticipant(
//     String conversationId,
//     String userId,
//   ) async {
//     try {
//       await _apiService.removeParticipant(conversationId, userId);
//       // Refresh conversation
//       final response = await _apiService.getConversation(conversationId);
//       if (response.success && response.data != null) {
//         final index =
//             _conversations.indexWhere((c) => c.id == conversationId);
//         if (index >= 0) {
//           _conversations[index] = response.data!;
//           if (_activeConversation?.id == conversationId) {
//             _activeConversation = response.data;
//           }
//           notifyListeners();
//         }
//       }
//     } catch (e) {
//       _error = e.toString();
//       notifyListeners();
//     }
//   }

//   // =====================================================
//   // MESSAGE METHODS
//   // =====================================================

//   /// Set active conversation and load messages
//   Future<void> setActiveConversation(Conversation conversation) async {
//     _activeConversation = conversation;
//     _messagePage = 1;
//     _hasMoreMessages = true;
//     _messages = [];
//     _iceBreakers = [];
//     _typingUsers = {};
//     notifyListeners();

//     await loadMessages();
//     await loadIceBreakers();
//     await markConversationAsRead(conversation.id);
//   }

//   /// Load messages for active conversation
//   Future<void> loadMessages({bool refresh = false}) async {
//     if (_activeConversation == null) return;
//     if (refresh) {
//       _messagePage = 1;
//       _hasMoreMessages = true;
//     }

//     if (!_hasMoreMessages && !refresh) return;
//     _isLoadingMessages = true;
//     _error = null;
//     notifyListeners();

//     try {
//       final response = await _apiService.getMessages(
//         _activeConversation!.id,
//         page: _messagePage,
//       );

//       if (response.success && response.data != null) {
//         if (refresh || _messagePage == 1) {
//           _messages = response.data!;
//         } else {
//           _messages = [...response.data!, ..._messages];
//         }
//         _hasMoreMessages = response.pagination?.hasNextPage ?? false;
//         _messagePage++;
//       } else {
//         _error = response.error;
//       }
//     } catch (e) {
//       _error = e.toString();
//     }

//     _isLoadingMessages = false;
//     notifyListeners();
//   }

//   /// Load more messages (pagination)
//   Future<void> loadMoreMessages() async {
//     if (_isLoadingMore || !_hasMoreMessages) return;
//     _isLoadingMore = true;
//     notifyListeners();

//     await loadMessages();

//     _isLoadingMore = false;
//     notifyListeners();
//   }

//   /// Send a text message
//   Future<Message?> sendTextMessage(String content, {String? replyToId}) async {
//     if (_activeConversation == null || content.trim().isEmpty) return null;

//     _isSendingMessage = true;
//     _stopTyping();
//     notifyListeners();

//     // Create temporary message
//     final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
//     final tempMessage = Message(
//       id: tempId,
//       conversationId: _activeConversation!.id,
//       senderId: _currentUser?.id ?? '',
//       content: content,
//       type: MessageType.text,
//       status: MessageStatus.sending,
//       createdAt: DateTime.now(),
//       updatedAt: DateTime.now(),
//       readAt: DateTime.now(),
//       replyTo: replyToId != null
//           ? _messages.firstWhere(
//               (m) => m.id == replyToId,
//               orElse: () => Message(
//                 id: '',
//                 conversationId: '',
//                 senderId: '',
//                 content: '',
//                 createdAt: DateTime.now(),
//                 updatedAt: DateTime.now(),
//                 readAt: DateTime.now(),
//               ),
//             )
//           : null,
//     );

//     // Add to messages optimistically
//     _messages.add(tempMessage);
//     notifyListeners();

//     try {
//       final response = await _apiService.sendMessage(
//         _activeConversation!.id,
//         content: content,
//         type: MessageType.text,
//         replyToId: replyToId,
//       );

//       if (response.success && response.data != null) {
//         // Replace temp message with real one
//         final index = _messages.indexWhere((m) => m.id == tempId);
//         if (index >= 0) {
//           _messages[index] = response.data!;
//         }
//         // Update last message in conversation
//         _updateLastMessage(_activeConversation!.id, response.data!);
//       } else {
//         // Mark as failed
//         final index = _messages.indexWhere((m) => m.id == tempId);
//         if (index >= 0) {
//           _messages[index] = tempMessage.copyWith(status: MessageStatus.failed);
//         }
//         _error = response.error;
//       }

//       _isSendingMessage = false;
//       notifyListeners();
//       return response.data;
//     } catch (e) {
//       final index = _messages.indexWhere((m) => m.id == tempId);
//       if (index >= 0) {
//         _messages[index] = tempMessage.copyWith(status: MessageStatus.failed);
//       }
//       _error = e.toString();
//       _isSendingMessage = false;
//       notifyListeners();
//       return null;
//     }
//   }

//   /// Send an image message
//   Future<Message?> sendImageMessage(File imageFile, {String? caption}) async {
//     if (_activeConversation == null) return null;

//     _isSendingMessage = true;
//     _stopTyping();
//     notifyListeners();

//     // Create temp message
//     final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
//     final tempMessage = Message(
//       id: tempId,
//       conversationId: _activeConversation!.id,
//       senderId: _currentUser?.id ?? '',
//       content: caption ?? '',
//       type: MessageType.image,
//       status: MessageStatus.sending,
//       createdAt: DateTime.now(),
//       updatedAt: DateTime.now(),
//       readAt: DateTime.now(),
//     );

//     _messages.add(tempMessage);
//     notifyListeners();

//     try {
//       // Upload image first
//       final uploadResponse = await _apiService.uploadAttachment(imageFile);
//       if (!uploadResponse.success || uploadResponse.data == null) {
//         final index = _messages.indexWhere((m) => m.id == tempId);
//         if (index >= 0) {
//           _messages[index] = tempMessage.copyWith(status: MessageStatus.failed);
//         }
//         _error = uploadResponse.error;
//         _isSendingMessage = false;
//         notifyListeners();
//         return null;
//       }

//       // Send message with attachment
//       final response = await _apiService.sendMessage(
//         _activeConversation!.id,
//         content: caption ?? '',
//         type: MessageType.image,
//         attachmentUrl: uploadResponse.data,
//         attachmentType: AttachmentType.image,
//         attachmentName: imageFile.path.split('/').last,
//       );

//       if (response.success && response.data != null) {
//         final index = _messages.indexWhere((m) => m.id == tempId);
//         if (index >= 0) {
//           _messages[index] = response.data!;
//         }
//         _updateLastMessage(_activeConversation!.id, response.data!);
//       } else {
//         final index = _messages.indexWhere((m) => m.id == tempId);
//         if (index >= 0) {
//           _messages[index] = tempMessage.copyWith(status: MessageStatus.failed);
//         }
//         _error = response.error;
//       }

//       _isSendingMessage = false;
//       notifyListeners();
//       return response.data;
//     } catch (e) {
//       final index = _messages.indexWhere((m) => m.id == tempId);
//       if (index >= 0) {
//         _messages[index] = tempMessage.copyWith(status: MessageStatus.failed);
//       }
//       _error = e.toString();
//       _isSendingMessage = false;
//       notifyListeners();
//       return null;
//     }
//   }

//   /// Send a file message
//   Future<Message?> sendFileMessage(File file) async {
//     if (_activeConversation == null) return null;

//     _isSendingMessage = true;
//     _stopTyping();
//     notifyListeners();

//     final tempId = 'temp_${DateTime.now().millisecondsSinceEpoch}';
//     final tempMessage = Message(
//       id: tempId,
//       conversationId: _activeConversation!.id,
//       senderId: _currentUser?.id ?? '',
//       content: file.path.split('/').last,
//       type: MessageType.file,
//       status: MessageStatus.sending,
//       createdAt: DateTime.now(),
//       updatedAt: DateTime.now(),
//       readAt: DateTime.now(),
//     );

//     _messages.add(tempMessage);
//     notifyListeners();

//     try {
//       final uploadResponse = await _apiService.uploadAttachment(file);
//       if (!uploadResponse.success || uploadResponse.data == null) {
//         final index = _messages.indexWhere((m) => m.id == tempId);
//         if (index >= 0) {
//           _messages[index] = tempMessage.copyWith(status: MessageStatus.failed);
//         }
//         _error = uploadResponse.error;
//         _isSendingMessage = false;
//         notifyListeners();
//         return null;
//       }

//       final response = await _apiService.sendMessage(
//         _activeConversation!.id,
//         content: file.path.split('/').last,
//         type: MessageType.file,
//         attachmentUrl: uploadResponse.data,
//         attachmentType: AttachmentType.file,
//         attachmentName: file.path.split('/').last,
//         attachmentSize: await file.length(),
//       );

//       if (response.success && response.data != null) {
//         final index = _messages.indexWhere((m) => m.id == tempId);
//         if (index >= 0) {
//           _messages[index] = response.data!;
//         }
//         _updateLastMessage(_activeConversation!.id, response.data!);
//       } else {
//         final index = _messages.indexWhere((m) => m.id == tempId);
//         if (index >= 0) {
//           _messages[index] = tempMessage.copyWith(status: MessageStatus.failed);
//         }
//         _error = response.error;
//       }

//       _isSendingMessage = false;
//       notifyListeners();
//       return response.data;
//     } catch (e) {
//       final index = _messages.indexWhere((m) => m.id == tempId);
//       if (index >= 0) {
//         _messages[index] = tempMessage.copyWith(status: MessageStatus.failed);
//       }
//       _error = e.toString();
//       _isSendingMessage = false;
//       notifyListeners();
//       return null;
//     }
//   }

//   /// Send a location message
//   Future<Message?> sendLocationMessage(LocationData location) async {
//     if (_activeConversation == null) return null;

//     _isSendingMessage = true;
//     notifyListeners();

//     try {
//       final response = await _apiService.sendMessage(
//         _activeConversation!.id,
//         content: location.address ?? 'Location',
//         type: MessageType.location,
//         location: location,
//       );

//       if (response.success && response.data != null) {
//         _messages.add(response.data!);
//         _updateLastMessage(_activeConversation!.id, response.data!);
//       } else {
//         _error = response.error;
//       }

//       _isSendingMessage = false;
//       notifyListeners();
//       return response.data;
//     } catch (e) {
//       _error = e.toString();
//       _isSendingMessage = false;
//       notifyListeners();
//       return null;
//     }
//   }

//   /// Send ice breaker message
//   Future<Message?> sendIceBreakerMessage(
//     String iceBreakerId, {
//     String? quickReply,
//   }) async {
//     if (_activeConversation == null) return null;

//     _isSendingMessage = true;
//     notifyListeners();

//     try {
//       final response = await _apiService.useIceBreaker(
//         _activeConversation!.id,
//         iceBreakerId,
//         quickReply: quickReply,
//       );

//       if (response.success && response.data != null) {
//         _messages.add(response.data!);
//         _updateLastMessage(_activeConversation!.id, response.data!);
//         // Remove used ice breaker
//         _iceBreakers.removeWhere((ib) => ib.id == iceBreakerId);
//       } else {
//         _error = response.error;
//       }

//       _isSendingMessage = false;
//       notifyListeners();
//       return response.data;
//     } catch (e) {
//       _error = e.toString();
//       _isSendingMessage = false;
//       notifyListeners();
//       return null;
//     }
//   }

//   /// Edit a message
//   Future<void> editMessage(String messageId, String newContent) async {
//     if (_activeConversation == null) return;

//     final index = _messages.indexWhere((m) => m.id == messageId);
//     if (index < 0) return;

//     final oldMessage = _messages[index];

//     // Optimistic update
//     _messages[index] = oldMessage.copyWith(
//       content: newContent,
//       isEdited: true,
//       updatedAt: DateTime.now(),
//     );
//     notifyListeners();

//     try {
//       final response = await _apiService.editMessage(
//         _activeConversation!.id,
//         messageId,
//         content: newContent,
//       );

//       if (response.success && response.data != null) {
//         _messages[index] = response.data!;
//       } else {
//         _messages[index] = oldMessage;
//         _error = response.error;
//       }
//     } catch (e) {
//       _messages[index] = oldMessage;
//       _error = e.toString();
//     }
//     notifyListeners();
//   }

//   /// Delete a message
//   Future<void> deleteMessage(String messageId) async {
//     if (_activeConversation == null) return;

//     final index = _messages.indexWhere((m) => m.id == messageId);
//     if (index < 0) return;

//     final oldMessage = _messages[index];

//     // Optimistic update
//     _messages[index] = oldMessage.copyWith(isDeleted: true, content: '');
//     notifyListeners();

//     try {
//       final response = await _apiService.deleteMessage(
//         _activeConversation!.id,
//         messageId,
//       );

//       if (!response.success) {
//         _messages[index] = oldMessage;
//         _error = response.error;
//       }
//     } catch (e) {
//       _messages[index] = oldMessage;
//       _error = e.toString();
//     }
//     notifyListeners();
//   }

//   /// Retry sending a failed message
//   Future<void> retryMessage(String messageId) async {
//     final index = _messages.indexWhere((m) => m.id == messageId);
//     if (index < 0) return;

//     final message = _messages[index];
//     if (message.status != MessageStatus.failed) return;

//     // Remove failed message and resend
//     _messages.removeAt(index);
//     notifyListeners();

//     if (message.type == MessageType.text) {
//       await sendTextMessage(message.content);
//     } else if (message.attachmentUrl != null) {
//       // Handle retry for attachments
//     }
//   }

//   /// Add reaction to message
//   Future<void> addReaction(String messageId, String reaction) async {
//     if (_activeConversation == null) return;

//     final index = _messages.indexWhere((m) => m.id == messageId);
//     if (index < 0) return;

//     final message = _messages[index];
//     if (message.reactions.contains(reaction)) return;

//     // Optimistic update
//     _messages[index] = message.copyWith(
//       reactions: [...message.reactions, reaction],
//     );
//     notifyListeners();

//     try {
//       final response = await _apiService.addReaction(
//         _activeConversation!.id,
//         messageId,
//         reaction,
//       );

//       if (response.success && response.data != null) {
//         _messages[index] = response.data!;
//       } else {
//         _messages[index] = message;
//         _error = response.error;
//       }
//     } catch (e) {
//       _messages[index] = message;
//       _error = e.toString();
//     }
//     notifyListeners();
//   }

//   /// Remove reaction from message
//   Future<void> removeReaction(String messageId, String reaction) async {
//     if (_activeConversation == null) return;

//     final index = _messages.indexWhere((m) => m.id == messageId);
//     if (index < 0) return;

//     final message = _messages[index];
//     if (!message.reactions.contains(reaction)) return;

//     // Optimistic update
//     _messages[index] = message.copyWith(
//       reactions: message.reactions.where((r) => r != reaction).toList(),
//     );
//     notifyListeners();

//     try {
//       final response = await _apiService.removeReaction(
//         _activeConversation!.id,
//         messageId,
//         reaction,
//       );

//       if (response.success && response.data != null) {
//         _messages[index] = response.data!;
//       } else {
//         _messages[index] = message;
//         _error = response.error;
//       }
//     } catch (e) {
//       _messages[index] = message;
//       _error = e.toString();
//     }
//     notifyListeners();
//   }

//   /// Mark conversation as read
//   Future<void> markConversationAsRead(String conversationId) async {
//     try {
//       await _apiService.markAsRead(conversationId);
//       // Update local state
//       final index = _conversations.indexWhere((c) => c.id == conversationId);
//       if (index >= 0) {
//         _conversations[index] = _conversations[index].copyWith(unreadCount: 0);
//       }
//       await loadUnreadCount();
//       notifyListeners();
//     } catch (e) {
//       _error = e.toString();
//     }
//   }

//   // =====================================================
//   // TYPING INDICATOR
//   // =====================================================

//   /// Start typing
//   void startTyping() {
//     if (_activeConversation == null || _isTyping) return;
//     _isTyping = true;
//     _sendTypingStatus(true);

//     _typingTimer?.cancel();
//     _typingTimer = Timer(const Duration(seconds: 3), () {
//       _stopTyping();
//     });
//   }

//   /// Stop typing
//   void _stopTyping() {
//     if (!_isTyping) return;
//     _isTyping = false;
//     _typingTimer?.cancel();
//     _sendTypingStatus(false);
//   }

//   /// Send typing status to server
//   void _sendTypingStatus(bool isTyping) {
//     if (_activeConversation == null) return;
//     _apiService.sendTypingIndicator(_activeConversation!.id, isTyping: isTyping);
//   }

//   /// Update typing users (from WebSocket)
//   void updateTypingUsers(String userId, bool isTyping) {
//     if (isTyping) {
//       _typingUsers[userId] = true;
//     } else {
//       _typingUsers.remove(userId);
//     }
//     notifyListeners();
//   }

//   // =====================================================
//   // ICE BREAKERS
//   // =====================================================

//   /// Load ice breakers for current conversation
//   Future<void> loadIceBreakers() async {
//     if (_activeConversation == null) return;

//     try {
//       final response = await _apiService.getIceBreakers(_activeConversation!.id);
//       if (response.success && response.data != null) {
//         _iceBreakers = response.data!;
//         notifyListeners();
//       }
//     } catch (e) {
//       _error = e.toString();
//     }
//   }

//   // =====================================================
//   // USER & SEARCH
//   // =====================================================

//   /// Load online users
//   Future<void> loadOnlineUsers() async {
//     try {
//       final response = await _apiService.getOnlineUsers();
//       if (response.success && response.data != null) {
//         _onlineUsers = response.data!;
//         notifyListeners();
//       }
//     } catch (e) {
//       _error = e.toString();
//     }
//   }

//   /// Search users
//   Future<void> searchUsers(String query) async {
//     if (query.isEmpty) {
//       _searchResults = [];
//       notifyListeners();
//       return;
//     }

//     _isSearching = true;
//     notifyListeners();

//     try {
//       final response = await _apiService.searchUsers(query: query);
//       if (response.success && response.data != null) {
//         _searchResults = response.data!;
//       } else {
//         _error = response.error;
//       }
//     } catch (e) {
//       _error = e.toString();
//     }

//     _isSearching = false;
//     notifyListeners();
//   }

//   /// Clear search results
//   void clearSearchResults() {
//     _searchResults = [];
//     notifyListeners();
//   }

//   /// Get user profile
//   Future<User?> getUserProfile(String userId) async {
//     try {
//       final response = await _apiService.getUserProfile(userId);
//       return response.data;
//     } catch (e) {
//       _error = e.toString();
//       return null;
//     }
//   }

//   // =====================================================
//   // UNREAD COUNT
//   // =====================================================

//   /// Load total unread count
//   Future<void> loadUnreadCount() async {
//     try {
//       final response = await _apiService.getUnreadCount();
//       if (response.success && response.data != null) {
//         _totalUnreadCount = response.data!;
//         notifyListeners();
//       }
//     } catch (e) {
//       _error = e.toString();
//     }
//   }

//   // =====================================================
//   // IMAGE PICKING
//   // =====================================================

//   /// Pick image from gallery
//   Future<File?> pickImageFromGallery() async {
//     try {
//       final XFile? image = await _imagePicker.pickImage(
//         source: ImageSource.gallery,
//         imageQuality: 85,
//         maxWidth: 1920,
//         maxHeight: 1920,
//       );
//       if (image != null) {
//         return File(image.path);
//       }
//       return null;
//     } catch (e) {
//       _error = e.toString();
//       return null;
//     }
//   }

//   /// Pick image from camera
//   Future<File?> pickImageFromCamera() async {
//     try {
//       final XFile? image = await _imagePicker.pickImage(
//         source: ImageSource.camera,
//         imageQuality: 85,
//         maxWidth: 1920,
//         maxHeight: 1920,
//       );
//       if (image != null) {
//         return File(image.path);
//       }
//       return null;
//     } catch (e) {
//       _error = e.toString();
//       return null;
//     }
//   }

//   /// Pick video from gallery
//   Future<File?> pickVideoFromGallery() async {
//     try {
//       final XFile? video = await _imagePicker.pickVideo(
//         source: ImageSource.gallery,
//         maxDuration: const Duration(minutes: 5),
//       );
//       if (video != null) {
//         return File(video.path);
//       }
//       return null;
//     } catch (e) {
//       _error = e.toString();
//       return null;
//     }
//   }

//   /// Pick video from camera
//   Future<File?> pickVideoFromCamera() async {
//     try {
//       final XFile? video = await _imagePicker.pickVideo(
//         source: ImageSource.camera,
//         maxDuration: const Duration(minutes: 5),
//       );
//       if (video != null) {
//         return File(video.path);
//       }
//       return null;
//     } catch (e) {
//       _error = e.toString();
//       return null;
//     }
//   }

//   // =====================================================
//   // WEBSOCKET
//   // =====================================================

//   /// Connect to WebSocket for real-time updates
//   void _connectWebSocket() {
//     try {
//       _wsChannel = _apiService.createWebSocketChannel();

//       _wsSubscription = _wsChannel?.stream.listen(
//         (data) {
//           _handleWebSocketMessage(data);
//         },
//         onError: (error) {
//           _error = error.toString();
//           notifyListeners();
//           // Reconnect after delay
//           Future.delayed(const Duration(seconds: 5), () {
//             _connectWebSocket();
//           });
//         },
//         onDone: () {
//           // Reconnect after delay
//           Future.delayed(const Duration(seconds: 5), () {
//             _connectWebSocket();
//           });
//         },
//       );

//       // Send authentication
//       if (_authToken != null) {
//         _wsChannel?.sink.add(json.encode({
//           'type': 'auth',
//           'token': _authToken,
//         }));
//       }
//     } catch (e) {
//       _error = e.toString();
//     }
//   }

//   /// Disconnect WebSocket
//   void _disconnectWebSocket() {
//     _wsSubscription?.cancel();
//     _wsChannel?.sink.close();
//     _wsChannel = null;
//   }

//   /// Handle incoming WebSocket messages
//   void _handleWebSocketMessage(dynamic data) {
//     try {
//       final message = json.decode(data);

//       switch (message['type']) {
//         case 'new_message':
//           _handleNewMessage(message['data']);
//           break;
//         case 'message_updated':
//           _handleMessageUpdated(message['data']);
//           break;
//         case 'message_deleted':
//           _handleMessageDeleted(message['data']);
//           break;
//         case 'typing':
//           final userId = message['user_id'] as String;
//           final isTyping = message['is_typing'] as bool;
//           updateTypingUsers(userId, isTyping);
//           break;
//         case 'user_online':
//           _handleUserOnline(message['user_id'] as String);
//           break;
//         case 'user_offline':
//           _handleUserOffline(message['user_id'] as String);
//           break;
//         case 'read_receipt':
//           _handleReadReceipt(message['conversation_id'], message['message_id']);
//           break;
//         case 'reaction':
//           _handleReaction(message['conversation_id'], message['data']);
//           break;
//       }
//     } catch (e) {
//       _error = e.toString();
//     }
//   }

//   void _handleNewMessage(dynamic data) {
//     final newMessage = Message.fromJson(data);
//     if (_activeConversation?.id == newMessage.conversationId) {
//       _messages.add(newMessage);
//       notifyListeners();
//       // Mark as read
//       markConversationAsRead(newMessage.conversationId);
//     }
//     // Update conversation list
//     _updateLastMessage(newMessage.conversationId, newMessage);
//   }

//   void _handleMessageUpdated(dynamic data) {
//     final updatedMessage = Message.fromJson(data);
//     if (_activeConversation?.id == updatedMessage.conversationId) {
//       final index = _messages.indexWhere((m) => m.id == updatedMessage.id);
//       if (index >= 0) {
//         _messages[index] = updatedMessage;
//         notifyListeners();
//       }
//     }
//   }

//   void _handleMessageDeleted(dynamic data) {
//     final messageId = data['message_id'] as String;
//     final conversationId = data['conversation_id'] as String;
//     if (_activeConversation?.id == conversationId) {
//       final index = _messages.indexWhere((m) => m.id == messageId);
//       if (index >= 0) {
//         _messages[index] = _messages[index].copyWith(
//           isDeleted: true,
//           content: '',
//         );
//         notifyListeners();
//       }
//     }
//   }

//   void _handleUserOnline(String userId) {
//     final index = _onlineUsers.indexWhere((u) => u.id == userId);
//     if (index >= 0) {
//       _onlineUsers[index] = _onlineUsers[index].copyWith(isOnline: true);
//     }
//     notifyListeners();
//   }

//   void _handleUserOffline(String userId) {
//     final index = _onlineUsers.indexWhere((u) => u.id == userId);
//     if (index >= 0) {
//       _onlineUsers[index] = _onlineUsers[index].copyWith(
//         isOnline: false,
//         lastSeen: DateTime.now(),
//       );
//     }
//     notifyListeners();
//   }

//   void _handleReadReceipt(String conversationId, String messageId) {
//     if (_activeConversation?.id == conversationId) {
//       final index = _messages.indexWhere((m) => m.id == messageId);
//       if (index >= 0) {
//         _messages[index] = _messages[index].copyWith(
//           isRead: true,
//           readAt: DateTime.now(),
//           status: MessageStatus.read,
//         );
//         notifyListeners();
//       }
//     }
//   }

//   void _handleReaction(String conversationId, dynamic data) async {
//     if (_activeConversation?.id == conversationId) {
//       await loadMessages(refresh: true);
//     }
//   }

//   void _updateLastMessage(String conversationId, Message message) {
//     final index = _conversations.indexWhere((c) => c.id == conversationId);
//     if (index >= 0) {
//       _conversations[index] = _conversations[index].copyWith(
//         lastMessage: message,
//         lastActivityAt: message.createdAt,
//       );
//       // Move to top if not pinned
//       if (!_conversations[index].isPinned) {
//         final conversation = _conversations.removeAt(index);
//         _conversations.insert(0, conversation);
//       }
//       notifyListeners();
//     }
//   }

//   // =====================================================
//   // UTILITY METHODS
//   // =====================================================

//   /// Clear error
//   void clearError() {
//     _error = null;
//     notifyListeners();
//   }

//   /// Refresh all data
//   Future<void> refreshAll() async {
//     await loadConversations(refresh: true);
//     if (_activeConversation != null) {
//       await loadMessages(refresh: true);
//     }
//     await loadOnlineUsers();
//     await loadUnreadCount();
//   }

//   @override
//   void dispose() {
//     _typingTimer?.cancel();
//     _disconnectWebSocket();
//     _apiService.dispose();
//     super.dispose();
//   }
// }

// // ============================================================
// // SECTION 4: UI SCREENS & WIDGETS
// // ============================================================

// // ============================================================
// // MAIN CHATROOM PAGE
// // ============================================================

// /// Main Chatroom Page - The primary chat interface
// class ChatroomPage extends StatefulWidget {
//   final String? initialConversationId;

//   const ChatroomPage({super.key, this.initialConversationId});

//   @override
//   State<ChatroomPage> createState() => _ChatroomPageState();
// }

// class _ChatroomPageState extends State<ChatroomPage>
//     with SingleTickerProviderStateMixin {
//   late TabController _tabController;
//   final TextEditingController _searchController = TextEditingController();

//   @override
//   void initState() {
//     super.initState();
//     _tabController = TabController(length: 3, vsync: this);
//   }

//   @override
//   void dispose() {
//     _tabController.dispose();
//     _searchController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: _buildAppBar(context),
//       body: Column(
//         children: [
//           _buildSearchBar(context),
//           _buildTabBar(context),
//           Expanded(
//             child: TabBarView(
//               controller: _tabController,
//               children: [
//                 _buildConversationsList(context),
//                 _buildOnlineUsersList(context),
//                 _buildArchivedList(context),
//               ],
//             ),
//           ),
//         ],
//       ),
//       floatingActionButton: _buildFAB(context),
//     );
//   }

//   PreferredSizeWidget _buildAppBar(BuildContext context) {
//     return AppBar(
//       title: const Text('Beat Flirt'),
//       backgroundColor: Theme.of(context).primaryColor,
//       foregroundColor: Colors.white,
//       actions: [
//         IconButton(
//           icon: const Icon(Icons.settings),
//           onPressed: () => _showSettingsSheet(context),
//         ),
//         IconButton(
//           icon: const Icon(Icons.notifications),
//           onPressed: () => _showNotificationsSheet(context),
//         ),
//       ],
//     );
//   }

//   Widget _buildSearchBar(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.all(16.0),
//       child: TextField(
//         controller: _searchController,
//         decoration: InputDecoration(
//           hintText: 'Search conversations or users...',
//           prefixIcon: const Icon(Icons.search),
//           suffixIcon: _searchController.text.isNotEmpty
//               ? IconButton(
//                   icon: const Icon(Icons.clear),
//                   onPressed: () {
//                     _searchController.clear();
//                     setState(() {});
//                   },
//                 )
//               : null,
//           border: OutlineInputBorder(
//             borderRadius: BorderRadius.circular(25),
//           ),
//           filled: true,
//           fillColor: Colors.grey[100],
//         ),
//         onChanged: (value) {
//           setState(() {});
//           if (value.length >= 2) {
//             // Trigger search
//           }
//         },
//       ),
//     );
//   }

//   Widget _buildTabBar(BuildContext context) {
//     return Container(
//       color: Theme.of(context).primaryColor,
//       child: TabBar(
//         controller: _tabController,
//         labelColor: Colors.white,
//         unselectedLabelColor: Colors.white70,
//         indicatorColor: Colors.white,
//         indicatorWeight: 3,
//         tabs: [
//           Tab(
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 const Icon(Icons.chat_bubble, size: 18),
//                 const SizedBox(width: 8),
//                 Consumer<ChatProvider>(
//                   builder: (context, chat, _) {
//                     final unread = chat.totalUnreadCount;
//                     if (unread > 0) {
//                       return Badge(
//                         label: Text(unread > 99 ? '99+' : unread.toString()),
//                         child: const Text('Chats'),
//                       );
//                     }
//                     return const Text('Chats');
//                   },
//                 ),
//               ],
//             ),
//           ),
//           const Tab(
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 Icon(Icons.circle, size: 10, color: Colors.green),
//                 SizedBox(width: 8),
//                 Text('Online'),
//               ],
//             ),
//           ),
//           const Tab(
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 Icon(Icons.archive, size: 18),
//                 SizedBox(width: 8),
//                 Text('Archived'),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildConversationsList(BuildContext context) {
//     return Consumer<ChatProvider>(
//       builder: (context, chat, _) {
//         if (chat.isLoadingConversations && chat.conversations.isEmpty) {
//           return const Center(child: CircularProgressIndicator());
//         }

//         if (chat.conversations.isEmpty) {
//           return _buildEmptyState(
//             icon: Icons.chat_bubble_outline,
//             title: 'No conversations yet',
//             subtitle: 'Start a new chat with someone special!',
//           );
//         }

//         return RefreshIndicator(
//           onRefresh: () => chat.loadConversations(refresh: true),
//           child: ListView.builder(
//             itemCount: chat.conversations.length,
//             itemBuilder: (context, index) {
//               final conversation = chat.conversations[index];
//               return _ConversationTile(
//                 conversation: conversation,
//                 onTap: () => _openConversation(context, conversation),
//                 onLongPress: () => _showConversationOptions(context, conversation),
//               );
//             },
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildOnlineUsersList(BuildContext context) {
//     return Consumer<ChatProvider>(
//       builder: (context, chat, _) {
//         if (chat.onlineUsers.isEmpty) {
//           return _buildEmptyState(
//             icon: Icons.people_outline,
//             title: 'No one online',
//             subtitle: 'Check back later to see who\'s online!',
//           );
//         }

//         return RefreshIndicator(
//           onRefresh: () => chat.loadOnlineUsers(),
//           child: ListView.builder(
//             itemCount: chat.onlineUsers.length,
//             itemBuilder: (context, index) {
//               final user = chat.onlineUsers[index];
//               return _OnlineUserTile(
//                 user: user,
//                 onTap: () => _startChatWithUser(context, user),
//               );
//             },
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildArchivedList(BuildContext context) {
//     return Consumer<ChatProvider>(
//       builder: (context, chat, _) {
//         // Filter archived conversations
//         final archived = chat.conversations.where((c) => c.isArchived).toList();

//         if (archived.isEmpty) {
//           return _buildEmptyState(
//             icon: Icons.archive_outlined,
//             title: 'No archived chats',
//             subtitle: 'Archived conversations will appear here',
//           );
//         }

//         return ListView.builder(
//           itemCount: archived.length,
//           itemBuilder: (context, index) {
//             final conversation = archived[index];
//             return _ConversationTile(
//               conversation: conversation,
//               onTap: () => _openConversation(context, conversation),
//               onLongPress: () => _showConversationOptions(context, conversation),
//             );
//           },
//         );
//       },
//     );
//   }

//   Widget _buildEmptyState({
//     required IconData icon,
//     required String title,
//     required String subtitle,
//   }) {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(icon, size: 80, color: Colors.grey[400]),
//           const SizedBox(height: 16),
//           Text(
//             title,
//             style: TextStyle(
//               fontSize: 20,
//               fontWeight: FontWeight.bold,
//               color: Colors.grey[600],
//             ),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             subtitle,
//             style: TextStyle(color: Colors.grey[500]),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget? _buildFAB(BuildContext context) {
//     return FloatingActionButton(
//       onPressed: () => _showNewChatSheet(context),
//       backgroundColor: Theme.of(context).primaryColor,
//       child: const Icon(Icons.edit, color: Colors.white),
//     );
//   }

//   void _openConversation(BuildContext context, Conversation conversation) {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (context) => ChatScreen(conversation: conversation),
//       ),
//     );
//   }

//   void _startChatWithUser(BuildContext context, User user) async {
//     final chat = context.read<ChatProvider>();
//     final conversation = await chat.startPrivateChat(user.id);
//     if (conversation != null && mounted) {
//       Navigator.push(
//         context,
//         MaterialPageRoute(
//           builder: (context) => ChatScreen(conversation: conversation),
//         ),
//       );
//     }
//   }

//   void _showConversationOptions(
//     BuildContext context,
//     Conversation conversation,
//   ) {
//     showModalBottomSheet(
//       context: context,
//       builder: (context) => _ConversationOptionsSheet(
//         conversation: conversation,
//       ),
//     );
//   }

//   void _showNewChatSheet(BuildContext context) {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       builder: (context) => const _NewChatSheet(),
//     );
//   }

//   void _showSettingsSheet(BuildContext context) {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       builder: (context) => const _SettingsSheet(),
//     );
//   }

//   void _showNotificationsSheet(BuildContext context) {
//     showModalBottomSheet(
//       context: context,
//       builder: (context) => const _NotificationSettingsSheet(),
//     );
//   }
// }

// // ============================================================
// // CONVERSATION TILE
// // ============================================================

// class _ConversationTile extends StatelessWidget {
//   final Conversation conversation;
//   final VoidCallback onTap;
//   final VoidCallback onLongPress;

//   const _ConversationTile({
//     required this.conversation,
//     required this.onTap,
//     required this.onLongPress,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final isGroup = conversation.type != ConversationType.private;
//     final lastMessage = conversation.lastMessage;

//     return ListTile(
//       leading: Stack(
//         children: [
//           CircleAvatar(
//             radius: 28,
//             backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
//             backgroundImage: conversation.avatarUrl != null
//                 ? NetworkImage(conversation.avatarUrl!)
//                 : null,
//             child: conversation.avatarUrl == null
//                 ? Icon(
//                     isGroup ? Icons.group : Icons.person,
//                     color: Theme.of(context).primaryColor,
//                   )
//                 : null,
//           ),
//           if (isGroup)
//             Positioned(
//               right: 0,
//               bottom: 0,
//               child: Container(
//                 padding: const EdgeInsets.all(2),
//                 decoration: BoxDecoration(
//                   color: Theme.of(context).primaryColor,
//                   shape: BoxShape.circle,
//                 ),
//                 child: const Icon(
//                   Icons.group,
//                   size: 14,
//                   color: Colors.white,
//                 ),
//               ),
//             ),
//         ],
//       ),
//       title: Row(
//         children: [
//           Expanded(
//             child: Text(
//               conversation.name,
//               style: TextStyle(
//                 fontWeight: conversation.unreadCount > 0
//                     ? FontWeight.bold
//                     : FontWeight.normal,
//               ),
//               maxLines: 1,
//               overflow: TextOverflow.ellipsis,
//             ),
//           ),
//           if (conversation.isPinned)
//             const Padding(
//               padding: EdgeInsets.only(left: 4),
//               child: Icon(Icons.push_pin, size: 16, color: Colors.grey),
//             ),
//           if (conversation.isMuted)
//             const Padding(
//               padding: EdgeInsets.only(left: 4),
//               child: Icon(Icons.notifications_off, size: 16, color: Colors.grey),
//             ),
//         ],
//       ),
//       subtitle: Row(
//         children: [
//           if (lastMessage != null) ...[
//             _buildMessagePreview(lastMessage),
//             const Spacer(),
//             Text(
//               _formatTime(conversation.lastActivityAt),
//               style: TextStyle(
//                 fontSize: 12,
//                 color: conversation.unreadCount > 0
//                     ? Theme.of(context).primaryColor
//                     : Colors.grey,
//               ),
//             ),
//           ] else
//             Expanded(
//               child: Text(
//                 'No messages yet',
//                 style: TextStyle(color: Colors.grey[500]),
//               ),
//             ),
//         ],
//       ),
//       trailing: conversation.unreadCount > 0
//           ? Container(
//               padding: const EdgeInsets.all(6),
//               decoration: BoxDecoration(
//                 color: Theme.of(context).primaryColor,
//                 shape: BoxShape.circle,
//               ),
//               child: Text(
//                 conversation.unreadCount > 99
//                     ? '99+'
//                     : conversation.unreadCount.toString(),
//                 style: const TextStyle(
//                   color: Colors.white,
//                   fontSize: 12,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             )
//           : null,
//       onTap: onTap,
//       onLongPress: onLongPress,
//     );
//   }

//   Widget _buildMessagePreview(Message message) {
//     IconData? prefixIcon;
//     String preview = '';

//     switch (message.type) {
//       case MessageType.image:
//         prefixIcon = Icons.image;
//         preview = '📷 Photo';
//         break;
//       case MessageType.video:
//         prefixIcon = Icons.videocam;
//         preview = '🎥 Video';
//         break;
//       case MessageType.audio:
//         prefixIcon = Icons.mic;
//         preview = '🎤 Voice message';
//         break;
//       case MessageType.file:
//         prefixIcon = Icons.attach_file;
//         preview = '📎 File';
//         break;
//       case MessageType.location:
//         prefixIcon = Icons.location_on;
//         preview = '📍 Location';
//         break;
//       case MessageType.iceBreaker:
//         prefixIcon = Icons.auto_awesome;
//         preview = '✨ Ice breaker';
//         break;
//       case MessageType.gift:
//         prefixIcon = Icons.card_giftcard;
//         preview = '🎁 Gift';
//         break;
//       case MessageType.system:
//         preview = 'System message';
//         break;
//       default:
//         preview = message.content;
//     }

//     return Row(
//       children: [
//         if (prefixIcon != null)
//           Padding(
//             padding: const EdgeInsets.only(right: 4),
//             child: Icon(prefixIcon, size: 16, color: Colors.grey),
//           ),
//         Expanded(
//           child: Text(
//             preview,
//             maxLines: 1,
//             overflow: TextOverflow.ellipsis,
//             style: const TextStyle(fontSize: 14),
//           ),
//         ),
//       ],
//     );
//   }

//   String _formatTime(DateTime dateTime) {
//     final now = DateTime.now();
//     final diff = now.difference(dateTime);

//     if (diff.inMinutes < 1) {
//       return 'Now';
//     } else if (diff.inHours < 1) {
//       return '${diff.inMinutes}m';
//     } else if (diff.inDays < 1) {
//       return '${diff.inHours}h';
//     } else if (diff.inDays < 7) {
//       return '${diff.inDays}d';
//     } else {
//       return '${dateTime.day}/${dateTime.month}';
//     }
//   }
// }

// // ============================================================
// // ONLINE USER TILE
// // ============================================================

// class _OnlineUserTile extends StatelessWidget {
//   final User user;
//   final VoidCallback onTap;

//   const _OnlineUserTile({
//     required this.user,
//     required this.onTap,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return ListTile(
//       leading: Stack(
//         children: [
//           CircleAvatar(
//             radius: 28,
//             backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
//             backgroundImage:
//                 user.avatarUrl != null ? NetworkImage(user.avatarUrl!) : null,
//             child: user.avatarUrl == null
//                 ? const Icon(Icons.person, color: Colors.grey)
//                 : null,
//           ),
//           Positioned(
//             right: 0,
//             bottom: 0,
//             child: Container(
//               width: 16,
//               height: 16,
//               decoration: BoxDecoration(
//                 color: Colors.green,
//                 shape: BoxShape.circle,
//                 border: Border.all(color: Colors.white, width: 2),
//               ),
//             ),
//           ),
//         ],
//       ),
//       title: Text(
//         user.displayName,
//         style: const TextStyle(fontWeight: FontWeight.w500),
//       ),
//       subtitle: Text(
//         user.bio ?? '@${user.username}',
//         maxLines: 1,
//         overflow: TextOverflow.ellipsis,
//       ),
//       trailing: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           if (user.userType == UserType.vip)
//             Container(
//               padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//               decoration: BoxDecoration(
//                 color: Colors.amber,
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: const Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Icon(Icons.star, size: 14, color: Colors.white),
//                   SizedBox(width: 2),
//                   Text(
//                     'VIP',
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 10,
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           IconButton(
//             icon: Icon(
//               Icons.message,
//               color: Theme.of(context).primaryColor,
//             ),
//             onPressed: onTap,
//           ),
//         ],
//       ),
//       onTap: onTap,
//     );
//   }
// }

// // ============================================================
// // CHAT SCREEN
// // ============================================================

// class ChatScreen extends StatefulWidget {
//   final Conversation conversation;

//   const ChatScreen({super.key, required this.conversation});

//   @override
//   State<ChatScreen> createState() => _ChatScreenState();
// }

// class _ChatScreenState extends State<ChatScreen> {
//   final TextEditingController _messageController = TextEditingController();
//   final ScrollController _scrollController = ScrollController();
//   final FocusNode _focusNode = FocusNode();
//   bool _showSendButton = false;
//   Message? _replyToMessage;
//   bool _showReactionPicker = false;
//   Message? _selectedMessage;

//   @override
//   void initState() {
//     super.initState();
//     _setupChat();
//     _messageController.addListener(_onTextChanged);
//   }

//   void _setupChat() {
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       final chat = context.read<ChatProvider>();
//       chat.setActiveConversation(widget.conversation);
//       _scrollToBottom();
//     });
//   }

//   void _onTextChanged() {
//     final chat = context.read<ChatProvider>();
//     chat.startTyping();

//     setState(() {
//       _showSendButton = _messageController.text.trim().isNotEmpty;
//     });
//   }

//   void _scrollToBottom() {
//     if (_scrollController.hasClients) {
//       _scrollController.animateTo(
//         _scrollController.position.maxScrollExtent,
//         duration: const Duration(milliseconds: 300),
//         curve: Curves.easeOut,
//       );
//     }
//   }

//   @override
//   void dispose() {
//     _messageController.dispose();
//     _scrollController.dispose();
//     _focusNode.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     final isGroup = widget.conversation.type != ConversationType.private;

//     return Scaffold(
//       appBar: _buildAppBar(context, isGroup),
//       body: Column(
//         children: [
//           Expanded(
//             child: _buildMessageList(context),
//           ),
//           if (_replyToMessage != null) _buildReplyPreview(context),
//           if (_selectedMessage != null && _showReactionPicker)
//             _buildReactionPicker(context),
//           _buildIceBreakers(context),
//           _buildMessageInput(context),
//         ],
//       ),
//     );
//   }

//   PreferredSizeWidget _buildAppBar(BuildContext context, bool isGroup) {
//     return AppBar(
//       titleSpacing: 0,
//       title: GestureDetector(
//         onTap: isGroup ? () => _showGroupInfo(context) : null,
//         child: Row(
//           children: [
//             CircleAvatar(
//               radius: 18,
//               backgroundColor: Colors.white.withValues(alpha: 0.2),
//               backgroundImage: widget.conversation.avatarUrl != null
//                   ? NetworkImage(widget.conversation.avatarUrl!)
//                   : null,
//               child: widget.conversation.avatarUrl == null
//                   ? Icon(
//                       isGroup ? Icons.group : Icons.person,
//                       color: Colors.white,
//                       size: 20,
//                     )
//                   : null,
//             ),
//             const SizedBox(width: 12),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     widget.conversation.name,
//                     style: const TextStyle(fontSize: 16),
//                   ),
//                   if (!isGroup)
//                     Consumer<ChatProvider>(
//                       builder: (context, chat, _) {
//                         final otherUser =
//                             widget.conversation.participants.isNotEmpty
//                                 ? widget.conversation.participants.first
//                                 : null;
//                         if (otherUser != null) {
//                           return Text(
//                             otherUser.isOnline ? 'Online' : 'Last seen recently',
//                             style: const TextStyle(
//                               fontSize: 12,
//                               fontWeight: FontWeight.normal,
//                             ),
//                           );
//                         }
//                         return const SizedBox();
//                       },
//                     )
//                   else
//                     Text(
//                       '${widget.conversation.participantIds.length} members',
//                       style: const TextStyle(
//                         fontSize: 12,
//                         fontWeight: FontWeight.normal,
//                       ),
//                     ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//       actions: [
//         IconButton(
//           icon: const Icon(Icons.videocam),
//           onPressed: () => _startVideoCall(context),
//         ),
//         IconButton(
//           icon: const Icon(Icons.call),
//           onPressed: () => _startVoiceCall(context),
//         ),
//         PopupMenuButton<String>(
//           onSelected: (value) => _handleMenuAction(context, value),
//           itemBuilder: (context) => [
//             const PopupMenuItem(
//               value: 'search',
//               child: Row(
//                 children: [
//                   Icon(Icons.search),
//                   SizedBox(width: 12),
//                   Text('Search messages'),
//                 ],
//               ),
//             ),
//             const PopupMenuItem(
//               value: 'mute',
//               child: Row(
//                 children: [
//                   Icon(Icons.notifications_off),
//                   SizedBox(width: 12),
//                   Text('Mute notifications'),
//                 ],
//               ),
//             ),
//             const PopupMenuItem(
//               value: 'wallpaper',
//               child: Row(
//                 children: [
//                   Icon(Icons.wallpaper),
//                   SizedBox(width: 12),
//                   Text('Change wallpaper'),
//                 ],
//               ),
//             ),
//             if (isGroup)
//               const PopupMenuItem(
//                 value: 'members',
//                 child: Row(
//                   children: [
//                     Icon(Icons.people),
//                     SizedBox(width: 12),
//                     Text('View members'),
//                   ],
//                 ),
//               ),
//             const PopupMenuItem(
//               value: 'block',
//               child: Row(
//                 children: [
//                   Icon(Icons.block),
//                   SizedBox(width: 12),
//                   Text('Block user'),
//                 ],
//               ),
//             ),
//             const PopupMenuItem(
//               value: 'report',
//               child: Row(
//                 children: [
//                   Icon(Icons.flag),
//                   SizedBox(width: 12),
//                   Text('Report'),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ],
//     );
//   }

//   Widget _buildMessageList(BuildContext context) {
//     return Consumer<ChatProvider>(
//       builder: (context, chat, _) {
//         if (chat.isLoadingMessages && chat.messages.isEmpty) {
//           return const Center(child: CircularProgressIndicator());
//         }

//         return NotificationListener<ScrollNotification>(
//           onNotification: (notification) {
//             if (notification is ScrollUpdateNotification) {
//               if (notification.metrics.pixels <=
//                   notification.metrics.minScrollExtent + 100) {
//                 chat.loadMoreMessages();
//               }
//             }
//             return false;
//           },
//           child: ListView.builder(
//             controller: _scrollController,
//             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//             itemCount: chat.messages.length,
//             itemBuilder: (context, index) {
//               final message = chat.messages[index];
//               final isMe = message.senderId == chat.currentUser?.id;
//               final showDate = index == 0 ||
//                   !_isSameDay(
//                     chat.messages[index - 1].createdAt,
//                     message.createdAt,
//                   );

//               return Column(
//                 children: [
//                   if (showDate) _buildDateDivider(message.createdAt),
//                   _MessageBubble(
//                     message: message,
//                     isMe: isMe,
//                     onLongPress: () => _showMessageOptions(context, message),
//                     onDoubleTap: () => _sendLikeReaction(message),
//                   ),
//                 ],
//               );
//             },
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildDateDivider(DateTime date) {
//     final now = DateTime.now();
//     final today = DateTime(now.year, now.month, now.day);
//     final yesterday = today.subtract(const Duration(days: 1));
//     final messageDate = DateTime(date.year, date.month, date.day);

//     String text;
//     if (messageDate == today) {
//       text = 'Today';
//     } else if (messageDate == yesterday) {
//       text = 'Yesterday';
//     } else {
//       text = '${date.day}/${date.month}/${date.year}';
//     }

//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 16),
//       child: Row(
//         children: [
//           Expanded(child: Divider(color: Colors.grey[300])),
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 16),
//             child: Text(
//               text,
//               style: TextStyle(
//                 color: Colors.grey[500],
//                 fontSize: 12,
//               ),
//             ),
//           ),
//           Expanded(child: Divider(color: Colors.grey[300])),
//         ],
//       ),
//     );
//   }

//   Widget _buildReplyPreview(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.all(8),
//       decoration: BoxDecoration(
//         color: Colors.grey[100],
//         border: Border(
//           left: BorderSide(
//             color: Theme.of(context).primaryColor,
//             width: 4,
//           ),
//         ),
//       ),
//       child: Row(
//         children: [
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'Replying to ${_replyToMessage!.senderId == context.read<ChatProvider>().currentUser?.id ? 'yourself' : 'message'}',
//                   style: TextStyle(
//                     fontWeight: FontWeight.bold,
//                     fontSize: 12,
//                     color: Theme.of(context).primaryColor,
//                   ),
//                 ),
//                 Text(
//                   _replyToMessage!.content,
//                   maxLines: 1,
//                   overflow: TextOverflow.ellipsis,
//                   style: const TextStyle(fontSize: 14),
//                 ),
//               ],
//             ),
//           ),
//           IconButton(
//             icon: const Icon(Icons.close),
//             onPressed: () {
//               setState(() {
//                 _replyToMessage = null;
//               });
//             },
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildReactionPicker(BuildContext context) {
//     final reactions = ['❤️', '😂', '😮', '😢', '😡', '👍', '👎', '🔥'];

//     return Container(
//       padding: const EdgeInsets.symmetric(vertical: 8),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.1),
//             blurRadius: 4,
//             offset: const Offset(0, -2),
//           ),
//         ],
//       ),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//         children: reactions.map((reaction) {
//           return GestureDetector(
//             onTap: () {
//               context.read<ChatProvider>().addReaction(
//                     _selectedMessage!.id,
//                     reaction,
//                   );
//               setState(() {
//                 _showReactionPicker = false;
//                 _selectedMessage = null;
//               });
//             },
//             child: Text(
//               reaction,
//               style: const TextStyle(fontSize: 28),
//             ),
//           );
//         }).toList(),
//       ),
//     );
//   }

//   Widget _buildIceBreakers(BuildContext context) {
//     return Consumer<ChatProvider>(
//       builder: (context, chat, _) {
//         if (chat.iceBreakers.isEmpty) return const SizedBox();

//         return Container(
//           height: 100,
//           padding: const EdgeInsets.symmetric(vertical: 8),
//           child: ListView.builder(
//             scrollDirection: Axis.horizontal,
//             padding: const EdgeInsets.symmetric(horizontal: 8),
//             itemCount: chat.iceBreakers.length,
//             itemBuilder: (context, index) {
//               final iceBreaker = chat.iceBreakers[index];
//               return _IceBreakerCard(
//                 iceBreaker: iceBreaker,
//                 onTap: () {
//                   chat.sendIceBreakerMessage(
//                     iceBreaker.id,
//                     quickReply: iceBreaker.quickReplies.isNotEmpty
//                         ? iceBreaker.quickReplies.first
//                         : null,
//                   );
//                 },
//               );
//             },
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildMessageInput(BuildContext context) {
//     return Consumer<ChatProvider>(
//       builder: (context, chat, _) {
//         // Show typing indicator
//         final typingUsers = chat.typingUsers.entries
//             .where((e) => e.value && e.key != chat.currentUser?.id)
//             .map((e) => chat.onlineUsers
//                 .firstWhere(
//                   (u) => u.id == e.key,
//                   orElse: () => User(
//                     id: e.key,
//                     username: '',
//                     displayName: 'Someone',
//                     lastSeen: DateTime.now(),
//                     createdAt: DateTime.now(),
//                     updatedAt: DateTime.now(),
//                   ),
//                 )
//                 .displayName)
//             .toList();

//         return Column(
//           children: [
//             if (typingUsers.isNotEmpty)
//               Padding(
//                 padding: const EdgeInsets.only(left: 16, bottom: 4),
//                 child: Row(
//                   children: [
//                     Text(
//                       '${typingUsers.join(", ")} ${typingUsers.length == 1 ? "is" : "are"} typing...',
//                       style: TextStyle(
//                         color: Colors.grey[600],
//                         fontSize: 12,
//                         fontStyle: FontStyle.italic,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             Container(
//               padding: const EdgeInsets.all(8),
//               decoration: BoxDecoration(
//                 color: Colors.white,
//                 boxShadow: [
//                   BoxShadow(
//                     color: Colors.black.withValues(alpha: 0.05),
//                     blurRadius: 4,
//                     offset: const Offset(0, -2),
//                   ),
//                 ],
//               ),
//               child: SafeArea(
//                 child: Row(
//                   children: [
//                     IconButton(
//                       icon: const Icon(Icons.add_circle_outline),
//                       onPressed: () => _showAttachmentOptions(context),
//                       color: Theme.of(context).primaryColor,
//                     ),
//                     IconButton(
//                       icon: const Icon(Icons.emoji_emotions_outlined),
//                       onPressed: () => _showEmojiPicker(context),
//                       color: Theme.of(context).primaryColor,
//                     ),
//                     Expanded(
//                       child: TextField(
//                         controller: _messageController,
//                         focusNode: _focusNode,
//                         decoration: InputDecoration(
//                           hintText: 'Type a message...',
//                           border: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(25),
//                             borderSide: BorderSide.none,
//                           ),
//                           filled: true,
//                           fillColor: Colors.grey[100],
//                           contentPadding: const EdgeInsets.symmetric(
//                             horizontal: 20,
//                             vertical: 10,
//                           ),
//                         ),
//                         maxLines: 4,
//                         minLines: 1,
//                         textCapitalization: TextCapitalization.sentences,
//                         onSubmitted: (_) => _sendMessage(context),
//                       ),
//                     ),
//                     const SizedBox(width: 8),
//                     if (_showSendButton || chat.isSendingMessage)
//                       chat.isSendingMessage
//                           ? const Padding(
//                               padding: EdgeInsets.all(8),
//                               child: SizedBox(
//                                 width: 24,
//                                 height: 24,
//                                 child: CircularProgressIndicator(
//                                   strokeWidth: 2,
//                                 ),
//                               ),
//                             )
//                           : IconButton(
//                               icon: const Icon(Icons.send),
//                               onPressed: () => _sendMessage(context),
//                               color: Theme.of(context).primaryColor,
//                             )
//                     else
//                       IconButton(
//                         icon: const Icon(Icons.mic),
//                         onPressed: () => _startVoiceRecording(context),
//                         color: Theme.of(context).primaryColor,
//                       ),
//                   ],
//                 ),
//               ),
//             ),
//           ],
//         );
//       },
//     );
//   }

//   bool _isSameDay(DateTime a, DateTime b) {
//     return a.year == b.year && a.month == b.month && a.day == b.day;
//   }

//   void _sendMessage(BuildContext context) async {
//     final text = _messageController.text.trim();
//     if (text.isEmpty) return;

//     final chat = context.read<ChatProvider>();
//     await chat.sendTextMessage(
//       text,
//       replyToId: _replyToMessage?.id,
//     );

//     _messageController.clear();
//     setState(() {
//       _replyToMessage = null;
//       _showSendButton = false;
//     });
//     _scrollToBottom();
//   }

//   void _sendLikeReaction(Message message) {
//     context.read<ChatProvider>().addReaction(message.id, '❤️');
//   }

//   void _showMessageOptions(BuildContext context, Message message) {
//     final isMe = message.senderId == context.read<ChatProvider>().currentUser?.id;

//     showModalBottomSheet(
//       context: context,
//       builder: (context) => SafeArea(
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             ListTile(
//               leading: const Icon(Icons.emoji_emotions),
//               title: const Text('Add reaction'),
//               onTap: () {
//                 Navigator.pop(context);
//                 setState(() {
//                   _selectedMessage = message;
//                   _showReactionPicker = true;
//                 });
//               },
//             ),
//             ListTile(
//               leading: const Icon(Icons.reply),
//               title: const Text('Reply'),
//               onTap: () {
//                 Navigator.pop(context);
//                 setState(() {
//                   _replyToMessage = message;
//                 });
//               },
//             ),
//             ListTile(
//               leading: const Icon(Icons.copy),
//               title: const Text('Copy'),
//               onTap: () {
//                 Navigator.pop(context);
//                 // Copy to clipboard
//               },
//             ),
//             if (isMe)
//               ListTile(
//                 leading: const Icon(Icons.edit),
//                 title: const Text('Edit'),
//                 onTap: () {
//                   Navigator.pop(context);
//                   _showEditMessageDialog(context, message);
//                 },
//               ),
//             ListTile(
//               leading: const Icon(Icons.delete, color: Colors.red),
//               title: const Text('Delete', style: TextStyle(color: Colors.red)),
//               onTap: () {
//                 Navigator.pop(context);
//                 _confirmDeleteMessage(context, message);
//               },
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   void _showEditMessageDialog(BuildContext context, Message message) {
//     final controller = TextEditingController(text: message.content);

//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Edit message'),
//         content: TextField(
//           controller: controller,
//           autofocus: true,
//           decoration: const InputDecoration(
//             hintText: 'Enter new message',
//           ),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text('Cancel'),
//           ),
//           ElevatedButton(
//             onPressed: () {
//               context.read<ChatProvider>().editMessage(
//                     message.id,
//                     controller.text,
//                   );
//               Navigator.pop(context);
//             },
//             child: const Text('Save'),
//           ),
//         ],
//       ),
//     );
//   }

//   void _confirmDeleteMessage(BuildContext context, Message message) {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Delete message?'),
//         content: const Text('This action cannot be undone.'),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text('Cancel'),
//           ),
//           ElevatedButton(
//             onPressed: () {
//               context.read<ChatProvider>().deleteMessage(message.id);
//               Navigator.pop(context);
//             },
//             style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
//             child: const Text('Delete'),
//           ),
//         ],
//       ),
//     );
//   }

//   void _showAttachmentOptions(BuildContext context) {
//     showModalBottomSheet(
//       context: context,
//       builder: (context) => SafeArea(
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             ListTile(
//               leading: const Icon(Icons.image, color: Colors.blue),
//               title: const Text('Photo'),
//               onTap: () async {
//                 Navigator.pop(context);
//                 final file = await context.read<ChatProvider>().pickImageFromGallery();
//                 if (file != null) {
//                   context.read<ChatProvider>().sendImageMessage(file);
//                 }
//               },
//             ),
//             ListTile(
//               leading: const Icon(Icons.camera_alt, color: Colors.green),
//               title: const Text('Camera'),
//               onTap: () async {
//                 Navigator.pop(context);
//                 final file = await context.read<ChatProvider>().pickImageFromCamera();
//                 if (file != null) {
//                   context.read<ChatProvider>().sendImageMessage(file);
//                 }
//               },
//             ),
//             ListTile(
//               leading: const Icon(Icons.videocam, color: Colors.purple),
//               title: const Text('Video'),
//               onTap: () async {
//                 Navigator.pop(context);
//                 final file = await context.read<ChatProvider>().pickVideoFromGallery();
//                 if (file != null) {
//                   // Send video
//                 }
//               },
//             ),
//             ListTile(
//               leading: const Icon(Icons.attach_file, color: Colors.orange),
//               title: const Text('Document'),
//               onTap: () {
//                 Navigator.pop(context);
//                 // Pick file
//               },
//             ),
//             ListTile(
//               leading: const Icon(Icons.location_on, color: Colors.red),
//               title: const Text('Location'),
//               onTap: () {
//                 Navigator.pop(context);
//                 // Send location
//               },
//             ),
//             ListTile(
//               leading: const Icon(Icons.contact_phone, color: Colors.teal),
//               title: const Text('Contact'),
//               onTap: () {
//                 Navigator.pop(context);
//                 // Send contact
//               },
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   void _showEmojiPicker(BuildContext context) {
//     // Show emoji picker
//   }

//   void _startVoiceRecording(BuildContext context) {
//     // Start voice recording
//   }

//   void _startVideoCall(BuildContext context) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('Video call feature coming soon!')),
//     );
//   }

//   void _startVoiceCall(BuildContext context) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('Voice call feature coming soon!')),
//     );
//   }

//   void _handleMenuAction(BuildContext context, String action) {
//     switch (action) {
//       case 'search':
//         _showMessageSearch(context);
//         break;
//       case 'mute':
//         context.read<ChatProvider>().toggleMuteConversation(
//               widget.conversation.id,
//             );
//         break;
//       case 'members':
//         _showGroupMembers(context);
//         break;
//       case 'block':
//         _confirmBlockUser(context);
//         break;
//       case 'report':
//         _showReportDialog(context);
//         break;
//     }
//   }

//   void _showMessageSearch(BuildContext context) {
//     showSearch(
//       context: context,
//       delegate: _MessageSearchDelegate(),
//     );
//   }

//   void _showGroupInfo(BuildContext context) {
//     _showGroupMembers(context);
//   }

//   void _showGroupMembers(BuildContext context) {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       builder: (context) => DraggableScrollableSheet(
//         initialChildSize: 0.6,
//         maxChildSize: 0.9,
//         minChildSize: 0.3,
//         expand: false,
//         builder: (context, scrollController) => _GroupMembersSheet(
//           conversation: widget.conversation,
//           scrollController: scrollController,
//         ),
//       ),
//     );
//   }

//   void _confirmBlockUser(BuildContext context) {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Block user?'),
//         content: const Text('You will no longer receive messages from this user.'),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text('Cancel'),
//           ),
//           ElevatedButton(
//             onPressed: () {
//               context.read<ChatProvider>().toggleBlockUser(
//                     widget.conversation.id,
//                   );
//               Navigator.pop(context);
//               Navigator.pop(context);
//             },
//             style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
//             child: const Text('Block'),
//           ),
//         ],
//       ),
//     );
//   }

//   void _showReportDialog(BuildContext context) {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Report conversation'),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             const Text('Why are you reporting this conversation?'),
//             const SizedBox(height: 16),
//             ...['Spam', 'Harassment', 'Inappropriate content', 'Other']
//                 .map(
//                   (reason) => ListTile(
//                     title: Text(reason),
//                     onTap: () {
//                       Navigator.pop(context);
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         const SnackBar(
//                           content: Text('Report submitted. Thank you!'),
//                         ),
//                       );
//                     },
//                   ),
//                 ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// // ============================================================
// // MESSAGE BUBBLE
// // ============================================================

// class _MessageBubble extends StatelessWidget {
//   final Message message;
//   final bool isMe;
//   final VoidCallback onLongPress;
//   final VoidCallback onDoubleTap;

//   const _MessageBubble({
//     required this.message,
//     required this.isMe,
//     required this.onLongPress,
//     required this.onDoubleTap,
//   });

//   @override
//   Widget build(BuildContext context) {
//     if (message.isDeleted) {
//       return _buildDeletedMessage(context);
//     }

//     return Align(
//       alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
//       child: GestureDetector(
//         onDoubleTap: onDoubleTap,
//         onLongPress: onLongPress,
//         child: Container(
//           margin: const EdgeInsets.symmetric(vertical: 4),
//           padding: EdgeInsets.only(
//             left: message.type == MessageType.image ? 0 : 12,
//             right: message.type == MessageType.image ? 0 : 12,
//             top: 8,
//             bottom: 8,
//           ),
//           constraints: BoxConstraints(
//             maxWidth: MediaQuery.of(context).size.width * 0.75,
//           ),
//           decoration: BoxDecoration(
//             color: isMe
//                 ? Theme.of(context).primaryColor
//                 : Colors.grey[200],
//             borderRadius: BorderRadius.only(
//               topLeft: const Radius.circular(16),
//               topRight: const Radius.circular(16),
//               bottomLeft: Radius.circular(isMe ? 16 : 4),
//               bottomRight: Radius.circular(isMe ? 4 : 16),
//             ),
//           ),
//           child: Column(
//             crossAxisAlignment:
//                 isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
//             children: [
//               if (!isMe) _buildSenderName(context),
//               if (message.replyTo != null) _buildReplyPreview(context),
//               _buildMessageContent(context),
//               if (message.reactions.isNotEmpty) _buildReactions(context),
//               _buildMessageFooter(context),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildSenderName(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 4),
//       child: Text(
//         'Sender Name',
//         style: TextStyle(
//           fontWeight: FontWeight.bold,
//           fontSize: 12,
//           color: Theme.of(context).primaryColor,
//         ),
//       ),
//     );
//   }

//   Widget _buildReplyPreview(BuildContext context) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 4),
//       padding: const EdgeInsets.all(8),
//       decoration: BoxDecoration(
//         color: isMe
//             ? Colors.white.withValues(alpha: 0.1)
//             : Colors.grey[300],
//         borderRadius: BorderRadius.circular(8),
//         border: Border(
//           left: BorderSide(
//             color: Theme.of(context).primaryColor,
//             width: 3,
//           ),
//         ),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             message.replyTo!.content,
//             maxLines: 1,
//             overflow: TextOverflow.ellipsis,
//             style: TextStyle(
//               fontSize: 12,
//               fontWeight: FontWeight.bold,
//               color: isMe ? Colors.white70 : Colors.black54,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildMessageContent(BuildContext context) {
//     switch (message.type) {
//       case MessageType.image:
//         return _buildImageContent(context);
//       case MessageType.video:
//         return _buildVideoContent(context);
//       case MessageType.audio:
//         return _buildAudioContent(context);
//       case MessageType.file:
//         return _buildFileContent(context);
//       case MessageType.location:
//         return _buildLocationContent(context);
//       case MessageType.iceBreaker:
//         return _buildIceBreakerContent(context);
//       default:
//         return _buildTextContent(context);
//     }
//   }

//   Widget _buildTextContent(BuildContext context) {
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       crossAxisAlignment: CrossAxisAlignment.end,
//       children: [
//         Flexible(
//           child: Text(
//             message.content,
//             style: TextStyle(
//               color: isMe ? Colors.white : Colors.black87,
//               fontSize: 16,
//             ),
//           ),
//         ),
//         if (message.isEdited)
//           Padding(
//             padding: const EdgeInsets.only(left: 4),
//             child: Text(
//               '(edited)',
//               style: TextStyle(
//                 color: isMe ? Colors.white60 : Colors.black45,
//                 fontSize: 10,
//                 fontStyle: FontStyle.italic,
//               ),
//             ),
//           ),
//       ],
//     );
//   }

//   Widget _buildImageContent(BuildContext context) {
//     return ClipRRect(
//       borderRadius: BorderRadius.circular(12),
//       child: Image.network(
//         message.attachmentUrl ?? '',
//         width: 200,
//         height: 200,
//         fit: BoxFit.cover,
//         errorBuilder: (context, error, stackTrace) => Container(
//           width: 200,
//           height: 200,
//           color: Colors.grey[300],
//           child: const Icon(Icons.broken_image),
//         ),
//       ),
//     );
//   }

//   Widget _buildVideoContent(BuildContext context) {
//     return Stack(
//       alignment: Alignment.center,
//       children: [
//         ClipRRect(
//           borderRadius: BorderRadius.circular(12),
//           child: Image.network(
//             message.attachmentUrl ?? '',
//             width: 200,
//             height: 150,
//             fit: BoxFit.cover,
//           ),
//         ),
//         Container(
//           padding: const EdgeInsets.all(12),
//           decoration: const BoxDecoration(
//             color: Colors.black54,
//             shape: BoxShape.circle,
//           ),
//           child: const Icon(
//             Icons.play_arrow,
//             color: Colors.white,
//             size: 32,
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildAudioContent(BuildContext context) {
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Icon(
//           Icons.mic,
//           color: isMe ? Colors.white : Theme.of(context).primaryColor,
//         ),
//         const SizedBox(width: 8),
//         Container(
//           width: 150,
//           height: 30,
//           decoration: BoxDecoration(
//             color: isMe ? Colors.white24 : Colors.grey[300],
//             borderRadius: BorderRadius.circular(15),
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildFileContent(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         color: isMe ? Colors.white.withValues(alpha: 0.1) : Colors.grey[300],
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Icon(
//             Icons.attach_file,
//             color: isMe ? Colors.white : Colors.black54,
//           ),
//           const SizedBox(width: 8),
//           Flexible(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   message.attachmentName ?? 'File',
//                   style: TextStyle(
//                     color: isMe ? Colors.white : Colors.black87,
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//                 if (message.attachmentSize != null)
//                   Text(
//                     _formatFileSize(message.attachmentSize!),
//                     style: TextStyle(
//                       color: isMe ? Colors.white70 : Colors.black45,
//                       fontSize: 12,
//                     ),
//                   ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildLocationContent(BuildContext context) {
//     return Row(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Icon(
//           Icons.location_on,
//           color: isMe ? Colors.white : Theme.of(context).primaryColor,
//         ),
//         const SizedBox(width: 8),
//         Flexible(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 message.location?.name ?? 'Location',
//                 style: TextStyle(
//                   color: isMe ? Colors.white : Colors.black87,
//                   fontWeight: FontWeight.w500,
//                 ),
//               ),
//               if (message.location?.address != null)
//                 Text(
//                   message.location!.address!,
//                   style: TextStyle(
//                     color: isMe ? Colors.white70 : Colors.black54,
//                     fontSize: 12,
//                   ),
//                   maxLines: 1,
//                   overflow: TextOverflow.ellipsis,
//                 ),
//             ],
//           ),
//         ),
//       ],
//     );
//   }

//   Widget _buildIceBreakerContent(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         gradient: LinearGradient(
//           colors: [
//             Theme.of(context).primaryColor.withValues(alpha: 0.3),
//             Theme.of(context).primaryColor.withValues(alpha: 0.1),
//           ],
//         ),
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(
//           color: Theme.of(context).primaryColor.withValues(alpha: 0.5),
//         ),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           const Icon(Icons.auto_awesome, color: Colors.amber),
//           const SizedBox(width: 8),
//           Flexible(
//             child: Text(
//               message.content,
//               style: TextStyle(
//                 color: isMe ? Colors.white : Colors.black87,
//                 fontWeight: FontWeight.w500,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildReactions(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.only(top: 4),
//       child: Wrap(
//         spacing: 4,
//         children: message.reactions.map((reaction) {
//           return Container(
//             padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//             decoration: BoxDecoration(
//               color: isMe ? Colors.white.withValues(alpha: 0.2) : Colors.grey[300],
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: Text(reaction, style: const TextStyle(fontSize: 14)),
//           );
//         }).toList(),
//       ),
//     );
//   }

//   Widget _buildMessageFooter(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.only(top: 4),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Text(
//             _formatTime(message.createdAt),
//             style: TextStyle(
//               color: isMe ? Colors.white60 : Colors.black45,
//               fontSize: 11,
//             ),
//           ),
//           if (isMe) ...[
//             const SizedBox(width: 4),
//             _buildStatusIcon(),
//           ],
//         ],
//       ),
//     );
//   }

//   Widget _buildStatusIcon() {
//     switch (message.status) {
//       case MessageStatus.sending:
//         return const Icon(Icons.access_time, size: 14, color: Colors.white60);
//       case MessageStatus.sent:
//         return const Icon(Icons.check, size: 14, color: Colors.white60);
//       case MessageStatus.delivered:
//         return const Icon(Icons.done_all, size: 14, color: Colors.white60);
//       case MessageStatus.read:
//         return const Icon(Icons.done_all, size: 14, color: Colors.lightBlue);
//       case MessageStatus.failed:
//         return const Icon(Icons.error_outline, size: 14, color: Colors.red);
//     }
//   }

//   Widget _buildDeletedMessage(BuildContext context) {
//     return Align(
//       alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
//       child: Container(
//         margin: const EdgeInsets.symmetric(vertical: 4),
//         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//         decoration: BoxDecoration(
//           color: Colors.grey[300],
//           borderRadius: BorderRadius.circular(16),
//         ),
//         child: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             const Icon(Icons.delete, size: 14, color: Colors.grey),
//             const SizedBox(width: 4),
//             Text(
//               'This message was deleted',
//               style: TextStyle(
//                 color: Colors.grey[600],
//                 fontStyle: FontStyle.italic,
//                 fontSize: 14,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   String _formatTime(DateTime dateTime) {
//     final hour = dateTime.hour.toString().padLeft(2, '0');
//     final minute = dateTime.minute.toString().padLeft(2, '0');
//     return '$hour:$minute';
//   }

//   String _formatFileSize(int bytes) {
//     if (bytes < 1024) return '$bytes B';
//     if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
//     if (bytes < 1024 * 1024 * 1024) {
//       return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
//     }
//     return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
//   }
// }

// // ============================================================
// // ICE BREAKER CARD
// // ============================================================

// class _IceBreakerCard extends StatelessWidget {
//   final IceBreaker iceBreaker;
//   final VoidCallback onTap;

//   const _IceBreakerCard({
//     required this.iceBreaker,
//     required this.onTap,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Card(
//       margin: const EdgeInsets.symmetric(horizontal: 4),
//       child: InkWell(
//         onTap: onTap,
//         borderRadius: BorderRadius.circular(12),
//         child: Container(
//           width: 200,
//           padding: const EdgeInsets.all(12),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 children: [
//                   const Icon(Icons.auto_awesome, size: 16, color: Colors.amber),
//                   const SizedBox(width: 4),
//                   Text(
//                     iceBreaker.category,
//                     style: TextStyle(
//                       fontSize: 10,
//                       color: Theme.of(context).primaryColor,
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 8),
//               Text(
//                 iceBreaker.question,
//                 style: const TextStyle(
//                   fontSize: 14,
//                   fontWeight: FontWeight.w500,
//                 ),
//                 maxLines: 2,
//                 overflow: TextOverflow.ellipsis,
//               ),
//               if (iceBreaker.quickReplies.isNotEmpty) ...[
//                 const SizedBox(height: 8),
//                 Wrap(
//                   spacing: 4,
//                   children: iceBreaker.quickReplies.take(2).map((reply) {
//                     return Container(
//                       padding: const EdgeInsets.symmetric(
//                         horizontal: 8,
//                         vertical: 2,
//                       ),
//                       decoration: BoxDecoration(
//                         color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
//                         borderRadius: BorderRadius.circular(12),
//                       ),
//                       child: Text(
//                         reply,
//                         style: TextStyle(
//                           fontSize: 10,
//                           color: Theme.of(context).primaryColor,
//                         ),
//                       ),
//                     );
//                   }).toList(),
//                 ),
//               ],
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

// // ============================================================
// // CONVERSATION OPTIONS SHEET
// // ============================================================

// class _ConversationOptionsSheet extends StatelessWidget {
//   final Conversation conversation;

//   const _ConversationOptionsSheet({required this.conversation});

//   @override
//   Widget build(BuildContext context) {
//     return SafeArea(
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Container(
//             margin: const EdgeInsets.symmetric(vertical: 8),
//             width: 40,
//             height: 4,
//             decoration: BoxDecoration(
//               color: Colors.grey[300],
//               borderRadius: BorderRadius.circular(2),
//             ),
//           ),
//           ListTile(
//             leading: Icon(
//               conversation.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
//             ),
//             title: Text(conversation.isPinned ? 'Unpin' : 'Pin'),
//             onTap: () {
//               context.read<ChatProvider>().togglePinConversation(conversation.id);
//               Navigator.pop(context);
//             },
//           ),
//           ListTile(
//             leading: Icon(
//               conversation.isMuted
//                   ? Icons.notifications_active
//                   : Icons.notifications_off_outlined,
//             ),
//             title: Text(conversation.isMuted ? 'Unmute' : 'Mute'),
//             onTap: () {
//               context.read<ChatProvider>().toggleMuteConversation(conversation.id);
//               Navigator.pop(context);
//             },
//           ),
//           ListTile(
//             leading: Icon(
//               conversation.isStarred ? Icons.star : Icons.star_outline,
//               color: conversation.isStarred ? Colors.amber : null,
//             ),
//             title: Text(conversation.isStarred ? 'Unstar' : 'Star'),
//             onTap: () {
//               context.read<ChatProvider>().toggleStarConversation(conversation.id);
//               Navigator.pop(context);
//             },
//           ),
//           ListTile(
//             leading: const Icon(Icons.archive_outlined),
//             title: Text(conversation.isArchived ? 'Unarchive' : 'Archive'),
//             onTap: () {
//               context.read<ChatProvider>().toggleArchiveConversation(
//                     conversation.id,
//                   );
//               Navigator.pop(context);
//             },
//           ),
//           const Divider(),
//           ListTile(
//             leading: const Icon(Icons.delete_outline, color: Colors.red),
//             title: const Text('Delete', style: TextStyle(color: Colors.red)),
//             onTap: () {
//               Navigator.pop(context);
//               _confirmDelete(context);
//             },
//           ),
//           const SizedBox(height: 16),
//         ],
//       ),
//     );
//   }

//   void _confirmDelete(BuildContext context) {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('Delete conversation?'),
//         content: const Text('This action cannot be undone.'),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text('Cancel'),
//           ),
//           ElevatedButton(
//             onPressed: () {
//               context.read<ChatProvider>().deleteConversation(conversation.id);
//               Navigator.pop(context);
//               Navigator.pop(context);
//             },
//             style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
//             child: const Text('Delete'),
//           ),
//         ],
//       ),
//     );
//   }
// }

// // ============================================================
// // NEW CHAT SHEET
// // ============================================================

// class _NewChatSheet extends StatefulWidget {
//   const _NewChatSheet();

//   @override
//   State<_NewChatSheet> createState() => _NewChatSheetState();
// }

// class _NewChatSheetState extends State<_NewChatSheet> {
//   final TextEditingController _searchController = TextEditingController();

//   @override
//   void dispose() {
//     _searchController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return DraggableScrollableSheet(
//       initialChildSize: 0.9,
//       maxChildSize: 0.95,
//       minChildSize: 0.5,
//       expand: false,
//       builder: (context, scrollController) => Column(
//         children: [
//           Container(
//             margin: const EdgeInsets.symmetric(vertical: 8),
//             width: 40,
//             height: 4,
//             decoration: BoxDecoration(
//               color: Colors.grey[300],
//               borderRadius: BorderRadius.circular(2),
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.all(16),
//             child: Row(
//               children: [
//                 Expanded(
//                   child: TextField(
//                     controller: _searchController,
//                     decoration: InputDecoration(
//                       hintText: 'Search users...',
//                       prefixIcon: const Icon(Icons.search),
//                       border: OutlineInputBorder(
//                         borderRadius: BorderRadius.circular(25),
//                       ),
//                     ),
//                     onChanged: (value) {
//                       if (value.length >= 2) {
//                         context.read<ChatProvider>().searchUsers(value);
//                       }
//                     },
//                   ),
//                 ),
//                 const SizedBox(width: 8),
//                 IconButton(
//                   icon: const Icon(Icons.group_add),
//                   onPressed: () {
//                     Navigator.pop(context);
//                     _showCreateGroupDialog(context);
//                   },
//                 ),
//               ],
//             ),
//           ),
//           Expanded(
//             child: Consumer<ChatProvider>(
//               builder: (context, chat, _) {
//                 if (chat.isSearching) {
//                   return const Center(child: CircularProgressIndicator());
//                 }

//                 if (chat.searchResults.isEmpty) {
//                   return Center(
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Icon(Icons.search, size: 64, color: Colors.grey[400]),
//                         const SizedBox(height: 16),
//                         Text(
//                           'Search for users to start a conversation',
//                           style: TextStyle(color: Colors.grey[600]),
//                         ),
//                       ],
//                     ),
//                   );
//                 }

//                 return ListView.builder(
//                   controller: scrollController,
//                   itemCount: chat.searchResults.length,
//                   itemBuilder: (context, index) {
//                     final user = chat.searchResults[index];
//                     return ListTile(
//                       leading: CircleAvatar(
//                         backgroundImage: user.avatarUrl != null
//                             ? NetworkImage(user.avatarUrl!)
//                             : null,
//                         child: user.avatarUrl == null
//                             ? const Icon(Icons.person)
//                             : null,
//                       ),
//                       title: Text(user.displayName),
//                       subtitle: Text('@${user.username}'),
//                       trailing: IconButton(
//                         icon: const Icon(Icons.message),
//                         onPressed: () async {
//                           final conversation = await chat.startPrivateChat(user.id);
//                           if (conversation != null && context.mounted) {
//                             Navigator.pop(context);
//                             Navigator.push(
//                               context,
//                               MaterialPageRoute(
//                                 builder: (context) =>
//                                     ChatScreen(conversation: conversation),
//                               ),
//                             );
//                           }
//                         },
//                       ),
//                     );
//                   },
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   void _showCreateGroupDialog(BuildContext context) {
//     final nameController = TextEditingController();
//     final selectedUsers = <String>[];

//     showDialog(
//       context: context,
//       builder: (context) => StatefulBuilder(
//         builder: (context, setState) => AlertDialog(
//           title: const Text('Create Group'),
//           content: Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               TextField(
//                 controller: nameController,
//                 decoration: const InputDecoration(
//                   labelText: 'Group name',
//                   hintText: 'Enter group name',
//                 ),
//               ),
//               const SizedBox(height: 16),
//               const Text('Select members:'),
//               const SizedBox(height: 8),
//               Consumer<ChatProvider>(
//                 builder: (context, chat, _) {
//                   return Wrap(
//                     spacing: 8,
//                     children: chat.onlineUsers.map((user) {
//                       final isSelected = selectedUsers.contains(user.id);
//                       return FilterChip(
//                         label: Text(user.displayName),
//                         selected: isSelected,
//                         onSelected: (selected) {
//                           setState(() {
//                             if (selected) {
//                               selectedUsers.add(user.id);
//                             } else {
//                               selectedUsers.remove(user.id);
//                             }
//                           });
//                         },
//                       );
//                     }).toList(),
//                   );
//                 },
//               ),
//             ],
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: const Text('Cancel'),
//             ),
//             ElevatedButton(
//               onPressed: () async {
//                 if (nameController.text.isNotEmpty && selectedUsers.isNotEmpty) {
//                   final chat = context.read<ChatProvider>();
//                   final conversation = await chat.createGroupConversation(
//                     name: nameController.text,
//                     participantIds: selectedUsers,
//                     hasIceBreakers: true,
//                   );
//                   if (conversation != null && context.mounted) {
//                     Navigator.pop(context);
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) =>
//                             ChatScreen(conversation: conversation),
//                       ),
//                     );
//                   }
//                 }
//               },
//               child: const Text('Create'),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// // ============================================================
// // GROUP MEMBERS SHEET
// // ============================================================

// class _GroupMembersSheet extends StatelessWidget {
//   final Conversation conversation;
//   final ScrollController scrollController;

//   const _GroupMembersSheet({
//     required this.conversation,
//     required this.scrollController,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         Container(
//           margin: const EdgeInsets.symmetric(vertical: 8),
//           width: 40,
//           height: 4,
//           decoration: BoxDecoration(
//             color: Colors.grey[300],
//             borderRadius: BorderRadius.circular(2),
//           ),
//         ),
//         Padding(
//           padding: const EdgeInsets.all(16),
//           child: Row(
//             children: [
//               CircleAvatar(
//                 radius: 30,
//                 backgroundImage: conversation.avatarUrl != null
//                     ? NetworkImage(conversation.avatarUrl!)
//                     : null,
//                 child: conversation.avatarUrl == null
//                     ? const Icon(Icons.group, size: 30)
//                     : null,
//               ),
//               const SizedBox(width: 16),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       conversation.name,
//                       style: const TextStyle(
//                         fontSize: 18,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                     Text(
//                       '${conversation.participantIds.length} members',
//                       style: TextStyle(color: Colors.grey[600]),
//                     ),
//                   ],
//                 ),
//               ),
//               IconButton(
//                 icon: const Icon(Icons.person_add),
//                 onPressed: () {
//                   Navigator.pop(context);
//                   _showAddMembersDialog(context);
//                 },
//               ),
//             ],
//           ),
//         ),
//         const Divider(),
//         Expanded(
//           child: ListView.builder(
//             controller: scrollController,
//             itemCount: conversation.participants.length,
//             itemBuilder: (context, index) {
//               final user = conversation.participants[index];
//               return ListTile(
//                 leading: Stack(
//                   children: [
//                     CircleAvatar(
//                       backgroundImage: user.avatarUrl != null
//                           ? NetworkImage(user.avatarUrl!)
//                           : null,
//                       child: user.avatarUrl == null
//                           ? const Icon(Icons.person)
//                           : null,
//                     ),
//                     if (user.isOnline)
//                       Positioned(
//                         right: 0,
//                         bottom: 0,
//                         child: Container(
//                           width: 12,
//                           height: 12,
//                           decoration: BoxDecoration(
//                             color: Colors.green,
//                             shape: BoxShape.circle,
//                             border: Border.all(color: Colors.white, width: 2),
//                           ),
//                         ),
//                       ),
//                   ],
//                 ),
//                 title: Text(user.displayName),
//                 subtitle: Text('@${user.username}'),
//                 trailing: PopupMenuButton<String>(
//                   onSelected: (value) {
//                     if (value == 'remove') {
//                       context.read<ChatProvider>().removeParticipant(
//                             conversation.id,
//                             user.id,
//                           );
//                       Navigator.pop(context);
//                     }
//                   },
//                   itemBuilder: (context) => [
//                     const PopupMenuItem(
//                       value: 'remove',
//                       child: Text('Remove from group'),
//                     ),
//                   ],
//                 ),
//               );
//             },
//           ),
//         ),
//       ],
//     );
//   }

//   void _showAddMembersDialog(BuildContext context) {
//     // Show add members dialog
//   }
// }

// // ============================================================
// // SETTINGS SHEET
// // ============================================================

// class _SettingsSheet extends StatelessWidget {
//   const _SettingsSheet();

//   @override
//   Widget build(BuildContext context) {
//     return SafeArea(
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Container(
//             margin: const EdgeInsets.symmetric(vertical: 8),
//             width: 40,
//             height: 4,
//             decoration: BoxDecoration(
//               color: Colors.grey[300],
//               borderRadius: BorderRadius.circular(2),
//             ),
//           ),
//           const Padding(
//             padding: EdgeInsets.all(16),
//             child: Text(
//               'Settings',
//               style: TextStyle(
//                 fontSize: 20,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//           ),
//           ListTile(
//             leading: const Icon(Icons.person),
//             title: const Text('Profile'),
//             trailing: const Icon(Icons.chevron_right),
//             onTap: () {
//               Navigator.pop(context);
//               // Navigate to profile
//             },
//           ),
//           ListTile(
//             leading: const Icon(Icons.notifications),
//             title: const Text('Notifications'),
//             trailing: const Icon(Icons.chevron_right),
//             onTap: () {
//               Navigator.pop(context);
//               // Navigate to notifications settings
//             },
//           ),
//           ListTile(
//             leading: const Icon(Icons.privacy_tip),
//             title: const Text('Privacy'),
//             trailing: const Icon(Icons.chevron_right),
//             onTap: () {
//               Navigator.pop(context);
//               // Navigate to privacy settings
//             },
//           ),
//           ListTile(
//             leading: const Icon(Icons.help),
//             title: const Text('Help'),
//             trailing: const Icon(Icons.chevron_right),
//             onTap: () {
//               Navigator.pop(context);
//               // Navigate to help
//             },
//           ),
//           const Divider(),
//           ListTile(
//             leading: const Icon(Icons.logout, color: Colors.red),
//             title: const Text('Logout', style: TextStyle(color: Colors.red)),
//             onTap: () {
//               Navigator.pop(context);
//               context.read<ChatProvider>().clearAll();
//             },
//           ),
//           const SizedBox(height: 16),
//         ],
//       ),
//     );
//   }
// }

// // ============================================================
// // NOTIFICATION SETTINGS SHEET
// // ============================================================

// class _NotificationSettingsSheet extends StatefulWidget {
//   const _NotificationSettingsSheet();

//   @override
//   State<_NotificationSettingsSheet> createState() =>
//       _NotificationSettingsSheetState();
// }

// class _NotificationSettingsSheetState
//     extends State<_NotificationSettingsSheet> {
//   bool _pushEnabled = true;
//   bool _soundEnabled = true;
//   bool _vibrationEnabled = true;
//   bool _showPreview = true;

//   @override
//   Widget build(BuildContext context) {
//     return SafeArea(
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Container(
//             margin: const EdgeInsets.symmetric(vertical: 8),
//             width: 40,
//             height: 4,
//             decoration: BoxDecoration(
//               color: Colors.grey[300],
//               borderRadius: BorderRadius.circular(2),
//             ),
//           ),
//           const Padding(
//             padding: EdgeInsets.all(16),
//             child: Text(
//               'Notification Settings',
//               style: TextStyle(
//                 fontSize: 20,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//           ),
//           SwitchListTile(
//             title: const Text('Push Notifications'),
//             subtitle: const Text('Receive push notifications'),
//             value: _pushEnabled,
//             onChanged: (value) {
//               setState(() {
//                 _pushEnabled = value;
//               });
//             },
//           ),
//           SwitchListTile(
//             title: const Text('Sound'),
//             subtitle: const Text('Play sound for new messages'),
//             value: _soundEnabled,
//             onChanged: (value) {
//               setState(() {
//                 _soundEnabled = value;
//               });
//             },
//           ),
//           SwitchListTile(
//             title: const Text('Vibration'),
//             subtitle: const Text('Vibrate for new messages'),
//             value: _vibrationEnabled,
//             onChanged: (value) {
//               setState(() {
//                 _vibrationEnabled = value;
//               });
//             },
//           ),
//           SwitchListTile(
//             title: const Text('Message Preview'),
//             subtitle: const Text('Show message content in notifications'),
//             value: _showPreview,
//             onChanged: (value) {
//               setState(() {
//                 _showPreview = value;
//               });
//             },
//           ),
//           const SizedBox(height: 16),
//         ],
//       ),
//     );
//   }
// }

// // ============================================================
// // MESSAGE SEARCH DELEGATE
// // ============================================================

// class _MessageSearchDelegate extends SearchDelegate<String> {
//   @override
//   List<Widget> buildActions(BuildContext context) {
//     return [
//       IconButton(
//         icon: const Icon(Icons.clear),
//         onPressed: () {
//           query = '';
//         },
//       ),
//     ];
//   }

//   @override
//   Widget buildLeading(BuildContext context) {
//     return IconButton(
//       icon: const Icon(Icons.arrow_back),
//       onPressed: () {
//         close(context, '');
//       },
//     );
//   }

//   @override
//   Widget buildResults(BuildContext context) {
//     return Center(
//       child: Text('Search results for: $query'),
//     );
//   }

//   @override
//   Widget buildSuggestions(BuildContext context) {
//     return Center(
//       child: Text('Type to search messages...'),
//     );
//   }
// }

// // ============================================================
// // BEAT FLIRT APP
// // ============================================================

// /// Main Beat Flirt Chat App
// class BeatFlirtChatApp extends StatelessWidget {
//   const BeatFlirtChatApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return ChangeNotifierProvider(
//       create: (context) => ChatProvider(),
//       child: MaterialApp(
//         title: 'Beat Flirt Chat',
//         debugShowCheckedModeBanner: false,
//         theme: ThemeData(
//           colorScheme: ColorScheme.fromSeed(
//             seedColor: const Color(0xFFFF6B6B), // Beat Flirt red color
//             brightness: Brightness.light,
//           ),
//           useMaterial3: true,
//           appBarTheme: const AppBarTheme(
//             centerTitle: true,
//             elevation: 0,
//           ),
//           cardTheme: CardThemeData(
//             elevation: 2,
//             shape: RoundedRectangleBorder(
//               borderRadius: BorderRadius.circular(12),
//             ),
//           ),
//           inputDecorationTheme: InputDecorationTheme(
//             border: OutlineInputBorder(
//               borderRadius: BorderRadius.circular(25),
//             ),
//             contentPadding: const EdgeInsets.symmetric(
//               horizontal: 20,
//               vertical: 15,
//             ),
//           ),
//         ),
//         home: const ChatroomPage(),
//       ),
//     );
//   }
// }

// // ============================================================
// // MAIN ENTRY POINT
// // ============================================================

// void main() {
//   runApp(const BeatFlirtChatApp());
// }

// // ============================================================
// // EXPORTED TYPES FOR EASY ACCESS
// // ============================================================

// // /// Exported models for external use
// // export 'User', 'Message', 'Conversation', 'IceBreaker', 'LocationData',
// //     'NotificationSettings';

// // /// Exported enums
// // export 'UserType', 'MessageType', 'MessageStatus', 'AttachmentType',
// //     'ConversationType';

// // /// Exported services
// // export 'ChatApiService', 'ChatProvider', 'ApiResponse', 'PaginationInfo';
