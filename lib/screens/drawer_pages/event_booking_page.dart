
import '../../core/utils/custom_snackbar.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'events_party_page.dart';

/// Beat Flirt Event Details / Booking page ported from:
/// https://beatflirtevent.com/event-details?event_id=NDE%3D
///
/// Required pubspec dependencies:
///   http: ^1.2.2
///   image_picker: ^1.1.2
///
/// Usage:
///   Navigator.push(context, MaterialPageRoute(
///     builder: (_) => BeatFlirtEventDetailsPage(
///       encodedEventId: 'NDE=', // or pass eventId: '41'
///       authHeadersBuilder: () async => {
///         'Access-Token': accessToken,
///         'Access-Sign': accessSign,
///       },
///     ),
///   ));
///
/// APIs integrated from the Angular page:
/// - POST /events/get_single_events
/// - GET  /user/me
/// - GET  /auth/getCountry
/// - POST /auth/getState
/// - POST /auth/getCity
/// - GET  /events/get_payment_type
/// - POST /events/check_promo
/// - POST /upload/imageupload
/// - GET  /membership/check_username_membership/{username}
/// - GET  /membership/check_single_username_membership/{username}
/// - GET  /membership/check_couple_username_membership/{username}
/// - POST /payment/book_event
/// - GET  /auth/event_terms_condition

typedef BeatFlirtAuthHeadersBuilder = Future<Map<String, String>> Function();
typedef BeatFlirtResultCallback = void Function(Map<String, dynamic> response);

class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({
    super.key,
    this.eventId,
    this.encodedEventId,
    this.authHeadersBuilder,
    this.onPaymentSuccess,
    this.onPaymentFailed,
    this.onBack,
    this.apiBaseUrl = 'https://app.beatflirtevent.com/App',
  }) : assert(
         eventId != null || encodedEventId != null,
         'Pass eventId or encodedEventId',
       );

  final String? eventId;
  final String? encodedEventId;
  final String apiBaseUrl;
  final BeatFlirtAuthHeadersBuilder? authHeadersBuilder;
  final BeatFlirtResultCallback? onPaymentSuccess;
  final BeatFlirtResultCallback? onPaymentFailed;
  final VoidCallback? onBack;

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late final BeatFlirtApi _api;
  final ImagePicker _picker = ImagePicker();
  final ScrollController _scroll = ScrollController();
  final GlobalKey _roomPackagesKey = GlobalKey();
  final _paymentFormKey = GlobalKey<FormState>();

  final Color _primary = const Color(0xFF381522);
  final Color _pink = const Color(0xFFFF0068);
  final Color _softBg = const Color(0xFFF8F1F4);

  bool _loading = true;
  bool _busy = false;
  String? _error;

  late String _eventId;
  Map<String, dynamic>? _event;
  Map<String, dynamic>? _user;
  List<RoomPackage> _rooms = <RoomPackage>[];
  List<AdditionalNight> _additionalNights = <AdditionalNight>[];
  List<PaymentType> _paymentTypes = <PaymentType>[];
  List<Map<String, dynamic>> _countries = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _states = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _cities = <Map<String, dynamic>>[];

  bool _joinMember = false;
  bool _memberConfirmed = false;
  bool _descriptionExpanded = false;
  bool _showReview = false;
  bool _acceptedTerms = false;
  bool _promoApplied = false;

  String _profileType = '';
  String _imageUrl = '';
  String _eventPrice = '0';
  String _promoCodeId = '0';
  String _promoDiscount = '0';
  String _promoDiscountType = '';
  String _appliedPromoCode = '';

  double _primaryMembershipDiscount = 0;
  double _membershipDiscount = 0;
  double _subTotal = 0;
  double _total = 0;
  double _totalRoomPrice = 0;
  double _totalAdditionalNightPrice = 0;
  double _finalSubTotal = 0;
  double _finalTotal = 0;
  double _totalPaidAmount = 0;
  double _downPayment = 0;
  double _downPaymentTotal = 0;
  double _partialPaymentFee = 0;

  PaymentType? _selectedPaymentType;
  int _partialInstallments = 1;
  bool _partialPaymentAllowed = false;
  bool _partialPaymentDateError = false;

  final _primaryMember = MemberInput();
  final _partner = MemberInput();
  final List<MemberInput> _singleGuests = <MemberInput>[];
  final List<CoupleInput> _coupleGuests = <CoupleInput>[];

  final TextEditingController _promoCtrl = TextEditingController();

  final TextEditingController _cardNumber = TextEditingController();
  final TextEditingController _cardCode = TextEditingController();
  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _middleName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _address1 = TextEditingController();
  final TextEditingController _address2 = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _pinCode = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  String? _billingCountryId;
  String? _billingStateId;
  String? _billingMonth;
  String? _billingYear;

  List<Map<String, dynamic>> _bookingUsers = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _roomUserArray = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> _addRoomUserList = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _infoRoomArray = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> _addAdditionalNightList = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _addPartialPaymentList = <Map<String, dynamic>>[];

  int get _currentYear => DateTime.now().year;

  @override
  void initState() {
    super.initState();
    _api = BeatFlirtApi(
      baseUrl: widget.apiBaseUrl,
      authHeadersBuilder: widget.authHeadersBuilder,
    );
    _eventId = widget.eventId ?? _decodeBase64(widget.encodedEventId!);
    unawaited(_initialLoad());
  }

  @override
  void dispose() {
    _scroll.dispose();
    _primaryMember.dispose();
    _partner.dispose();
    for (final g in _singleGuests) {
      g.dispose();
    }
    for (final g in _coupleGuests) {
      g.dispose();
    }
    _promoCtrl.dispose();
    _cardNumber.dispose();
    _cardCode.dispose();
    _firstName.dispose();
    _middleName.dispose();
    _lastName.dispose();
    _address1.dispose();
    _address2.dispose();
    _city.dispose();
    _pinCode.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _initialLoad() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait<dynamic>([
        _api.get('/auth/getCountry'),
        _api.get('/events/get_payment_type'),
        _api.post('/events/get_single_events', {'event_id': _eventId}),
      ]);

      final countryRes = results[0] as Map<String, dynamic>;
      final paymentRes = results[1] as Map<String, dynamic>;
      final eventRes = results[2] as Map<String, dynamic>;

      if (_isOk(countryRes)) {
        _countries = _asMapList(countryRes['data']);
      }
      if (_isOk(paymentRes)) {
        _paymentTypes = _asMapList(
          paymentRes['data'],
        ).map(PaymentType.fromJson).toList();
      } else if (_requiresToken(paymentRes)) {
        _error = paymentRes['message']?.toString();
      }

      if (_isOk(eventRes)) {
        _event = _asMap(eventRes['data']);
        _eventPrice = _s(_event?['event_price'], fallback: '0');
        _rooms = _asMapList(
          _asMap(eventRes['room_list'])['data'],
        ).map(RoomPackage.fromJson).toList();
        _additionalNights = _asMapList(
          eventRes['additional_night'],
        ).map(AdditionalNight.fromJson).toList();

        final me = await _api.get('/user/me');
        if (_isOk(me)) {
          _user = _asMap(me['data']);
          _profileType = _s(_user?['profile_type']);
          _imageUrl = _s(_user?['image_url']);
          _prefillUser();
        } else if (_requiresToken(me)) {
          _error = me['message']?.toString();
        }
      } else {
        _error =
            eventRes['message']?.toString() ?? 'Unable to load event details';
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _prefillUser() {
    final u = _user ?? const <String, dynamic>{};
    _primaryMember.fullName.text = _s(
      u['full_name'],
      fallback: _s(u['single_full_name']),
    );
    _primaryMember.username.text = _s(u['username']);
    _primaryMember.email.text = _s(u['email']);
    _primaryMember.mobile.text = _s(u['mobile']);
    _primaryMember.idProof = _s(u['id_proof']);

    _partner.fullName.text = _s(
      u['full_name1'],
      fallback: _s(u['single_full_name1']),
    );
    _partner.username.text = _s(u['username1'], fallback: _s(u['username']));
    _partner.email.text = _s(u['email1'], fallback: _s(u['email']));
    _partner.mobile.text = _s(u['mobile1']);
    _partner.idProof = _s(u['id_proof1']);
  }

  Future<void> _refreshEvent() async {
    final res = await _api.post('/events/get_single_events', {
      'event_id': _eventId,
    });
    if (_isOk(res)) {
      setState(() {
        _event = _asMap(res['data']);
        _eventPrice = _s(_event?['event_price'], fallback: '0');
        _rooms = _asMapList(
          _asMap(res['room_list'])['data'],
        ).map(RoomPackage.fromJson).toList();
        _additionalNights = _asMapList(
          res['additional_night'],
        ).map(AdditionalNight.fromJson).toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'Parties And Events',
              style: TextStyle(
                color: Colors.black,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _s(_event?['event_name'], fallback: 'Event Details'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.black.withValues(alpha: 0.6),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: Colors.black),
        ),
        centerTitle: true,
      ),
      backgroundColor: _softBg,
      body: SafeArea(
        child: RefreshIndicator(
          color: _pink,
          onRefresh: _initialLoad,
          child: CustomScrollView(
            controller: _scroll,
            slivers: [
              // SliverToBoxAdapter(child: _heroHeader()),
              if (_loading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null && _event == null)
                SliverFillRemaining(child: _errorView())
              else
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 980;
                        final content = _showReview
                            ? _reviewSection()
                            : _bookingSection(wide);
                        if (!wide) return content;
                        return content;
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_primary, const Color(0xFF12060C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Parties And Events',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: .2,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _s(_event?['event_name'], fallback: 'Event Details'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: .12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: widget.onBack ?? () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
                label: const Text('Back'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline, size: 48, color: _primary),
            const SizedBox(height: 12),
            Text(_error ?? 'Something went wrong', textAlign: TextAlign.center),
            const SizedBox(height: 14),
            ElevatedButton(onPressed: _initialLoad, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }

  Widget _bookingSection(bool wide) {
    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _eventCard(),
        const SizedBox(height: 16),
        _memberGenerationCard(),
      ],
    );

    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(key: _roomPackagesKey, child: _roomPackagesCard()),
        const SizedBox(height: 16),
        _additionalNightCard(),
        const SizedBox(height: 16),
        _paymentAndSummaryCard(),
      ],
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: left),
                  const SizedBox(width: 18),
                  Expanded(flex: 5, child: right),
                ],
              )
            : Column(children: [left, const SizedBox(height: 16), right]),
      ),
    );
  }

  Widget _eventCard() {
    final event = _event ?? const <String, dynamic>{};
    final desc = _stripHtml(_s(event['event_description']));
    final showToggle = desc.length > 250;
    final text = !_descriptionExpanded && showToggle
        ? '${desc.substring(0, 250)}...'
        : desc;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: double.infinity,
              height: 220,
              child: _networkImage(_s(event['event_image']), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            _s(event['event_name'], fallback: 'Event'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Wrap(
            runSpacing: 8,
            spacing: 10,
            children: [
              _pill(
                Icons.calendar_month,
                '${_formatDate(_s(event['event_from_date']))}  ${_formatTime(_s(event['event_from_time']))}',
              ),
              _pill(
                Icons.event_available,
                '${_formatDate(_s(event['event_to_date']))}  ${_formatTime(_s(event['event_to_time']))}',
              ),
              if (_s(event['formatted_address']).isNotEmpty)
                _pill(
                  Icons.location_on_outlined,
                  _s(event['formatted_address']),
                ),
              if (_s(event['event_email']).isNotEmpty)
                _pill(
                  Icons.email_outlined,
                  'contacted by: ${_s(event['event_email'])}',
                ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Description',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            style: const TextStyle(
              fontSize: 15,
              height: 1.45,
              color: Color(0xFF333333),
            ),
          ),
          if (showToggle)
            TextButton(
              onPressed: () =>
                  setState(() => _descriptionExpanded = !_descriptionExpanded),
              child: Text(
                _descriptionExpanded ? 'Show Less...' : 'Show More...',
                style: TextStyle(color: _primary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _memberGenerationCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                activeColor: _pink,
                value: _joinMember,
                onChanged: (value) async {
                  setState(() {
                    _joinMember = value ?? false;
                    _memberConfirmed = false;
                    if (!_joinMember) {
                      _primaryMembershipDiscount = 0;
                    }
                  });
                  if (_joinMember) {
                    _prefillUser();
                    await _checkPrimaryMembership(_primaryMember.username.text);
                    await _refreshEvent();
                  } else {
                    _rebuildMembersAndTotals(silent: true);
                  }
                },
              ),
              Expanded(
                child: Text(
                  'Click here to generate your information',
                  style: TextStyle(
                    color: _primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (_joinMember) ...[
            const Divider(height: 24),
            _sectionTitle('Member Details'),
            _memberForm(
              _primaryMember,
              title: 'Primary Member',
              canCheckMembership: true,
              onCheck: () =>
                  _checkPrimaryMembership(_primaryMember.username.text),
              isUsernameEditable: false,
              readOnly: _memberConfirmed,
            ),
            if (_profileType == 'couple')
              _memberForm(
                _partner,
                title: 'Partner Member',
                canCheckMembership: false,
                readOnly: _memberConfirmed,
              ),
            const SizedBox(height: 10),
          ],
          _guestAdder(),
          const SizedBox(height: 14),
          Center(
            child: _memberConfirmed
                ? ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.black,
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                        side: const BorderSide(color: Colors.black, width: 1.5),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: .3,
                      ),
                    ),
                    onPressed: () {
                      setState(() {
                        _memberConfirmed = false;
                      });
                    },
                    icon: const Icon(Icons.edit_outlined, color: Colors.black),
                    label: const Text('EDIT DETAILS'),
                  )
                : ElevatedButton.icon(
                    style: _pinkButtonStyle(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    onPressed: () => _rebuildMembersAndTotals(confirm: true),
                    icon: const Icon(Icons.person_add_alt_1),
                    label: const Text('GENERATE / UPDATE DETAILS'),
                  ),
          ),
          if (_memberConfirmed)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Member added successfully. Please add user in room.',
                style: TextStyle(color: Colors.green.shade700),
              ),
            ),
        ],
      ),
    );
  }

  Widget _guestAdder() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Additional Guests'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.black,
                side: const BorderSide(color: Colors.black, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onPressed: _memberConfirmed || _singleGuests.length >= 5
                  ? null
                  : () => setState(() => _singleGuests.add(MemberInput())),
              icon: const Icon(Icons.person_add_outlined),
              label: const Text('Add Single Guest'),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.black,
                side: const BorderSide(color: Colors.black, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onPressed: _memberConfirmed || _coupleGuests.length >= 5
                  ? null
                  : () => setState(() => _coupleGuests.add(CoupleInput())),
              icon: const Icon(Icons.people_alt_outlined),
              label: const Text('Add Couple Guest'),
            ),
          ],
        ),
        for (int i = 0; i < _singleGuests.length; i++)
          _dismissiblePanel(
            title: 'Single Guest ${i + 1}',
            onRemove: _memberConfirmed
                ? null
                : () {
                    setState(() => _singleGuests.removeAt(i).dispose());
                    _rebuildMembersAndTotals(silent: true);
                  },
            child: _memberForm(
              _singleGuests[i],
              title: null,
              canCheckMembership: true,
              onCheck: () => _checkSingleGuestMembership(_singleGuests[i], i),
              readOnly: _memberConfirmed,
            ),
          ),
        for (int i = 0; i < _coupleGuests.length; i++)
          _dismissiblePanel(
            title: 'Couple Guest ${i + 1}',
            onRemove: _memberConfirmed
                ? null
                : () {
                    setState(() => _coupleGuests.removeAt(i).dispose());
                    _rebuildMembersAndTotals(silent: true);
                  },
            child: Column(
              children: [
                _memberForm(
                  _coupleGuests[i].first,
                  title: 'Guest 1',
                  canCheckMembership: true,
                  onCheck: () =>
                      _checkCoupleGuestMembership(_coupleGuests[i], i),
                  readOnly: _memberConfirmed,
                ),
                _memberForm(
                  _coupleGuests[i].second,
                  title: 'Guest 2',
                  canCheckMembership: false,
                  readOnly: _memberConfirmed,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _memberForm(
    MemberInput input, {
    String? title,
    bool canCheckMembership = false,
    Future<void> Function()? onCheck,
    bool isUsernameEditable = true,
    bool readOnly = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final two = constraints.maxWidth > 560;
              final fields = <Widget>[
                _field(
                  input.fullName,
                  'Full Name',
                  icon: Icons.badge_outlined,
                  readOnly: readOnly,
                ),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        input.username,
                        'Username',
                        icon: Icons.alternate_email,
                        readOnly: readOnly || !isUsernameEditable,
                      ),
                    ),
                    if (canCheckMembership) ...[
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: 'Check membership',
                        onPressed: readOnly ? null : onCheck,
                        icon: const Icon(Icons.verified_user_outlined),
                      ),
                    ],
                  ],
                ),
                _field(
                  input.email,
                  'Email',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  readOnly: readOnly,
                ),
                _field(
                  input.mobile,
                  'Mobile',
                  icon: Icons.phone_android,
                  keyboardType: TextInputType.phone,
                  readOnly: readOnly,
                ),
              ];
              if (!two) {
                return Column(
                  children: fields
                      .map(
                        (w) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: w,
                        ),
                      )
                      .toList(),
                );
              }
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: fields[0]),
                      const SizedBox(width: 10),
                      Expanded(child: fields[1]),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: fields[2]),
                      const SizedBox(width: 10),
                      Expanded(child: fields[3]),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  input.idProof.isEmpty
                      ? 'No ID proof uploaded'
                      : 'ID proof: ${input.idProof}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: input.idProof.isEmpty
                        ? Colors.red.shade400
                        : Colors.green.shade700,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: readOnly ? null : () => _pickAndUpload(input),
                icon: Icon(
                  Icons.upload_file,
                  color: readOnly ? Colors.grey : Colors.black,
                ),
                label: Text(
                  'Upload ID',
                  style: TextStyle(
                    color: readOnly ? Colors.grey : Colors.black,
                  ),
                ),
              ),
            ],
          ),
          if (input.membershipDiscount > 0)
            Text(
              'Beat Flirt member discount: ${_money(input.membershipDiscount)}',
              style: TextStyle(color: Colors.green.shade700),
            ),
        ],
      ),
    );
  }

  Widget _dismissiblePanel({
    required String title,
    required Widget child,
    VoidCallback? onRemove,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFBFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withValues(alpha: .08)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              if (onRemove != null)
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(Icons.close, color: Colors.red),
                ),
            ],
          ),
          child,
        ],
      ),
    );
  }

  Widget _roomPackagesCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: _sectionTitle('Choose Your Beat Flirt Package'),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.swipe_outlined, size: 20, color: _pink),
                  const SizedBox(width: 4),
                  Text(
                    'Swipe',
                    style: TextStyle(
                      color: _pink,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_rooms.isEmpty)
            const Text('No room/package options available.')
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: _rooms.map((room) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12, bottom: 4),
                    child: SizedBox(
                      width: 290,
                      child: _roomRow(room),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _roomRow(RoomPackage room) {
    final qty = room.qty;
    final amount = qty * (room.price + room.fee);
    final assigned = _addRoomUserList
        .where((u) => _s(u['room_id']) == room.id)
        .toList();
    final capacity = math.max(0, qty * room.roomAvailable);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withValues(alpha: .08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: SizedBox(
              width: double.infinity,
              height: 140,
              child: _networkImage(room.roomImage, fit: BoxFit.cover),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        room.roomName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _qtyStepper(
                      qty: qty,
                      onChanged: (v) => _changeRoomQty(room, v),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _stripHtml(room.fullDescription),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Price ${_money(room.price)}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    Text(
                      'Fee ${_money(room.fee)}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    Text(
                      'Total ${_money(amount)}',
                      style: TextStyle(
                        color: _pink,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (qty > 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          'Assign guests (${assigned.length}/$capacity)',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (assigned.isEmpty) ...[
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '* Please select at least one',
                            style: TextStyle(
                              color: _pink,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.visible,
                            softWrap: true,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_roomUserArray.isEmpty)
                    Text(
                      'Generate member/guest information first.',
                      style: TextStyle(
                        color: Colors.red.shade500,
                        fontSize: 11,
                      ),
                    )
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _roomUserArray.map((guest) {
                        final username = _s(guest['username']);
                        final fullName = _s(guest['full_name']);
                        final email = _s(guest['email']);
                        final mobile = _s(guest['mobile']);
                        final selected = _addRoomUserList.any(
                          (u) =>
                              _s(u['username']) == username &&
                              _s(u['full_name']) == fullName &&
                              _s(u['email']) == email &&
                              _s(u['mobile']) == mobile &&
                              _s(u['room_id']) == room.id,
                        );
                        final usedElsewhere = _addRoomUserList.any(
                          (u) =>
                              _s(u['username']) == username &&
                              _s(u['full_name']) == fullName &&
                              _s(u['email']) == email &&
                              _s(u['mobile']) == mobile &&
                              _s(u['room_id']) != room.id,
                        );
                        final disabled =
                            !selected &&
                            (usedElsewhere || assigned.length >= capacity);
                        return FilterChip(
                          selectedColor: _pink.withValues(alpha: .18),
                          checkmarkColor: _pink,
                          selected: selected,
                          label: Text(
                            username.isEmpty
                                ? _s(guest['full_name'], fallback: 'Guest')
                                : '$username (${_s(guest['full_name'])})',
                            style: const TextStyle(fontSize: 11),
                          ),
                          onSelected: disabled
                              ? null
                              : (value) => value
                                    ? _addRoomUser(room, guest)
                                    : _removeRoomUser(room, guest),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _additionalNightCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Select Additional Room Night Options'),
          const SizedBox(height: 4),
          const Text(
            'Quantity will remain the same as added to the event.',
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
          const SizedBox(height: 12),
          if (_additionalNights.isEmpty)
            const Text('No additional nights available.')
          else
            for (int i = 0; i < _additionalNights.length; i++)
              _additionalNightRow(_additionalNights[i], i),
        ],
      ),
    );
  }

  Widget _additionalNightRow(AdditionalNight night, int index) {
    final event = _event ?? const <String, dynamic>{};
    final price = _toDouble(event['additional_room_night_price']);
    final fee = _toDouble(event['additional_room_night_fee']);
    final amount = night.qty * (price + fee);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black.withValues(alpha: .08)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      night.day,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatDate(night.date),
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _qtyStepper(
                qty: night.qty,
                onChanged: (v) => _changeAdditionalNightQty(night, index, v),
              ),
            ],
          ),
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Price ${_money(price)}  •  Fee ${_money(fee)}',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
              Text(
                _money(amount),
                style: TextStyle(
                  color: _pink,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _paymentAndSummaryCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Select Payment Type'),
          const SizedBox(height: 10),
          if (_paymentTypes.isEmpty)
            const Text('No payment types available.')
          else
            Column(
              children: _paymentTypes.map((p) {
                final selected = _selectedPaymentType?.id == p.id;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(
                      color: selected ? Colors.black : Colors.black12,
                      width: selected ? 1.5 : 1.0,
                    ),
                  ),
                  color: selected ? Colors.black.withValues(alpha: 0.04) : Colors.transparent,
                  clipBehavior: Clip.antiAlias,
                  child: RadioListTile<String>(
                    title: Text(
                      p.paymentName,
                      style: TextStyle(
                        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                        color: selected ? Colors.black : Colors.black87,
                      ),
                    ),
                    value: p.id,
                    groupValue: _selectedPaymentType?.id,
                    activeColor: Colors.black,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    onChanged: (_) => _selectPaymentType(p),
                  ),
                );
              }).toList(),
            ),
          if (_selectedPaymentType != null) _partialPaymentPanel(),
          const SizedBox(height: 18),
          _sectionTitle('Order Summary'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _field(_promoCtrl, 'Promo Code', compact: true)),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _promoApplied ? null : _checkPromo,
                style: _darkButtonStyle(),
                child: const Text('Apply'),
              ),
              if (_promoApplied) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _removePromoCode,
                  child: const Text('Remove'),
                ),
              ],
            ],
          ),
          if (_appliedPromoCode.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _appliedPromoCode,
                style: TextStyle(color: Colors.green.shade700, fontSize: 12),
              ),
            ),
          const SizedBox(height: 14),
          _summaryLine('Sub Total', _money(_subTotal)),
          _summaryLine(
            'Membership Discount',
            '-${_money(_membershipDiscount)}',
          ),
          _summaryLine(
            'Voucher Discount',
            '-${_money(_toDouble(_promoDiscount))}',
          ),
          const Divider(height: 24),
          _summaryLine('Total', _money(_total), big: true),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: _pinkButtonStyle(
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              onPressed: _paymentBuy,
              child: const Text('BUY TICKET'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _partialPaymentPanel() {
    final p = _selectedPaymentType!;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Partial Payment Schedule',
            style: TextStyle(color: _primary, fontWeight: FontWeight.w800),
          ),
          if (_partialPaymentDateError)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Partial payment is only available for bookings made at least 1 month before the event.',
                style: TextStyle(color: Colors.red.shade600),
              ),
            ),
          if (_partialPaymentAllowed) ...[
            if (p.paymentType != '100')
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: DropdownButtonFormField<int>(
                  initialValue: _partialInstallments,
                  decoration: InputDecoration(
                    labelText: 'Installments',
                    labelStyle: const TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                      borderSide: const BorderSide(color: Colors.black26, width: 1.0),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                      borderSide: const BorderSide(color: Colors.black26, width: 1.0),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                      borderSide: const BorderSide(color: Colors.black, width: 1.4),
                    ),
                  ),
                  items: List.generate(5, (i) => i + 1)
                      .map(
                        (n) => DropdownMenuItem(
                          value: n,
                          child: Text('$n Installments'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => _changePartialPaymentQty(v ?? 1, p),
                ),
              ),
            const SizedBox(height: 10),
            Text('${p.paymentType}% of total amount. ${p.paymentDescription}'),
            const SizedBox(height: 8),
            _summaryLine('Down Payment', _money(_downPayment)),
            _summaryLine('Tax/Fee', _money(_partialPaymentFee)),
            _summaryLine('Total Due Now', _money(_downPaymentTotal), big: true),
          ],
        ],
      ),
    );
  }

  Widget _reviewSection() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => setState(() => _showReview = false),
                        icon: const Icon(Icons.arrow_back),
                      ),
                      const Text(
                        'Review Your Booking',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _reviewTable(),
                  if (_addAdditionalNightList.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const Text(
                      'Additional Nights',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    for (final n in _addAdditionalNightList)
                      _summaryLine(
                        '${_s(n['day'])} ${_formatDate(_s(n['date']))} x${_s(n['qty'])}',
                        _money(_toDouble(n['amount'])),
                      ),
                  ],
                  const Divider(height: 28),
                  _summaryLine('Total Guests', '${_bookingUsers.length}'),
                  _summaryLine('Total Room Price', _money(_totalRoomPrice)),
                  _summaryLine(
                    'Additional Nights Total',
                    _money(_totalAdditionalNightPrice),
                  ),
                  _summaryLine('Sub Total', _money(_finalSubTotal)),
                  _summaryLine(
                    'Membership Discount',
                    '-${_money(_membershipDiscount)}',
                  ),
                  _summaryLine(
                    'Voucher Discount',
                    '-${_money(_toDouble(_promoDiscount))}',
                  ),
                  const Divider(height: 28),
                  _summaryLine('Total Amount', _money(_finalTotal), big: true),
                  _summaryLine('Pay Now', _money(_totalPaidAmount), big: true),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Checkbox(
                        activeColor: _pink,
                        value: _acceptedTerms,
                        onChanged: (v) =>
                            setState(() => _acceptedTerms = v ?? false),
                      ),
                      Expanded(
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text('I accept the '),
                            InkWell(
                              onTap: _readTerms,
                              child: Text(
                                'terms and conditions',
                                style: TextStyle(
                                  color: _pink,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: _pinkButtonStyle(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onPressed: _acceptedTerms
                          ? _showPaymentDialog
                          : () => _snack(
                              'Please accept terms and conditions',
                              error: true,
                            ),
                      child: const Text('CONTINUE TO PAYMENT'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reviewTable() {
    if (_infoRoomArray.isEmpty) return const Text('No rooms selected.');
    return Column(
      children: _infoRoomArray.map((r) {
        final roomId = _s(r['room_id']);
        final assigned = _addRoomUserList.where((u) => _s(u['room_id']) == roomId).toList();

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.black.withValues(alpha: .08)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: Text(
                      'x${_s(r['qty'])}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Text(
                      _s(r['room_name']),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(_money(_toDouble(r['price']))),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(_money(_toDouble(r['fee']))),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      _money(_toDouble(r['amount'])),
                      textAlign: TextAlign.end,
                      style: TextStyle(color: _pink, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              if (assigned.isNotEmpty) ...[
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Container(
                    width: 550,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      border: Border.all(color: Colors.grey.shade200),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Row(
                            children: const [
                              Expanded(flex: 3, child: Text('Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.black54))),
                              Expanded(flex: 3, child: Text('Username', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.black54))),
                              Expanded(flex: 4, child: Text('Email', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.black54))),
                              Expanded(flex: 2, child: Text('ID Proof', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.black54), textAlign: TextAlign.center)),
                            ],
                          ),
                        ),
                        const Divider(height: 8),
                        ...assigned.map((u) {
                          final proofUrl = _resolveImageUrl(_s(u['id_proof']));
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6.0),
                            child: Row(
                              children: [
                                Expanded(flex: 3, child: Text(_s(u['full_name']), style: const TextStyle(fontSize: 11))),
                                Expanded(flex: 3, child: Text(_s(u['username']), style: const TextStyle(fontSize: 11))),
                                Expanded(flex: 4, child: Text(_s(u['email']), style: const TextStyle(fontSize: 11))),
                                Expanded(
                                  flex: 2,
                                  child: Center(
                                    child: proofUrl.isEmpty
                                        ? const Text('N/A', style: TextStyle(fontSize: 10, color: Colors.grey))
                                        : ClipRRect(
                                            borderRadius: BorderRadius.circular(4),
                                            child: GestureDetector(
                                              onTap: () {
                                                showDialog<void>(
                                                  context: context,
                                                  builder: (_) => Dialog(
                                                    backgroundColor: Colors.transparent,
                                                    child: InteractiveViewer(
                                                      child: CachedNetworkImage(
                                                        imageUrl: proofUrl,
                                                        placeholder: (_, _) => const Center(child: CircularProgressIndicator()),
                                                        errorWidget: (_, _, _) => const Icon(Icons.broken_image, size: 64, color: Colors.white),
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              },
                                              child: CachedNetworkImage(
                                                imageUrl: proofUrl,
                                                height: 24,
                                                width: 36,
                                                fit: BoxFit.cover,
                                                placeholder: (_, _) => Container(
                                                  height: 24,
                                                  width: 36,
                                                  color: Colors.grey.shade200,
                                                  child: const Center(child: SizedBox(width: 8, height: 8, child: CircularProgressIndicator(strokeWidth: 1.5))),
                                                ),
                                                errorWidget: (_, _, _) => const Icon(Icons.broken_image, size: 16),
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  Future<void> _showPaymentDialog() async {
    bool dialogBusy = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          insetPadding: const EdgeInsets.all(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Payment Details',
                          style: TextStyle(
                            color: _primary,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Secure Billing Information',
                    style: TextStyle(
                      color: _primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Form(
                    key: _paymentFormKey,
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final two = c.maxWidth > 660;
                        Widget row(Widget a, Widget b) => two
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: a),
                                  const SizedBox(width: 12),
                                  Expanded(child: b),
                                ],
                              )
                            : Column(children: [a, const SizedBox(height: 12), b]);
                        return Column(
                          children: [
                            row(
                              _field(
                                _cardNumber,
                                'Card Number *',
                                keyboardType: TextInputType.number,
                                maxLength: 16,
                                validator: (v) => !_digitsExact(v ?? '', 16) ? 'Card number must be 16 digits' : null,
                              ),
                              _readonlyAmount(),
                            ),
                            const SizedBox(height: 12),
                            row(_monthDropdown(setDialogState), _yearDropdown(setDialogState)),
                            const SizedBox(height: 12),
                            row(
                              _field(
                                _cardCode,
                                'CVV *',
                                keyboardType: TextInputType.number,
                                maxLength: 4,
                                validator: (v) => !_digitsExact(v ?? '', 3) && !_digitsExact(v ?? '', 4) ? 'CVV must be 3 or 4 digits' : null,
                              ),
                              _field(
                                _firstName,
                                'First Name *',
                                validator: (v) => !_alphaSpacesRequired(v ?? '') ? 'First name is required (letters only)' : null,
                              ),
                            ),
                            const SizedBox(height: 12),
                            row(
                              _field(
                                _middleName,
                                'Middle Name',
                                validator: (v) => (v != null && v.trim().isNotEmpty && !_alphaSpacesRequired(v)) ? 'Middle name must contain letters only' : null,
                              ),
                              _field(
                                _lastName,
                                'Last Name *',
                                validator: (v) => !_alphaSpacesRequired(v ?? '') ? 'Last name is required (letters only)' : null,
                              ),
                            ),
                            const SizedBox(height: 12),
                            row(
                              _field(
                                _address1,
                                'Address Line 1 *',
                                validator: (v) => (v == null || v.trim().isEmpty) ? 'Address line 1 is required' : null,
                              ),
                              _field(_address2, 'Address Line 2 (Optional)'),
                            ),
                            const SizedBox(height: 12),
                            row(_countryDropdown(setDialogState), _stateDropdown(setDialogState)),
                            const SizedBox(height: 12),
                            row(
                              _cityField(setDialogState),
                              _field(
                                _pinCode,
                                'Zip/Postal Code *',
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                validator: (v) => (v == null || v.trim().isEmpty || int.tryParse(v.trim()) == null) ? 'Zip/postal code must contain digits only' : null,
                              ),
                            ),
                            const SizedBox(height: 12),
                            row(
                              _field(
                                _phone,
                                'Phone Number *',
                                keyboardType: TextInputType.phone,
                                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]'))],
                                validator: (v) => !_digitsBetween(v ?? '', 8, 10) ? 'Phone number must be 8 to 10 digits' : null,
                              ),
                              const SizedBox.shrink(),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _primary.withValues(alpha: .06),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.lock_outline, size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'We support Visa, Mastercard, AMEX, Discover, JCB, and Diners Club.',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: _pinkButtonStyle(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onPressed: dialogBusy
                          ? null
                          : () async {
                              if (dialogBusy) return;
                              setDialogState(() => dialogBusy = true);
                              try {
                                await _savePayment();
                              } finally {
                                if (mounted) {
                                  setDialogState(() => dialogBusy = false);
                                }
                              }
                            },
                      child: dialogBusy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('AUTHORIZE & PAY NOW'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _readonlyAmount() {
    return TextFormField(
      initialValue: _money(_totalPaidAmount),
      readOnly: true,
      decoration: _inputDecoration('Amount Total', prefixIcon: const Icon(Icons.attach_money, color: Colors.black87)),
    );
  }

  Widget _monthDropdown(StateSetter setDialogState) {
    const months = <String, String>{
      '01': '01 - January',
      '02': '02 - February',
      '03': '03 - March',
      '04': '04 - April',
      '05': '05 - May',
      '06': '06 - June',
      '07': '07 - July',
      '08': '08 - August',
      '09': '09 - September',
      '10': '10 - October',
      '11': '11 - November',
      '12': '12 - December',
    };
    return DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: _billingMonth,
      decoration: _inputDecoration('Expiration Month *'),
      validator: (v) => v == null ? 'Expiration month is required' : null,
      items: months.entries
          .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (v) {
        setDialogState(() => _billingMonth = v);
        setState(() => _billingMonth = v);
      },
    );
  }

  Widget _yearDropdown(StateSetter setDialogState) {
    final years = List.generate(20, (i) => (_currentYear + i).toString());
    return DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: _billingYear,
      decoration: _inputDecoration('Expiration Year *'),
      validator: (v) => v == null ? 'Expiration year is required' : null,
      items: years
          .map((y) => DropdownMenuItem(value: y, child: Text(y, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (v) {
        setDialogState(() => _billingYear = v);
        setState(() => _billingYear = v);
      },
    );
  }

  Widget _countryDropdown(StateSetter setDialogState) {
    return DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: _billingCountryId,
      decoration: _inputDecoration('Country *'),
      validator: (v) => v == null ? 'Country is required' : null,
      items: _countries
          .map(
            (c) => DropdownMenuItem(
              value: _s(c['id']),
              child: Text(_s(c['name']), overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (v) async {
        setDialogState(() {
          _billingCountryId = v;
          _billingStateId = null;
          _states = [];
          _cities = [];
        });
        setState(() {
          _billingCountryId = v;
          _billingStateId = null;
          _states = [];
          _cities = [];
        });
        if (v != null) {
          await _getState(v);
          setDialogState(() {});
        }
      },
    );
  }

  Widget _stateDropdown(StateSetter setDialogState) {
    final hasMatch = _states.any((s) => _s(s['id']) == _billingStateId);
    final selectedValue = hasMatch ? _billingStateId : null;

    return DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: selectedValue,
      decoration: _inputDecoration('State *'),
      validator: (v) => v == null ? 'State is required' : null,
      items: _states
          .map(
            (s) => DropdownMenuItem(
              value: _s(s['id']),
              child: Text(_s(s['name']), overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (v) async {
        setDialogState(() {
          _billingStateId = v;
          _cities = [];
        });
        setState(() {
          _billingStateId = v;
          _cities = [];
        });
        if (v != null) {
          await _getCity(v);
          setDialogState(() {});
        }
      },
    );
  }

  Widget _cityField(StateSetter setDialogState) {
    if (_cities.isEmpty) {
      return _field(
        _city,
        'City *',
        validator: (v) => !_alphaSpacesRequired(v ?? '') ? 'City is required (letters only)' : null,
      );
    }
    final currentValue = _city.text.isEmpty ? null : _city.text;
    final hasMatch = _cities.any((c) => _s(c['name']) == currentValue);
    final selectedValue = hasMatch ? currentValue : null;

    return DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: selectedValue,
      decoration: _inputDecoration('City *'),
      validator: (v) => v == null ? 'City is required' : null,
      items: _cities
          .map(
            (c) => DropdownMenuItem(
              value: _s(c['name']),
              child: Text(_s(c['name']), overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (v) {
        setDialogState(() => _city.text = v ?? '');
        setState(() => _city.text = v ?? '');
      },
    );
  }

  Widget _card({required Widget child}) {
    return Material(
      color: Colors.white,
      elevation: 0,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .06),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
          color: Colors.white,
        ),
        child: child,
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(
    text,
    style: TextStyle(
      color: _primary,
      fontSize: 18,
      fontWeight: FontWeight.w900,
    ),
  );

  Widget _pill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _primary.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: _pink),
          const SizedBox(width: 6),
          Flexible(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, {Widget? prefixIcon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
      prefixIcon: prefixIcon,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Colors.black26, width: 1.0),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Colors.black26, width: 1.0),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Colors.black, width: 1.4),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    IconData? icon,
    TextInputType? keyboardType,
    int? maxLength,
    bool compact = false,
    FormFieldValidator<String>? validator,
    bool readOnly = false,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLength: maxLength,
      validator: validator,
      readOnly: readOnly,
      inputFormatters: inputFormatters,
      style: TextStyle(color: readOnly ? Colors.grey : Colors.black),
      decoration: _inputDecoration(label, prefixIcon: icon == null ? null : Icon(icon, color: Colors.black87)).copyWith(
        counterText: '',
        isDense: compact,
        fillColor: readOnly ? Colors.grey.shade100 : Colors.white,
        filled: readOnly,
      ),
    );
  }

  Widget _qtyStepper({required int qty, required ValueChanged<int> onChanged}) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: qty <= 0 ? null : () => onChanged(qty - 1),
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.remove, size: 16),
            ),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          InkWell(
            onTap: () => onChanged(qty + 1),
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.add, size: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryLine(String left, String right, {bool big = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              left,
              style: TextStyle(
                fontSize: big ? 17 : 14,
                fontWeight: big ? FontWeight.w900 : FontWeight.w500,
              ),
            ),
          ),
          Text(
            right,
            style: TextStyle(
              fontSize: big ? 18 : 14,
              color: big ? _pink : Colors.black87,
              fontWeight: big ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _networkImage(String url, {BoxFit fit = BoxFit.cover}) {
    if (url.isEmpty) {
      return Container(
        color: _primary.withValues(alpha: .08),
        child: Icon(
          Icons.image_outlined,
          color: _primary.withValues(alpha: .5),
          size: 42,
        ),
      );
    }
    return CachedNetworkImage(
  imageUrl: url,
  fit: fit,
      errorWidget: (_, url, _) => Container(
        color: _primary.withValues(alpha: .08),
        child: Icon(
          Icons.broken_image_outlined,
          color: _primary.withValues(alpha: .5),
        ),
      ),
      placeholder: (context, url) => Container(
        color: _primary.withValues(alpha: .05),
        child: const Center(
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }

  ButtonStyle _pinkButtonStyle({EdgeInsetsGeometry? padding}) {
    return ElevatedButton.styleFrom(
      foregroundColor: Colors.white,
      backgroundColor: Colors.black,
      disabledBackgroundColor: Colors.black45,
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: const BorderSide(color: Colors.black, width: 1.5),
      ),
      textStyle: const TextStyle(
        fontWeight: FontWeight.w900,
        letterSpacing: .3,
      ),
    );
  }

  ButtonStyle _darkButtonStyle() {
    return ElevatedButton.styleFrom(
      foregroundColor: Colors.black,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: const BorderSide(color: Colors.black, width: 1.5),
      ),
    );
  }

  Future<void> _getState(String countryId) async {
    final res = await _api.post('/auth/getState', {'country_id': countryId});
    if (_isOk(res)) {
      setState(() => _states = _asMapList(res['data']));
    } else {
      _snack(
        _s(res['message'], fallback: 'Unable to load states'),
        error: true,
      );
    }
  }

  Future<void> _getCity(String stateId) async {
    final res = await _api.post('/auth/getCity', {'state_id': stateId});
    if (_isOk(res)) {
      setState(() => _cities = _asMapList(res['data']));
    } else {
      _snack(
        _s(res['message'], fallback: 'Unable to load cities'),
        error: true,
      );
    }
  }

  Future<void> _checkPromo() async {
    final code = _promoCtrl.text.trim();
    if (code.isEmpty) {
      _snack('Please enter a promo code', error: true);
      return;
    }
    if (_subTotal <= 0) {
      _snack('Please add atleast one guest in room.', error: true);
      return;
    }
    await _runBusy(() async {
      final res = await _api.post('/events/check_promo', {'promo_code': code});
      if (_isOk(res)) {
        final data = _asMap(res['data']);
        setState(() {
          _promoCodeId = _s(data['promo_code_id'], fallback: '0');
          _promoDiscount = _s(data['discount_price'], fallback: '0');
          _promoDiscountType = _s(data['discount_type']);
          _promoApplied = true;
          _appliedPromoCode = code;
          _recalculateTotal();
        });
        _snack(_s(res['mesaage'], fallback: 'Promo applied'));
      } else {
        final data = _asMap(res['data']);
        setState(() {
          _promoCodeId = _s(data['promo_code_id'], fallback: '0');
          _promoDiscount = _s(data['discount_price'], fallback: '0');
          _promoDiscountType = _s(data['discount_type']);
          _promoApplied = false;
          _recalculateTotal();
        });
        _snack(_s(res['message'], fallback: 'Invalid promo code'), error: true);
      }
    });
  }

  void _removePromoCode() {
    setState(() {
      _promoApplied = false;
      _promoCtrl.clear();
      _appliedPromoCode = '';
      _promoCodeId = '0';
      _promoDiscount = '0';
      _promoDiscountType = '';
      _recalculateTotal();
    });
  }

  Future<void> _pickAndUpload(MemberInput input) async {
    final XFile? file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null) return;
    await _runBusy(() async {
      final bytes = await file.readAsBytes();
      final mime = _mimeFromName(file.name);
      final dataUrl = 'data:$mime;base64,${base64Encode(bytes)}';
      final res = await _api.post('/upload/imageupload', {'image': dataUrl});
      if (_isOk(res)) {
        setState(() => input.idProof = _s(res['data']));
        _snack(_s(res['message'], fallback: 'Image uploaded'));
      } else {
        _snack(
          _s(res['message'], fallback: 'Image upload failed'),
          error: true,
        );
      }
    });
  }

  Future<void> _checkPrimaryMembership(String username) async {
    if (username.trim().isEmpty) return;
    await _runBusy(() async {
      final res = await _api.get(
        '/membership/check_username_membership/${Uri.encodeComponent(username.trim())}',
      );
      if (_isOk(res)) {
        setState(() {
          _primaryMembershipDiscount = _toDouble(
            res['membership_discount_price'],
          );
          _calculateTotalMembershipDiscount();
        });
        _snack(
          'You are a member of Beat Flirt, ticket price discount ${_money(_primaryMembershipDiscount)}.',
        );
      }
    });
  }

  Future<void> _checkSingleGuestMembership(MemberInput guest, int index) async {
    final username = guest.username.text.trim();
    if (username.isEmpty) {
      setState(() {
        guest.clearMembership();
        _calculateTotalMembershipDiscount();
      });
      return;
    }
    await _runBusy(() async {
      final res = await _api.get(
        '/membership/check_single_username_membership/${Uri.encodeComponent(username)}',
      );
      setState(() {
        if (_isOk(res)) {
          guest.fullName.text = '';
          guest.email.text = _s(res['email']);
          guest.membershipDiscount = _toDouble(
            res['membership_discount_price'],
          );
          _snack('This guest is a member of Beat Flirt.');
        } else {
          guest.fullName.text = '';
          guest.email.text = '';
          guest.username.text = '';
          guest.membershipDiscount = 0;
          _snack('This guest is not the member of Beat Flirt', error: true);
        }
        _calculateTotalMembershipDiscount();
      });
    });
  }

  Future<void> _checkCoupleGuestMembership(
    CoupleInput couple,
    int index,
  ) async {
    final username = couple.first.username.text.trim();
    if (username.isEmpty) {
      setState(() {
        couple.first.clearMembership();
        couple.second.clearMembership();
        _calculateTotalMembershipDiscount();
      });
      return;
    }
    await _runBusy(() async {
      final res = await _api.get(
        '/membership/check_couple_username_membership/${Uri.encodeComponent(username)}',
      );
      setState(() {
        if (_isOk(res)) {
          couple.first.fullName.text = '';
          couple.first.email.text = _s(res['email']);
          couple.first.username.text = _s(res['username'], fallback: username);
          couple.second.fullName.text = '';
          couple.second.email.text = _s(res['email']);
          couple.second.username.text = _s(res['username'], fallback: username);
          couple.first.membershipDiscount = _toDouble(
            res['membership_discount_price'],
          );
          couple.second.membershipDiscount = 0;
          _snack('This guest is a member of Beat Flirt.');
        } else {
          couple.first.clearMembership(clearUsername: true);
          couple.second.clearMembership(clearUsername: true);
          _snack('This guest is not the member of Beat Flirt', error: true);
        }
        _calculateTotalMembershipDiscount();
      });
    });
  }

  Future<void> _rebuildMembersAndTotals({bool confirm = false, bool silent = false}) async {
    final users = <Map<String, dynamic>>[];

    String? memberValidationError(
      MemberInput m,
      String label, {
      bool require = true,
      bool isPrimary = false,
      bool isPartner = false,
    }) {
      if (!require && m.isEmpty) return null;

      if (m.fullName.text.trim().isEmpty ||
          m.username.text.trim().isEmpty ||
          m.email.text.trim().isEmpty ||
          m.mobile.text.trim().isEmpty ||
          m.idProof.trim().isEmpty) {
        return 'Please fill all required fields';
      }

      if (!_validFullName(m.fullName.text)) {
        return '$label full name cannot start/end with spaces';
      }
      if (!_digitsBetween(m.mobile.text, 8, 10)) {
        return '$label mobile must be 8 to 10 digits';
      }

      if (!isPrimary && !isPartner) {
        final guestUsername = m.username.text.trim().toLowerCase();
        final primaryUsername = (_joinMember ? _primaryMember.username.text.trim() : _s(_user?['username'])).toLowerCase();
        if (guestUsername.isNotEmpty && primaryUsername.isNotEmpty && guestUsername == primaryUsername) {
          return 'Guest username cannot be the same as the primary member\'s username.';
        }

        final guestEmail = m.email.text.trim().toLowerCase();
        final primaryEmail = (_joinMember ? _primaryMember.email.text.trim() : _s(_user?['email'])).toLowerCase();
        final partnerEmail = (_joinMember && _profileType == 'couple' ? _partner.email.text.trim() : '').toLowerCase();

        if (guestEmail.isNotEmpty) {
          if (primaryEmail.isNotEmpty && guestEmail == primaryEmail) {
            return 'Guest email cannot be the same as the primary member\'s email.';
          }
          if (partnerEmail.isNotEmpty && guestEmail == partnerEmail) {
            return 'Guest email cannot be the same as the partner member\'s email.';
          }
        }
      }

      return null;
    }

    Map<String, dynamic> payload(MemberInput m, {int addNew = 0}) => {
      'full_name': m.fullName.text.trim(),
      'email': m.email.text.trim(),
      'id_proof': m.idProof.trim(),
      'mobile': m.mobile.text.trim(),
      'username': m.username.text.trim(),
      'add_new': addNew,
      'event_id': _eventId,
      'user_id': _s(_user?['id']),
    };

    if (_joinMember) {
      final primaryError = memberValidationError(
        _primaryMember,
        'Primary member',
        isPrimary: true,
      );
      if (primaryError != null) {
        if (!silent) _snack(primaryError, error: true);
        return;
      }
      users.add(payload(_primaryMember));
      if (_profileType == 'couple') {
        final partnerError = memberValidationError(
          _partner,
          'Partner member',
          isPartner: true,
        );
        if (partnerError != null) {
          if (!silent) _snack(partnerError, error: true);
          return;
        }
        users.add(payload(_partner, addNew: 1));
      }
    }

    for (int i = 0; i < _singleGuests.length; i++) {
      final err = memberValidationError(
        _singleGuests[i],
        'Single guest ${i + 1}',
      );
      if (err != null) {
        if (!silent) _snack(err, error: true);
        return;
      }
      users.add(payload(_singleGuests[i]));
    }

    for (int i = 0; i < _coupleGuests.length; i++) {
      final firstErr = memberValidationError(
        _coupleGuests[i].first,
        'Couple guest ${i + 1} member 1',
      );
      final secondErr = memberValidationError(
        _coupleGuests[i].second,
        'Couple guest ${i + 1} member 2',
      );
      if (firstErr != null || secondErr != null) {
        if (!silent) _snack(firstErr ?? secondErr!, error: true);
        return;
      }
      users.add(payload(_coupleGuests[i].first));
      users.add(payload(_coupleGuests[i].second));
    }

    // Enforce unique usernames, except that partners within the same couple can share the same username.
    final List<String> singleNames = [];
    for (final sg in _singleGuests) {
      final name = sg.username.text.trim();
      if (name.isNotEmpty) singleNames.add(name);
    }

    final List<List<String>> coupleNamesList = [];
    for (final cg in _coupleGuests) {
      final cNames = <String>[];
      final first = cg.first.username.text.trim();
      final second = cg.second.username.text.trim();
      if (first.isNotEmpty) cNames.add(first);
      if (second.isNotEmpty) cNames.add(second);
      coupleNamesList.add(cNames);
    }

    bool hasDuplicate = false;
    // 1. Check duplicate among single guests
    if (singleNames.toSet().length != singleNames.length) {
      hasDuplicate = true;
    }

    // 2. Check if any single guest shares a username with any couple guest
    if (!hasDuplicate) {
      for (final sName in singleNames) {
        for (final cNames in coupleNamesList) {
          if (cNames.contains(sName)) {
            hasDuplicate = true;
            break;
          }
        }
        if (hasDuplicate) break;
      }
    }

    // 3. Check if different couples share usernames (partners in the same couple can share)
    if (!hasDuplicate) {
      for (int i = 0; i < coupleNamesList.length; i++) {
        final currentCouple = coupleNamesList[i];
        for (int j = i + 1; j < coupleNamesList.length; j++) {
          final otherCouple = coupleNamesList[j];
          for (final name in currentCouple) {
            if (otherCouple.contains(name)) {
              hasDuplicate = true;
              break;
            }
          }
          if (hasDuplicate) break;
        }
        if (hasDuplicate) break;
      }
    }

    if (hasDuplicate) {
      if (!silent) {
        _snack(
          'Username already used. Please use unique username.',
          error: true,
        );
      }
      return;
    }

    if (confirm) {
      bool allMembersValid = true;
      String? errorMessage;

      await _runBusy(() async {
        // 1. Check Single Guests membership
        for (int i = 0; i < _singleGuests.length; i++) {
          final guest = _singleGuests[i];
          final username = guest.username.text.trim();
          if (username.isEmpty) continue;

          final res = await _api.get(
            '/membership/check_single_username_membership/${Uri.encodeComponent(username)}',
          );
          if (!_isOk(res)) {
            allMembersValid = false;
            errorMessage = 'Guest "$username" is not a member of Beat Flirt.';
            break;
          } else {
            if (guest.email.text.trim().isEmpty) {
              guest.email.text = _s(res['email']);
            }
            guest.membershipDiscount = _toDouble(res['membership_discount_price']);
          }
        }

        if (!allMembersValid) return;

        // 2. Check Couple Guests membership
        for (int i = 0; i < _coupleGuests.length; i++) {
          final couple = _coupleGuests[i];
          final username = couple.first.username.text.trim();
          if (username.isEmpty) continue;

          final res = await _api.get(
            '/membership/check_couple_username_membership/${Uri.encodeComponent(username)}',
          );
          if (!_isOk(res)) {
            allMembersValid = false;
            errorMessage = 'Couple Guest "$username" is not a member of Beat Flirt.';
            break;
          } else {
            if (couple.first.email.text.trim().isEmpty) {
              couple.first.email.text = _s(res['email']);
            }
            if (couple.first.username.text.trim().isEmpty) {
              couple.first.username.text = _s(res['username'], fallback: username);
            }
            if (couple.second.email.text.trim().isEmpty) {
              couple.second.email.text = _s(res['email']);
            }
            if (couple.second.username.text.trim().isEmpty) {
              couple.second.username.text = _s(res['username'], fallback: username);
            }
            couple.first.membershipDiscount = _toDouble(res['membership_discount_price']);
            couple.second.membershipDiscount = 0;
          }
        }
      });

      if (!allMembersValid) {
        if (!silent && errorMessage != null) {
          CustomSnackbar.show(
            'Member Not Found',
            errorMessage!,
            isError: true,
          );
        }
        return;
      }
    }

    setState(() {
      _bookingUsers = users;
      _roomUserArray =
          users
              .map(
                (u) => {
                  'full_name': u['full_name'],
                  'email': u['email'],
                  'id_proof': u['id_proof'],
                  'mobile': u['mobile'],
                  'username': u['username'],
                  'added_room_user': '0',
                },
              )
              .toList()
            ..sort((a, b) => _s(a['username']).compareTo(_s(b['username'])));
      _addRoomUserList.removeWhere(
        (assigned) => !_roomUserArray.any(
          (u) => _s(u['username']) == _s(assigned['username']),
        ),
      );
      _calculateTotalMembershipDiscount();
      if (confirm && users.isNotEmpty) _memberConfirmed = true;
    });

    if (confirm && users.isNotEmpty && !silent) {
      _snack('Member added successfully. Please add user in room.');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToKey(_roomPackagesKey);
      });
    } else if (confirm && users.isEmpty && !silent) {
      _snack('Please add atleast one member.', error: true);
    }
  }

  void _scrollToKey(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    }
  }

  void _changeRoomQty(RoomPackage room, int qty) {
    if (_roomUserArray.isEmpty) {
      _snack('Please generate member/guest details first.', error: true);
      return;
    }
    setState(() {
      room.qty = math.max(0, qty);
      _addRoomUserList.removeWhere((u) => _s(u['room_id']) == room.id);
      _eventTotalSum();
    });
  }

  void _addRoomUser(RoomPackage room, Map<String, dynamic> guest) {
    final capacity = room.qty * room.roomAvailable;
    final assigned = _addRoomUserList
        .where((u) => _s(u['room_id']) == room.id)
        .length;
    final username = _s(guest['username']);
    final fullName = _s(guest['full_name']);
    final email = _s(guest['email']);
    final mobile = _s(guest['mobile']);
    if (_addRoomUserList.any(
      (u) => _s(u['username']) == username &&
             _s(u['full_name']) == fullName &&
             _s(u['email']) == email &&
             _s(u['mobile']) == mobile &&
             _s(u['room_id']) != room.id,
    )) {
      _snack('Please add same user in same room', error: true);
      return;
    }
    if (assigned >= capacity) return;
    setState(() {
      _addRoomUserList.add({
        'full_name': guest['full_name'],
        'email': guest['email'],
        'id_proof': guest['id_proof'],
        'mobile': guest['mobile'],
        'username': guest['username'],
        'room_qty': room.qty.toString(),
        'room_id': room.id,
        'room_fee': room.fee,
        'room_price': room.price,
        'event_id': _eventId,
        'user_id': _s(_user?['id']),
      });
    });
  }

  void _removeRoomUser(RoomPackage room, Map<String, dynamic> guest) {
    setState(
      () => _addRoomUserList.removeWhere(
        (u) =>
            _s(u['username']) == _s(guest['username']) &&
            _s(u['full_name']) == _s(guest['full_name']) &&
            _s(u['email']) == _s(guest['email']) &&
            _s(u['mobile']) == _s(guest['mobile']) &&
            _s(u['room_id']) == room.id,
      ),
    );
  }

  void _changeAdditionalNightQty(AdditionalNight night, int index, int qty) {
    if (_bookingUsers.length < qty) {
      _snack(
        'You have already added a minimum number of guests. You cannot add more rooms to your booking...',
        error: true,
      );
      qty = 0;
    }
    final event = _event ?? const <String, dynamic>{};
    final price = _toDouble(event['additional_room_night_price']);
    final fee = _toDouble(event['additional_room_night_fee']);
    final amount = ((price + fee) * qty).round().toDouble();
    setState(() {
      night.qty = math.max(0, qty);
      _addAdditionalNightList.removeWhere(
        (n) => _s(n['date']) == night.date && _s(n['day']) == night.day,
      );
      if (night.qty > 0) {
        _addAdditionalNightList.add({
          'username': _s(_user?['username']),
          'qty': night.qty.toString(),
          'date': night.date,
          'day': night.day,
          'price': price,
          'fee': fee,
          'amount': amount,
          'event_id': _eventId,
          'user_id': _s(_user?['id']),
        });
      }
      _eventTotalSum();
    });
  }

  void _eventTotalSum() {
    double sum = 0;
    for (final r in _rooms) {
      sum += r.qty * (r.price + r.fee);
    }
    for (final n in _additionalNights) {
      final event = _event ?? const <String, dynamic>{};
      sum +=
          n.qty *
          (_toDouble(event['additional_room_night_price']) +
              _toDouble(event['additional_room_night_fee']));
    }
    _subTotal = sum;
    _recalculateTotal();
  }

  void _calculateTotalMembershipDiscount() {
    double d = 0;
    if (_joinMember) d += _primaryMembershipDiscount;
    for (final g in _singleGuests) {
      d += g.membershipDiscount;
    }
    for (final g in _coupleGuests) {
      d += g.first.membershipDiscount + g.second.membershipDiscount;
    }
    _membershipDiscount = d;
    _recalculateTotal();
  }

  void _recalculateTotal() {
    _total = _subTotal - _toDouble(_promoDiscount) - _membershipDiscount;
    if (_total < 0) _total = 0;
    if (_selectedPaymentType != null) {
      _selectPaymentType(_selectedPaymentType!, setStateAfter: false);
    }
  }

  void _selectPaymentType(PaymentType p, {bool setStateAfter = true}) {
    final event = _event ?? const <String, dynamic>{};
    final isFull = p.paymentType == '100';
    final oneMonthAfter = _parseDate(_s(event['one_month_after_date']));
    final eventStart = _parseDate(_s(event['event_from_date']));
    bool allowed = true;
    bool dateError = false;
    if (!isFull && oneMonthAfter != null && eventStart != null) {
      allowed = oneMonthAfter.isBefore(eventStart);
      dateError = !allowed;
    }
    final down = isFull ? _total : (_total * 25 / 100);
    void apply() {
      _selectedPaymentType = p;
      _partialPaymentAllowed = allowed;
      _partialPaymentDateError = dateError;
      _downPayment = down;
      _partialPaymentFee = p.paymentFee;
      _downPaymentTotal = _downPayment + _partialPaymentFee;
      _changePartialPaymentQty(_partialInstallments, p, setStateAfter: false);
    }

    if (setStateAfter) {
      setState(apply);
    } else {
      apply();
    }
  }

  void _changePartialPaymentQty(
    int qty,
    PaymentType p, {
    bool setStateAfter = true,
  }) {
    void apply() {
      _partialInstallments = qty;
      _partialPaymentFee = p.paymentFee;
      _downPaymentTotal = _downPayment + _partialPaymentFee;
      _addPartialPaymentList = [
        {
          'id': p.id,
          'qty': qty.toString(),
          'payment_fee': p.paymentFee.toString(),
          'payment_name': p.paymentName,
          'payment_type': p.paymentType,
        },
      ];
    }

    if (setStateAfter) {
      setState(apply);
    } else {
      apply();
    }
  }

  void _paymentBuy() {
    _rebuildMembersAndTotals(silent: true);
    if (_bookingUsers.isEmpty) {
      _snack('Please select atleast one user in room', error: true);
      return;
    }
    if (_bookingUsers.length != _addRoomUserList.length) {
      _snack('Please add user in room', error: true);
      return;
    }
    if (_addPartialPaymentList.isEmpty || _selectedPaymentType == null) {
      _snack('Please select payment type', error: true);
      return;
    }

    final infoRooms = <Map<String, dynamic>>[];
    for (final room in _rooms) {
      final hasAssigned = _addRoomUserList.any(
        (u) => _s(u['room_id']) == room.id,
      );
      if (hasAssigned && room.qty > 0) {
        infoRooms.add({
          'room_id': room.id,
          'room_name': room.roomName,
          'full_description': room.fullDescription,
          'price': room.price,
          'fee': room.fee,
          'qty': room.qty.toString(),
          'amount': room.qty * (room.price + room.fee),
          'room_image': room.roomImage,
          'event_id': _eventId,
          'user_id': _s(_user?['id']),
        });
      }
    }

    double roomPrice = 0;
    for (final r in infoRooms) {
      roomPrice += _toDouble(r['amount']);
    }
    double additionalPrice = 0;
    for (final n in _addAdditionalNightList) {
      additionalPrice += _toDouble(n['amount']);
    }

    finalSub() => roomPrice + additionalPrice;
    final discounts = _membershipDiscount + _toDouble(_promoDiscount);
    final total = math.max(0.0, finalSub() - discounts);
    final payNow = _selectedPaymentType!.paymentType == '100'
        ? total
        : (total * 25 / 100) + _partialPaymentFee;

    setState(() {
      _infoRoomArray = infoRooms;
      _totalRoomPrice = roomPrice;
      _totalAdditionalNightPrice = additionalPrice;
      _finalSubTotal = finalSub();
      _finalTotal = total;
      _totalPaidAmount = payNow;
      _showReview = true;
    });
    _scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _readTerms() async {
    await _runBusy(() async {
      final res = await _api.get('/auth/event_terms_condition');
      if (_isOk(res)) {
        final list = _asMapList(res['data']);
        final data = list.isNotEmpty ? list.first : <String, dynamic>{};
        final descriptionText = _stripHtml(_s(data['description']))
            .replaceAll(RegExp(r'(\r?\n\s*){2,}'), '\n\n')
            .trim();
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          barrierDismissible: true,
          builder: (context) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 650, maxHeight: 650),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    color: _primary,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _s(data['title'], fallback: 'Terms & Conditions'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, color: Colors.white70),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: Container(
                      color: _softBg,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(16),
                        child: SingleChildScrollView(
                          child: Text(
                            descriptionText,
                            style: TextStyle(
                              height: 1.5,
                              fontSize: 14.5,
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(16),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        style: _pinkButtonStyle(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text('I UNDERSTAND'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      } else {
        _snack(
          _s(res['message'], fallback: 'Unable to load terms'),
          error: true,
        );
      }
    });
  }

  Future<void> _savePayment() async {
    if (_busy) return;
    if (!_paymentFormKey.currentState!.validate()) {
      _snack('Please fix the validation errors in the payment details.', error: true);
      return;
    }
    final payload = {
      'event_id': _eventId,
      'event_price': _eventPrice,
      'user_id': _s(_user?['id']),
      'promo_code_id': _promoCodeId,
      'membership_discount': _membershipDiscount.toString(),
      'primocode_price': _promoDiscount,
      'sub_total': _subTotal.toString(),
      'total_amount': _total.toString(),
      'partial_payment_amount': _totalPaidAmount.toString(),
      'partial_payment_fee': _partialPaymentFee.toString(),
      'final_pay_amount': _finalTotal.toString(),
      'partial_payment_amount_without_fee': _downPayment.toString(),
      'cardNumber': _cardNumber.text.trim(),
      'cardCode': _cardCode.text.trim(),
      'month': _billingMonth,
      'year': _billingYear,
      'amount': _totalPaidAmount.toString(),
      'prefix': '',
      'first_name': _firstName.text.trim(),
      'middle_name': _middleName.text.trim(),
      'last_name': _lastName.text.trim(),
      'address1': _address1.text.trim(),
      'address2': _address2.text.trim(),
      'city': _city.text.trim(),
      'state': _billingStateId,
      'country': _billingCountryId,
      'pin_code': _pinCode.text.trim(),
      'phone': _phone.text.trim(),
      'fax': '',
      'add_room_list': _infoRoomArray,
      'add_room_user_list': _addRoomUserList,
      'add_user_list': _bookingUsers,
      'add_additional_night_list': _addAdditionalNightList,
      'add_partial_payment_list': _addPartialPaymentList,
    };

    await _runBusy(() async {
      final res = await _api.post('/payment/book_event', payload);
      if (_isOk(res)) {
        final txId = res['transaction_id']?.toString() ?? '';
        if (txId.isNotEmpty) {
          try {
            await _api.post('/payment/getTransactionDetails', {'transactionId': txId});
          } catch (e) {
            debugPrint('⚠️ getTransactionDetails call failed/returned error: $e');
          }
        }
        final bool isPartial = _selectedPaymentType?.paymentType != '100';
        if (mounted) {
          // Pop payment dialog
          Navigator.maybePop(context);
          setState(() {
            _showReview = false;
            _memberConfirmed = false;
            _joinMember = false;
            _acceptedTerms = false;
            _promoApplied = false;
            _singleGuests.clear();
            _coupleGuests.clear();
            _bookingUsers.clear();
            _roomUserArray.clear();
            _addRoomUserList.clear();
            _infoRoomArray.clear();
            _addAdditionalNightList.clear();
            _addPartialPaymentList.clear();
            _promoCtrl.clear();
            _cardNumber.clear();
            _cardCode.clear();
            _firstName.clear();
            _middleName.clear();
            _lastName.clear();
            _address1.clear();
            _address2.clear();
            _city.clear();
            _pinCode.clear();
            _phone.clear();
            _billingCountryId = null;
            _billingStateId = null;
            _billingMonth = null;
            _billingYear = null;
          });
          _initialLoad();
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => PaymentSuccessScreen(isPartial: isPartial),
            ),
          );
        }
        widget.onPaymentSuccess?.call(res);
      } else if (_s(res['status']) == '4041') {
        if (mounted) Navigator.maybePop(context);
        widget.onPaymentFailed?.call(res);
        _snack(_s(res['message'], fallback: 'Payment failed'), error: true);
      } else {
        _snack(_s(res['message'], fallback: 'Payment failed'), error: true);
      }
    });
  }

  String? _validatePaymentForm() {
    if (!_digitsExact(_cardNumber.text, 16)) {
      return 'Card number must be 16 digits';
    }
    if (_billingMonth == null) return 'Expiration month is required';
    if (_billingYear == null) return 'Expiration year is required';
    if (!_digitsExact(_cardCode.text, 3)) return 'CVV must be exactly 3 digits';
    if (!_alphaSpacesRequired(_firstName.text)) {
      return 'First name is required and must contain letters only';
    }
    if (_middleName.text.trim().isNotEmpty &&
        !_alphaSpacesRequired(_middleName.text)) {
      return 'Middle name must contain letters only';
    }
    if (!_alphaSpacesRequired(_lastName.text)) {
      return 'Last name is required and must contain letters only';
    }
    if (_address1.text.trim().isEmpty) return 'Address line 1 is required';
    if (_billingCountryId == null) return 'Country is required';
    if (_billingStateId == null) return 'State is required';
    if (!_alphaSpacesRequired(_city.text)) {
      return 'City is required and must contain letters only';
    }
    if (_pinCode.text.trim().isEmpty ||
        int.tryParse(_pinCode.text.trim()) == null) {
      return 'Zip/postal code must contain digits only';
    }
    if (!_digitsBetween(_phone.text, 8, 10)) {
      return 'Phone number must be 8 to 10 digits';
    }
    return null;
  }

  Future<void> _runBusy(Future<void> Function() action) async {
    if (mounted) setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      _snack(e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted || message.isEmpty) return;
    CustomSnackbar.show(
          error ? 'Error' : 'Notification',
          message,
          isError: error,
        );
  }

  bool _isOk(Map<String, dynamic> res) =>
      _s(res['status']) == '200' || res['status'] == 200;
  bool _requiresToken(Map<String, dynamic> res) =>
      _s(res['message']).toLowerCase().contains('token');
}

class PaymentSuccessScreen extends StatelessWidget {
  final bool isPartial;

  const PaymentSuccessScreen({super.key, required this.isPartial});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF0F5),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Card(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE8F5E9),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.check_circle_outline,
                          color: Color(0xFF4CAF50),
                          size: 54,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Payment Successful!',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isPartial
                          ? 'Thank you for your partial payment. Your booking is confirmed. Your QR code will be issued once the balance is paid in full. You can make the remaining payment anytime.'
                          : 'Thank you for your full payment.\nYour booking is confirmed and your\ntickets are ready!',
                      style: const TextStyle(
                        fontSize: 15,
                        color: Colors.black54,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1F0025),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => const EventsListScreen()),
                          );
                        },
                        child: const Text(
                          'Go to My Events',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BeatFlirtApi {
  BeatFlirtApi({required this.baseUrl, this.authHeadersBuilder});

  final String baseUrl;
  final BeatFlirtAuthHeadersBuilder? authHeadersBuilder;

  Future<Map<String, dynamic>> get(String path) async {
    final uri = Uri.parse('$baseUrl$path');
    print('[BeatFlirtApi] → GET $uri');
    final headers = await _headers();
    print('[BeatFlirtApi]   headers: $headers');
    try {
      final res = await http.get(uri, headers: headers);
      print('[BeatFlirtApi] ← status: ${res.statusCode}');
      print('[BeatFlirtApi]   response body: ${res.body}');
      return _decode(res);
    } catch (e) {
      print('[BeatFlirtApi] ✖ GET error: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final uri = Uri.parse('$baseUrl$path');
    print('[BeatFlirtApi] → POST $uri');
    final headers = await _headers();
    print('[BeatFlirtApi]   headers: $headers');
    print('[BeatFlirtApi]   request body: $body');
    try {
      final res = await http.post(
        uri,
        headers: headers,
        body: jsonEncode(body),
      );
      print('[BeatFlirtApi] ← status: ${res.statusCode}');
      print('[BeatFlirtApi]   response body: ${res.body}');
      return _decode(res);
    } catch (e) {
      print('[BeatFlirtApi] ✖ POST error: $e');
      rethrow;
    }
  }

  Future<Map<String, String>> _headers() async {
    final h = <String, String>{
      'Content-Type': 'application/json; charset=UTF-8',
      'Accept': 'application/json',
    };
    final auth = await authHeadersBuilder?.call();
    if (auth != null) {
      h.addAll(auth..removeWhere((_, v) => v.trim().isEmpty));
    } else {
      try {
        final prefs = await SharedPreferences.getInstance();
        final token =
            prefs.getString('access_token') ??
            prefs.getString('Access-Token') ??
            '';
        final sign =
            prefs.getString('access_sign') ??
            prefs.getString('Access-Sign') ??
            '';
        if (token.isNotEmpty) {
          h['Access-Token'] = token;
          h['access-token'] = token;
        }
        if (sign.isNotEmpty) {
          h['Access-Sign'] = sign;
          h['access-sign'] = sign;
        }
      } catch (_) {}
    }
    return h;
  }

  Map<String, dynamic> _decode(http.Response res) {
    final text = utf8.decode(res.bodyBytes);
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
      return {'status': res.statusCode, 'data': decoded};
    } catch (_) {
      return {'status': res.statusCode, 'message': text};
    }
  }
}

class MemberInput {
  final TextEditingController fullName = TextEditingController();
  final TextEditingController username = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController mobile = TextEditingController();
  String idProof = '';
  double membershipDiscount = 0;

  bool get isEmpty =>
      fullName.text.trim().isEmpty &&
      username.text.trim().isEmpty &&
      email.text.trim().isEmpty &&
      mobile.text.trim().isEmpty &&
      idProof.isEmpty;

  void clearMembership({bool clearUsername = false}) {
    fullName.clear();
    email.clear();
    if (clearUsername) username.clear();
    membershipDiscount = 0;
  }

  void dispose() {
    fullName.dispose();
    username.dispose();
    email.dispose();
    mobile.dispose();
  }
}

class CoupleInput {
  CoupleInput() : first = MemberInput(), second = MemberInput();
  final MemberInput first;
  final MemberInput second;
  void dispose() {
    first.dispose();
    second.dispose();
  }
}

class RoomPackage {
  RoomPackage({
    required this.id,
    required this.roomName,
    required this.fullDescription,
    required this.roomImage,
    required this.price,
    required this.fee,
    required this.roomAvailable,
    this.qty = 0,
  });

  factory RoomPackage.fromJson(Map<String, dynamic> json) => RoomPackage(
    id: _s(json['id']),
    roomName: _s(
      json['room_name'],
      fallback: _s(json['name'], fallback: 'Room / Package'),
    ),
    fullDescription: _s(
      json['full_description'],
      fallback: _s(json['description']),
    ),
    roomImage: _s(json['room_image'], fallback: _s(json['image'])),
    price: _toDouble(json['price']),
    fee: _toDouble(json['fee']),
    roomAvailable: math.max(
      1,
      _toDouble(json['room_available'], fallback: 1).toInt(),
    ),
  );

  final String id;
  final String roomName;
  final String fullDescription;
  final String roomImage;
  final double price;
  final double fee;
  final int roomAvailable;
  int qty;
}

class AdditionalNight {
  AdditionalNight({required this.day, required this.date, this.qty = 0});
  factory AdditionalNight.fromJson(Map<String, dynamic> json) =>
      AdditionalNight(day: _s(json['day']), date: _s(json['date']));
  final String day;
  final String date;
  int qty;
}

class PaymentType {
  PaymentType({
    required this.id,
    required this.paymentName,
    required this.paymentType,
    required this.paymentFee,
    required this.paymentDescription,
  });

  factory PaymentType.fromJson(Map<String, dynamic> json) => PaymentType(
    id: _s(json['id']),
    paymentName: _s(json['payment_name'], fallback: 'Payment'),
    paymentType: _s(json['payment_type'], fallback: '100'),
    paymentFee: _toDouble(json['payment_fee']),
    paymentDescription: _s(json['payment_description']),
  );

  final String id;
  final String paymentName;
  final String paymentType;
  final double paymentFee;
  final String paymentDescription;
}

String _decodeBase64(String value) {
  final decoded = Uri.decodeComponent(value);
  final normalized = decoded.padRight((decoded.length + 3) ~/ 4 * 4, '=');
  return utf8.decode(base64Decode(normalized));
}

String _s(dynamic value, {String fallback = ''}) {
  if (value == null) return fallback;
  final s = value.toString();
  return s.isEmpty ? fallback : s;
}

double _toDouble(dynamic value, {double fallback = 0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? fallback;
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, val) => MapEntry(key.toString(), val));
  }
  return <String, dynamic>{};
}

List<Map<String, dynamic>> _asMapList(dynamic value) {
  if (value is List) return value.map(_asMap).toList();
  return <Map<String, dynamic>>[];
}

String _stripHtml(String html) {
  var text = html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');
  return text.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
}

String _formatDate(String raw) {
  final d = _parseDate(raw);
  if (d == null) return raw;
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
  const days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  return '${days[d.weekday - 1]}, ${months[d.month - 1]} ${d.day}, ${d.year}';
}

DateTime? _parseDate(String raw) {
  if (raw.isEmpty) return null;
  return DateTime.tryParse(raw.split(' ').first);
}

String _formatTime(String raw) {
  if (raw.isEmpty) return '';
  final parts = raw.split(':');
  if (parts.length < 2) return raw;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]) ?? 0;
  if (h == null) return raw;
  final suffix = h >= 12 ? 'PM' : 'AM';
  final hour = h % 12 == 0 ? 12 : h % 12;
  return '$hour:${m.toString().padLeft(2, '0')} $suffix';
}

String _money(num value) =>
    '\$${value.toStringAsFixed(value % 1 == 0 ? 0 : 2)}';

bool _validFullName(String value) {
  final raw = value;
  final trimmed = raw.trim();
  // Same intent as website regex: required, no leading/trailing whitespace.
  return trimmed.isNotEmpty && raw == trimmed;
}

bool _digitsExact(String value, int length) {
  final v = value.trim();
  return RegExp('^\\d{$length}\$').hasMatch(v);
}

bool _digitsBetween(String value, int min, int max) {
  final v = value.trim();
  return RegExp('^\\d{$min,$max}\$').hasMatch(v);
}

bool _alphaSpacesRequired(String value) {
  final v = value.trim();
  return v.isNotEmpty && RegExp(r'^[a-zA-Z ]+$').hasMatch(v);
}

String _mimeFromName(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.gif')) return 'image/gif';
  return 'image/jpeg';
}

String _resolveImageUrl(String path) {
  final clean = path.trim();
  if (clean.isEmpty) return '';
  if (clean.startsWith('http://') || clean.startsWith('https://')) {
    return clean;
  }
  if (clean.startsWith('data:image')) {
    return clean;
  }
  final baseUrl = 'https://app.beatflirtevent.com';
  if (clean.startsWith('/')) {
    return '$baseUrl$clean';
  }
  return '$baseUrl/$clean';
}
