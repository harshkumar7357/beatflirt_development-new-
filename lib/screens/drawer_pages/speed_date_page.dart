import '../../core/utils/custom_snackbar.dart';
import 'dart:async';
import 'dart:convert';

import 'package:beatflirt/Api_services/api_service.dart';
import 'package:beatflirt/model/speed_date_model.dart';
import 'package:beatflirt/single_user_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';

// import 'beat_single_user_profile_screen.dart';

const String _webBase = 'https://beatflirtevent.com/';
const String _apiBase = 'https://app.beatflirtevent.com/App';
const String _apiAssetBase = 'https://app.beatflirtevent.com/assets/';

String _webAsset(String path) => '$_webBase$path';

String _resolveMediaUrl(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return '';
  if (value.startsWith('http://') || value.startsWith('https://')) return value;
  if (value.startsWith('//')) return 'https:$value';
  if (value.startsWith('assets/')) return '$_webBase$value';
  if (value.startsWith('/assets/')) return '$_webBase${value.substring(1)}';
  if (value.startsWith('/')) return 'https://app.beatflirtevent.com$value';
  return '$_apiAssetBase$value';
}

bool _ok(dynamic status) => status?.toString() == '200';

String _s(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  final text = value.toString();
  return text.isEmpty ? fallback : text;
}

String _titleCase(String value) {
  if (value.isEmpty) return value;
  return value
      .split(RegExp(r'[_\s-]+'))
      .where((e) => e.isNotEmpty)
      .map((e) => e[0].toUpperCase() + e.substring(1).toLowerCase())
      .join(' ');
}

String _mediumDate(dynamic value) {
  final raw = _s(value);
  if (raw.isEmpty) return '';
  DateTime? date = DateTime.tryParse(raw);
  if (date == null && raw.contains('/')) {
    final parts = raw.split('/');
    if (parts.length >= 3) {
      final m = int.tryParse(parts[0]);
      final d = int.tryParse(parts[1]);
      final y = int.tryParse(parts[2]);
      if (m != null && d != null && y != null) date = DateTime(y, m, d);
    }
  }
  if (date == null) return raw;
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}

String _apiDate(DateTime date) {
  final mm = date.month.toString().padLeft(2, '0');
  final dd = date.day.toString().padLeft(2, '0');
  return '$mm/$dd/${date.year}';
}

List<String> _splitDates(String value) {
  if (value.trim().isEmpty) return <String>[];
  return value
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();
}

class SpeedDatePage extends StatefulWidget {
  const SpeedDatePage({
    super.key,
    this.api,
    this.accessToken,
    this.accessSign,
    this.loginUserId,
    this.membershipValue,
    this.autoCheckMembership = true,
    this.enforceMembershipLock = true,
    this.onOpenProfile,
    this.onOpenMembership,
  });

  final ApiService? api;
  final String? accessToken;
  final String? accessSign;
  final String? loginUserId;
  final String? membershipValue;
  final bool autoCheckMembership;

  /// Angular page shows real speed-date cards when membership storage is not "Yes".
  final bool enforceMembershipLock;

  final void Function(BuildContext context, SpeedDateItem item)? onOpenProfile;
  final VoidCallback? onOpenMembership;

  @override
  State<SpeedDatePage> createState() => _SpeedDatePageState();
}

class _SpeedDatePageState extends State<SpeedDatePage> {
  static const Color _lightBg = Color(0xFFFFF4FA);
  static const Color _primary = Color(0xFF1D042A);
  static const Color _maroon = Color(0xFF560827);
  static const Color _navy = Color(0xFF06032C);
  static const Color _pink = Color(0xFFE91E63);

  ApiService? _api;
  String _accessToken = '';
  String _accessSign = '';
  SpeedDateFilter _filter = const SpeedDateFilter();
  List<SpeedDateItem> _items = <SpeedDateItem>[];

  bool _booting = true;
  bool _loading = false;
  String? _error;
  String _loginUserId = '';
  String _membershipValue = '';
  int _tabIndex = 1; // 0 = post, 1 = all, 2 = mine

  // Post form state
  String _postType = 'private';
  final _postLocationController = TextEditingController();
  final _postDetailsController = TextEditingController();
  final _filterSearchController = TextEditingController();
  final _filterLocationController = TextEditingController();
  String _postLat = '';
  String _postLng = '';
  List<DateTime> _selectedDates = <DateTime>[DateTime.now()];
  String _selectedHour = '';
  String _selectedMinute = '';
  final Set<String> _postTypes = <String>{'couple_male_female_swingers'};
  Timer? _locationDebounce;
  List<dynamic> _locationSuggestions = <dynamic>[];
  bool _isSearchingLocation = false;
  final _postLocationFocusNode = FocusNode();

  bool get _cardsLocked =>
      widget.enforceMembershipLock && _membershipValue == 'Yes';

  @override
  void initState() {
    super.initState();
    _postLocationFocusNode.addListener(() {
      if (!_postLocationFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) {
            setState(() {
              _locationSuggestions = <dynamic>[];
            });
          }
        });
      }
    });
    _bootstrap();
  }

  @override
  void dispose() {
    _postLocationController.dispose();
    _postDetailsController.dispose();
    _filterSearchController.dispose();
    _filterLocationController.dispose();
    _locationDebounce?.cancel();
    _postLocationFocusNode.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          widget.accessToken ??
          prefs.getString('Access-Token') ??
          prefs.getString('access_token') ??
          prefs.getString('accessToken') ??
          prefs.getString('token') ??
          prefs.getString('auth_token') ??
          '';
      final sign =
          widget.accessSign ??
          prefs.getString('Access-Sign') ??
          prefs.getString('access_sign') ??
          prefs.getString('accessSign') ??
          prefs.getString('sign') ??
          '';
      _loginUserId =
          widget.loginUserId ??
          prefs.getString('user-id') ??
          prefs.getString('user_id') ??
          '';
      _membershipValue =
          widget.membershipValue ?? prefs.getString('membership') ?? '';
      _accessToken = token;
      _accessSign = sign;
      _api =
          widget.api ?? ApiService();

      if (widget.autoCheckMembership && token.isNotEmpty && sign.isNotEmpty) {
        final res = await _api!.checkLoginUserMembership(token: token);
        final membershipExpire = res['membership_expire']?.toString();
        if (membershipExpire != null) {
          _membershipValue = membershipExpire;
          await prefs.setString('membership', membershipExpire);
        }
      }

      if (!mounted) return;
      setState(() => _booting = false);
      await _loadSpeedDates();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _booting = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _loadSpeedDates() async {
    final api = _api;
    if (api == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await api.getSpeedDates(
        token: _accessToken,
        sign: _accessSign,
        filter: _filter,
      );
      if (!mounted) return;
      setState(() => _items = data);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    CustomSnackbar.show(
          'Notification',
          message,
          isError: false,
        );
  }

  void _changeTab(int index) {
    setState(() {
      _tabIndex = index;
      if (index == 1) _filter = _filter.copyWith(userType: 'other');
      if (index == 2) _filter = _filter.copyWith(userType: 'me');
    });
    if (index != 0) _loadSpeedDates();
  }

  Future<void> _openFilterSheet() async {
    _filterSearchController.text = _filter.searchKeyword;
    _filterLocationController.text = _filter.locationText;
    var draft = _filter;
    var resolvingLocation = false;

    final result = await showModalBottomSheet<SpeedDateFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> submit() async {
              setModalState(() => resolvingLocation = true);
              var lat = '0';
              var lng = '0';
              var city = '0';
              final locationText = _filterLocationController.text.trim();
              if (locationText.isNotEmpty) {
                try {
                  final locations = await locationFromAddress(locationText);
                  if (locations.isNotEmpty) {
                    lat = locations.first.latitude.toString();
                    lng = locations.first.longitude.toString();
                    city = locationText;
                  }
                } catch (_) {}
              }
              if (!mounted) return;
              Navigator.pop(
                context,
                draft.copyWith(
                  searchKeyword: _filterSearchController.text.trim(),
                  locationText: locationText,
                  lat: lat,
                  lng: lng,
                  city: city,
                ),
              );
            }

            Widget checkbox(String label, String value, Color dotColor) {
              final checked = draft.profileTypeArray.contains(value);
              return InkWell(
                onTap: () {
                  final next = List<String>.from(draft.profileTypeArray);
                  checked ? next.remove(value) : next.add(value);
                  setModalState(
                    () => draft = draft.copyWith(
                      profileTypeArray: next.toSet().toList(),
                    ),
                  );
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
                          v == true ? next.add(value) : next.remove(value);
                          setModalState(
                            () => draft = draft.copyWith(
                              profileTypeArray: next.toSet().toList(),
                            ),
                          );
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
                  borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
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
                        checkbox('Couples', 'Couple', Colors.red),
                        checkbox('Females', 'Female', Colors.pink),
                        checkbox('Males', 'Male', Colors.orange),
                        checkbox('Transgenders', 'Transgender', Colors.yellow),
                        const SizedBox(height: 8),
                        _filterTextField(
                          _filterSearchController,
                          'Search Username...',
                        ),
                        const SizedBox(height: 8),
                        _filterTextField(
                          _filterLocationController,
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
                                  style: TextStyle(fontWeight: FontWeight.w600),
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
      setState(() => _filter = result);
      await _loadSpeedDates();
    }
  }

  Widget _filterTextField(TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    if (_selectedDates.length >= 3) {
      _snack('You can select up to 3 dates', error: true);
      return;
    }
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
      builder: (context, child) => Theme(
        data: Theme.of(
          context,
        ).copyWith(colorScheme: const ColorScheme.light(primary: _maroon)),
        child: child!,
      ),
    );
    if (date == null) return;
    if (_selectedDates.any(
      (d) => d.year == date.year && d.month == date.month && d.day == date.day,
    )) {
      return;
    }
    setState(() => _selectedDates.add(date));
  }

  Future<void> _postSpeedDate() async {
    final api = _api;
    if (api == null) return;
    if (_selectedDates.isEmpty) {
      _snack('Please select date', error: true);
      return;
    }
    if (_postDetailsController.text.trim().isEmpty) {
      _snack('All field are required!', error: true);
      return;
    }
    if (_postType == 'virtual' &&
        (_selectedHour.isEmpty || _selectedMinute.isEmpty)) {
      _snack('All field are required!', error: true);
      return;
    }
    if ((_postType == 'private' || _postType == 'public') &&
        _postLocationController.text.trim().isEmpty) {
      _snack('All field are required!', error: true);
      return;
    }

    var location = _postLocationController.text.trim();
    var lat = _postLat;
    var lng = _postLng;
    if (location.isNotEmpty && (lat.isEmpty || lng.isEmpty)) {
      try {
        final positions = await locationFromAddress(location);
        if (positions.isNotEmpty) {
          lat = positions.first.latitude.toString();
          lng = positions.first.longitude.toString();
        }
      } catch (_) {}
    }

    final body = <String, dynamic>{
      'type': _postType,
      'select_date': _selectedDates.map(_apiDate).join(','),
      'lat': lat,
      'lng': lng,
      'location': location,
      'details': _postDetailsController.text.trim(),
      'start_time_hours': _selectedHour,
      'start_time_minuts': _selectedMinute,
      'couple_male_female_swingers':
          _postTypes.contains('couple_male_female_swingers') ? 1 : 0,
      'couple_female_female_swingers':
          _postTypes.contains('couple_female_female_swingers') ? 1 : 0,
      'couple_male_male_swingers':
          _postTypes.contains('couple_male_male_swingers') ? 1 : 0,
      'couple_male_swingers': _postTypes.contains('couple_male_swingers')
          ? 1
          : 0,
      'couple_female_swingers': _postTypes.contains('couple_female_swingers')
          ? 1
          : 0,
      'couple_transgender_swingers':
          _postTypes.contains('couple_transgender_swingers') ? 1 : 0,
    };

    setState(() => _loading = true);
    try {
      final message = await api.saveSpeedDate(
        token: _accessToken,
        sign: _accessSign,
        body: body,
      );
      _snack(message);
      setState(() {
        _tabIndex = 2;
        _filter = _filter.copyWith(userType: 'me');
        _postType = 'private';
        _selectedDates = <DateTime>[DateTime.now()];
        _selectedHour = '';
        _selectedMinute = '';
        _postLocationController.clear();
        _postDetailsController.clear();
        _postLat = '';
        _postLng = '';
        _postTypes
          ..clear()
          ..add('couple_male_female_swingers');
      });
      await _loadSpeedDates();
    } catch (e) {
      _snack(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _fetchLocationSuggestions(String query) async {
    final q = query.trim();
    if (q.length < 2) {
      setState(() {
        _locationSuggestions = <dynamic>[];
      });
      return;
    }
    setState(() {
      _isSearchingLocation = true;
    });
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json?input=${Uri.encodeQueryComponent(q)}&key=AIzaSyDTYoTj_UeBdzy9d3_-kNngDpwqQIzKDJk',
      );
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded['predictions'] is List) {
          setState(() {
            _locationSuggestions = decoded['predictions'];
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching suggestions: $e');
    } finally {
      setState(() {
        _isSearchingLocation = false;
      });
    }
  }

  Future<void> _deleteSpeedDate(SpeedDateItem item) async {
    final api = _api;
    if (api == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Speed Date'),
        content: const Text('Are you sure Want to delete?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _loading = true);
    try {
      final message = await api.deleteSpeedDate(
        token: _accessToken,
        sign: _accessSign,
        speedDateId: item.id,
      );
      _snack(message);
      await _loadSpeedDates();
    } catch (e) {
      _snack(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openProfile(SpeedDateItem item) {
    if (widget.onOpenProfile != null) {
      widget.onOpenProfile!(context, item);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BeatSingleUserProfileScreen(
          userId: item.userId,
          accessToken: widget.accessToken,
          accessSign: widget.accessSign,
          loginUserId: _loginUserId,
        ),
      ),
    );
  }

  void _showDetails(SpeedDateItem item) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Speed Date Details',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 14),
              _detailLine('Details:', item.details),
              _detailLine('Location:', item.formattedAddress),
              _detailLine('Date:', item.dateText),
              if (item.timeText.isNotEmpty) _detailLine('Time:', item.timeText),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _maroon,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Colors.black87, fontSize: 14),
          children: [
            TextSpan(
              text: '$label ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  void _showInfo(String type) {
    final text = switch (type) {
      'private' =>
        'You prefer the privacy of meeting your Date in a private environment such as your home or a hotel room.',
      'public' =>
        'You prefer to meet your Date somewhere public like a bar, restaurant or hotel lobby to start your encounter.',
      'virtual' =>
        'Meet new people online quickly and easily. For a one-to-one Date, connect with each other using our Beat Flirt Message with its video chat function. If you prefer to include more than one member in your Date, we recommend using our Live Stream function.',
      _ => '',
    };
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Information'),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: RichText(
          text: TextSpan(
            text: 'Speed Date ',
            style: const TextStyle(
              color: _primary,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
            children: [
              if (_items.isNotEmpty && _tabIndex != 0)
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
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Icon(Icons.arrow_back_ios_new, color: _primary, size: 20),
        ),
      ),
      backgroundColor: _lightBg,
      body: GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        behavior: HitTestBehavior.opaque,
        child: SafeArea(
          child: Stack(
            children: [
              RefreshIndicator(
                onRefresh: () =>
                    _tabIndex == 0 ? Future.value() : _loadSpeedDates(),
                color: _maroon,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _header(),
                    const SizedBox(height: 18),
                    _tabs(),
                    const SizedBox(height: 18),
                    if (_booting)
                      const Padding(
                        padding: EdgeInsets.only(top: 80),
                        child: Center(
                          child: CircularProgressIndicator(color: _maroon),
                        ),
                      )
                    else if (_error != null)
                      _errorBox(_error!)
                    else if (_tabIndex == 0)
                      _postForm()
                    else
                      _listContent(),
                  ],
                ),
              ),
              if (_loading && !_booting)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.04),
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
        //       text: 'Speed Date ',
        //       style: const TextStyle(color: _primary, fontSize: 26, fontWeight: FontWeight.w600),
        //       children: [
        //         if (_items.isNotEmpty && _tabIndex != 0)
        //           TextSpan(text: '(${_items.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        //       ],
        //     ),
        //   ),
        // ),
        if (_tabIndex != 0 && !_cardsLocked)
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
                placeholderBuilder: (_) =>
                    const Icon(Icons.filter_alt, color: _maroon, size: 20),
              ),
            ),
          ),
      ],
    );
  }

  Widget _tabs() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_maroon, _navy],
        ),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(child: _tabButton('Post Date', 0)),
          Expanded(child: _tabButton('All Dates', 1)),
          Expanded(child: _tabButton('My Dates', 2)),
        ],
      ),
    );
  }

  Widget _tabButton(String text, int index) {
    final selected = _tabIndex == index;
    return InkWell(
      onTap: () => _changeTab(index),
      borderRadius: BorderRadius.circular(25),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? _pink : Colors.transparent,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _postForm() {
    if (_cardsLocked) return _membershipBox();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 20)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _requiredLabel('Type'),
          _speedTypeRadios(),
          const SizedBox(height: 18),
          _requiredLabel('When'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ..._selectedDates.map(
                (d) => Chip(
                  label: Text(_apiDate(d)),
                  onDeleted: _selectedDates.length <= 1
                      ? null
                      : () => setState(() => _selectedDates.remove(d)),
                ),
              ),
              ActionChip(
                label: const Text('Select dates'),
                onPressed: _pickDate,
              ),
            ],
          ),
          if (_postType == 'virtual') ...[
            const SizedBox(height: 18),
            _requiredLabel('Start Time'),
            Row(
              children: [
                Expanded(
                  child: _timeDropdown(
                    'Hours',
                    _selectedHour,
                    List.generate(24, (i) => i.toString()),
                    (v) => setState(() => _selectedHour = v ?? ''),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _timeDropdown(
                    'Minutes',
                    _selectedMinute,
                    List.generate(
                      12,
                      (i) => (i * 5).toString().padLeft(2, '0'),
                    ),
                    (v) => setState(() => _selectedMinute = v ?? ''),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          _requiredLabel('With'),
          _withCheckboxes(),
          if (_postType != 'virtual') ...[
            const SizedBox(height: 18),
            _requiredLabel('Where'),
            TextField(
              controller: _postLocationController,
              focusNode: _postLocationFocusNode,
              decoration: _inputDecoration('Enter Location'),
              onChanged: (val) {
                if (_locationDebounce?.isActive ?? false) {
                  _locationDebounce!.cancel();
                }
                _locationDebounce = Timer(
                  const Duration(milliseconds: 500),
                  () {
                    _fetchLocationSuggestions(val);
                  },
                );
              },
            ),
            if (_isSearchingLocation)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _maroon,
                    ),
                  ),
                ),
              ),
            if (_locationSuggestions.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 4),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  clipBehavior: Clip.antiAlias,
                  elevation: 4,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade200),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: _locationSuggestions.map<Widget>((suggestion) {
                        final displayName =
                            suggestion['description']?.toString() ?? '';
                        final parts = displayName.split(',');
                        final mainText = parts.first.trim();
                        final secondaryText = parts.length > 1
                            ? parts.sublist(1).join(',').trim()
                            : '';

                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              title: Text(
                                mainText,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              subtitle: secondaryText.isNotEmpty
                                  ? Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        secondaryText,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    )
                                  : null,
                              onTap: () async {
                                FocusManager.instance.primaryFocus?.unfocus();
                                setState(() {
                                  _postLocationController.text = displayName;
                                  _locationSuggestions = <dynamic>[];
                                });
                                final placeId =
                                    suggestion['place_id']?.toString() ?? '';
                                if (placeId.isNotEmpty) {
                                  try {
                                    final detailsUri = Uri.parse(
                                      'https://maps.googleapis.com/maps/api/place/details/json?place_id=$placeId&fields=geometry&key=AIzaSyDTYoTj_UeBdzy9d3_-kNngDpwqQIzKDJk',
                                    );
                                    final res = await http.get(detailsUri);
                                    if (res.statusCode == 200) {
                                      final decoded = json.decode(res.body);
                                      final geometry =
                                          decoded['result']?['geometry'];
                                      final latVal =
                                          geometry?['location']?['lat']
                                              ?.toString();
                                      final lngVal =
                                          geometry?['location']?['lng']
                                              ?.toString();
                                      if (latVal != null && lngVal != null) {
                                        setState(() {
                                          _postLat = latVal;
                                          _postLng = lngVal;
                                        });
                                      }
                                    }
                                  } catch (e) {
                                    debugPrint(
                                      'Error getting Google Place Details: $e',
                                    );
                                  }
                                }
                              },
                            ),
                            if (suggestion != _locationSuggestions.last)
                              const Divider(
                                height: 1,
                                thickness: 1,
                                indent: 16,
                                endIndent: 16,
                              ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 18),
          _requiredLabel('Details'),
          TextField(
            controller: _postDetailsController,
            maxLines: 4,
            decoration: _inputDecoration('Leave a comment here'),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _postSpeedDate,
              style: ElevatedButton.styleFrom(
                backgroundColor: _maroon,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
              child: const Text(
                'Post Speed Date',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _requiredLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(
            color: _primary,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
          children: [
            TextSpan(text: text),
            const TextSpan(
              text: ' *',
              style: TextStyle(color: _pink),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _maroon),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: _maroon),
      ),
    );
  }

  Widget _speedTypeRadios() {
    Widget item(String label, String value) => InkWell(
      onTap: () => setState(() => _postType = value),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Radio<String>(
            value: value,
            groupValue: _postType,
            activeColor: _maroon,
            onChanged: (v) => setState(() => _postType = v ?? 'private'),
          ),
          Text(label),
          const SizedBox(width: 2),
          InkWell(
            onTap: () => _showInfo(value),
            child: const Icon(Icons.info_outline, size: 16, color: _maroon),
          ),
        ],
      ),
    );
    return Wrap(
      spacing: 8,
      children: [
        item('Private Place', 'private'),
        item('Public Place', 'public'),
        item('Virtual Date', 'virtual'),
      ],
    );
  }

  Widget _timeDropdown(
    String hint,
    String value,
    List<String> values,
    ValueChanged<String?> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: value.isEmpty ? null : value,
      decoration: _inputDecoration(hint),
      items: values
          .map((v) => DropdownMenuItem(value: v, child: Text(v)))
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _withCheckboxes() {
    const options = <String, String>{
      'couple_male_female_swingers': 'Couple F/M',
      'couple_female_female_swingers': 'Couple F/F',
      'couple_male_male_swingers': 'Couple M/M',
      'couple_male_swingers': 'Male',
      'couple_female_swingers': 'Female',
      'couple_transgender_swingers': 'Transgender',
    };
    const icons = <String, String>{
      'couple_male_female_swingers': 'assets/img/icon/female-male.png',
      'couple_female_female_swingers': 'assets/img/icon/female-female.png',
      'couple_male_male_swingers': 'assets/img/icon/male-male.png',
      'couple_male_swingers': 'assets/img/icon/male.png',
      'couple_female_swingers': 'assets/img/icon/female.png',
      'couple_transgender_swingers': 'assets/img/icon/transgender.png',
    };
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: options.entries.map((entry) {
        final checked = _postTypes.contains(entry.key);
        return InkWell(
          onTap: () => setState(
            () => checked
                ? _postTypes.remove(entry.key)
                : _postTypes.add(entry.key),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Checkbox(
                  value: checked,
                  activeColor: _maroon,
                  onChanged: (v) => setState(
                    () => v == true
                        ? _postTypes.add(entry.key)
                        : _postTypes.remove(entry.key),
                  ),
                ),
                CachedNetworkImage(
  imageUrl: _webAsset(icons[entry.key]!),
  width: 20,
                  height: 20,
                  errorWidget: (_, url, _) =>
                      const SizedBox(width: 20, height: 20),
),
                const SizedBox(width: 4),
                Text(entry.value),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _listContent() {
    if (_loading && _items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(50),
          child: CircularProgressIndicator(color: _maroon),
        ),
      );
    }
    if (_items.isEmpty) {
      return _noData(
        _filter.userType == 'me'
            ? 'No Speed Dates posted by you.'
            : 'No Record Found!',
      );
    }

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
            mainAxisExtent: _filter.userType == 'me' ? 430 : 455,
          ),
          itemBuilder: (context, index) {
            if (_cardsLocked) return _lockedCard();
            final item = _items[index];
            return _filter.userType == 'me'
                ? _mySpeedDateCard(item)
                : _speedDateCard(item);
          },
        );
      },
    );
  }

  Widget _speedDateCard(SpeedDateItem item) {
    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => _openProfile(item),
            child: _profileImage(item.primaryImage, size: 112),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: () => _openProfile(item),
            child: Text(
              item.username,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (item.showAge && item.age.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Age ${item.age}',
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ],
          const SizedBox(height: 10),
          Expanded(child: _speedDetails(item)),
          InkWell(
            onTap: () => _showDetails(item),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _pink,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'View Details',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mySpeedDateCard(SpeedDateItem item) {
    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        children: [
          _profileImage(item.primaryImage, size: 112),
          const SizedBox(height: 10),
          Text(
            item.username,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(child: _speedDetails(item)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: () => _showDetails(item),
                child: const Text(
                  'Details',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _deleteSpeedDate(item),
                icon: const Icon(Icons.delete, color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _speedDetails(SpeedDateItem item) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (item.showLocation && item.formattedAddress.isNotEmpty)
          _infoLine(Icons.location_on, item.formattedAddress),
        _infoLine(Icons.place, item.placeType),
        if (item.dateText.isNotEmpty)
          _infoLine(Icons.calendar_today, item.dateText),
        if (item.timeText.isNotEmpty)
          _infoLine(Icons.access_time, item.timeText),
      ],
    );
  }

  Widget _infoLine(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 17),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
    borderRadius: BorderRadius.circular(20),
    gradient: const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [_maroon, _navy],
    ),
    boxShadow: const [
      BoxShadow(
        color: Color(0x4D000000),
        blurRadius: 36,
        offset: Offset(0, 18),
      ),
    ],
  );

  Widget _profileImage(String raw, {required double size}) {
    final url = _resolveMediaUrl(raw);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _pink, width: 4),
        color: Colors.white,
      ),
      clipBehavior: Clip.antiAlias,
      child: url.isEmpty
          ? const Icon(Icons.person, color: _maroon, size: 54)
          : CachedNetworkImage(
  imageUrl: url,
  fit: BoxFit.cover,
              errorWidget: (_, url, _) =>
                  const Icon(Icons.person, color: _maroon, size: 54),
),
    );
  }

  Widget _lockedCard() {
    return InkWell(
      onTap: _showMembershipDialog,
      child: Container(
        decoration: _cardDecoration(),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CachedNetworkImage(
  imageUrl: _webAsset('assets/img/lock.png'),
  width: 58,
              height: 90,
              fit: BoxFit.contain,
              errorWidget: (_, url, _) =>
                  const Icon(Icons.lock, color: Colors.white, size: 58),
),
            const SizedBox(height: 12),
            const Text(
              'Upgrade to view',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _membershipBox() {
    return Container(
      decoration: _cardDecoration(),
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
            style: TextStyle(color: Colors.white, fontSize: 15),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _maroon,
              foregroundColor: Colors.white,
            ),
            onPressed:
                widget.onOpenMembership ??
                () => Navigator.pushNamed(context, '/membership'),
            child: const Text('Purchase'),
          ),
        ],
      ),
    );
  }

  void _showMembershipDialog() {
    showDialog<void>(
      context: context,
      builder: (_) =>
          Dialog(backgroundColor: Colors.transparent, child: _membershipBox()),
    );
  }

  Widget _noData(String text) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 30),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 80),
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
            child: const Icon(Icons.event_busy, size: 62, color: _maroon),
          ),
          const SizedBox(height: 25),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _primary,
              fontWeight: FontWeight.w600,
              fontSize: 22,
            ),
          ),
        ],
      ),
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
          const Icon(Icons.error_outline, color: Colors.red, size: 42),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black87),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: _loadSpeedDates,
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
}
