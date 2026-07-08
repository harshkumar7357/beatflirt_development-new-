import 'dart:convert';
import 'package:beatflirt/screens/drawer_pages/event_booking_page.dart';
import 'event_ticket_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:beatflirt/single_user_profile_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';

// import 'event_detail_page.dart';
// import 'event_filter_widget.dart';

// ═════════════════════════════════════════════════════════════════════════════
// SECTION 1 — TOKEN
// ═════════════════════════════════════════════════════════════════════════════

class _Token {
  static const _key = 'auth_token';
  static Future<String> get() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_key) ?? '';
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// SECTION 2 — MODEL
// ═════════════════════════════════════════════════════════════════════════════

class EventListItem {
  final String id;
  final String eventName;
  final String eventFromDate;
  final String eventToDate;
  final String eventFromTime;
  final String eventToTime;
  final String eventType;
  final String eventImage;
  final String eventPrice;
  final String formattedAddress;
  final String cityName;
  final String eventEmail;
  final String status;
  final bool isBooked;
  final bool isPartial;

  const EventListItem({
    required this.id,
    required this.eventName,
    required this.eventFromDate,
    required this.eventToDate,
    required this.eventFromTime,
    required this.eventToTime,
    required this.eventType,
    required this.eventImage,
    required this.eventPrice,
    required this.formattedAddress,
    required this.cityName,
    required this.eventEmail,
    required this.status,
    required this.isBooked,
    required this.isPartial,
  });

  factory EventListItem.fromJson(Map<String, dynamic> j) {
    final bookingStatus = j['booking_status'];
    bool booked = false;
    bool partial = false;

    if (bookingStatus is Map) {
      booked = bookingStatus['is_booking']?.toString() == '1';
      // API returns payment_type: "Partial Payment" or "Full Payment"
      // Show "Pay Now" only when booked AND payment type is partial
      final paymentType = bookingStatus['payment_type']?.toString() ?? '';
      partial = booked && paymentType == 'Partial Payment';
    } else if (bookingStatus is List && bookingStatus.isNotEmpty) {
      for (final item in bookingStatus) {
        if (item is Map) {
          final isB = item['is_booking']?.toString() == '1';
          if (isB) {
            booked = true;
            final paymentType = item['payment_type']?.toString() ?? '';
            if (paymentType == 'Partial Payment') {
              partial = true;
            }
          }
        }
      }
    }

    // Fallback: check top-level fields if booking_status didn't resolve
    if (!booked) {
      final directBooking = j['is_booking']?.toString();
      final directBooked = j['is_booked']?.toString();
      if (directBooking == '1' ||
          directBooked == '1' ||
          directBooked == 'true') {
        booked = true;
      }
    }
    if (!booked && bookingStatus != null) {
      final bsStr = bookingStatus.toString().toLowerCase();
      if (bsStr == '1' || bsStr == 'true' || bsStr == 'booked') {
        booked = true;
      }
    }

    return EventListItem(
      id: j['id']?.toString() ?? '',
      eventName: j['event_name']?.toString() ?? '',
      eventFromDate: j['event_from_date']?.toString() ?? '',
      eventToDate: j['event_to_date']?.toString() ?? '',
      eventFromTime: j['event_from_time']?.toString() ?? '',
      eventToTime: j['event_to_time']?.toString() ?? '',
      eventType: j['event_type']?.toString() ?? 'public',
      eventImage: j['event_image']?.toString() ?? '',
      eventPrice: j['event_price']?.toString() ?? '0',
      formattedAddress: j['formatted_address']?.toString() ?? '',
      cityName: j['city_name']?.toString() ?? '',
      eventEmail: j['event_email']?.toString() ?? '',
      status: j['status']?.toString() ?? '1',
      isBooked: booked,
      isPartial: partial,
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// SECTION 3 — FILTER STATE (PERSISTED — never auto-disposed)
// ═════════════════════════════════════════════════════════════════════════════

class EventFilterState {
  final String keyword; // maps to API 'keyword' field (event name search)
  final String location; // also maps to API 'keyword' (combined with name)
  final String eventType; // 'public' or 'private'

  const EventFilterState({
    this.keyword = '',
    this.location = '',
    this.eventType = 'public',
  });

  EventFilterState copyWith({
    String? keyword,
    String? location,
    String? eventType,
  }) => EventFilterState(
    keyword: keyword ?? this.keyword,
    location: location ?? this.location,
    eventType: eventType ?? this.eventType,
  );

  bool get hasActiveFilter =>
      keyword.trim().isNotEmpty || location.trim().isNotEmpty;

  /// The combined keyword sent to the API.
  /// API payload field: "keyword"
  /// If both filled → combine them so API searches both
  String get apiKeyword {
    final k = keyword.trim();
    final l = location.trim();
    if (k.isNotEmpty && l.isNotEmpty) return '$k $l';
    if (k.isNotEmpty) return k;
    if (l.isNotEmpty) return l;
    return '';
  }
}

class EventFilterNotifier extends StateNotifier<EventFilterState> {
  EventFilterNotifier() : super(const EventFilterState());

  /// Called when user taps OK in the filter dialog.
  /// Saves keyword + location — they persist across dialog open/close.
  void apply(EventFilterResult result) {
    state = state.copyWith(keyword: result.keyword, location: result.location);
    debugPrint(
      '[Filter] ✅ Applied → '
      'keyword="${result.keyword}" '
      'location="${result.location}" '
      'apiKeyword="${state.apiKeyword}"',
    );
  }

  void setEventType(String type) => state = state.copyWith(eventType: type);

  void clear() => state = EventFilterState(eventType: state.eventType);
}

// ✅ NO autoDispose — filter state lives as long as ProviderScope is alive
final eventFilterProvider =
    StateNotifierProvider<EventFilterNotifier, EventFilterState>(
      (ref) => EventFilterNotifier(),
    );

// Tracks event IDs that have completed all partial payments in the current session
final fullyPaidEventsProvider = StateProvider<Set<String>>((ref) => {});

// ═════════════════════════════════════════════════════════════════════════════
// SECTION 4 — EVENTS API PROVIDER
// ═════════════════════════════════════════════════════════════════════════════

const _eventsApiUrl =
    'https://app.beatflirtevent.com/App/events/get_all_events';

/// Exact API payload (matches what you showed):
/// {
///   "event_type": "public",
///   "seach_date": "",        ← backend typo, keep it
///   "keyword": "u",
///   "lat": "0",
///   "lng": "0"
/// }
///
/// Re-fetches automatically whenever eventFilterProvider changes.
/// autoDispose so the list is always fresh on navigations.
final eventsListProvider = FutureProvider.autoDispose<List<EventListItem>>((
  ref,
) async {
  // ✅ Watch filter — any change triggers re-fetch
  final filter = ref.watch(eventFilterProvider);
  final token = await _Token.get();

  // Build exact payload matching the API spec
  final payload = {
    'event_type': filter.eventType, // "public" or "private"
    'seach_date': '', // always empty (filter by date not used)
    'keyword': filter.apiKeyword, // combined name+location search
    'lat': '0',
    'lng': '0',
  };

  debugPrint('[EventsAPI] 🔵 POST $_eventsApiUrl');
  debugPrint('[EventsAPI] Payload → $payload');

  final headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
    'access-token': token,
  };

  // Attempt 1 — JSON body
  http.Response response = await http.post(
    Uri.parse(_eventsApiUrl),
    headers: headers,
    body: jsonEncode(payload),
  );

  debugPrint(
    '[EventsAPI] ← ${response.statusCode} | '
    '${response.body.length > 200 ? response.body.substring(0, 200) : response.body}',
  );

  Map<String, dynamic> body = jsonDecode(response.body) as Map<String, dynamic>;

  // Attempt 2 — form-encoded fallback if server rejects JSON
  if (body['status']?.toString() != '200') {
    final errMsg = (body['message'] ?? '').toString().toLowerCase();
    if (errMsg.contains('token') ||
        errMsg.contains('provide') ||
        errMsg.contains('required')) {
      debugPrint('[EventsAPI] 🟡 Retrying as form-encoded...');
      response = await http.post(
        Uri.parse(_eventsApiUrl),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/x-www-form-urlencoded',
          'Authorization': 'Bearer $token',
          'access-token': token,
        },
        body: payload,
      );
      debugPrint(
        '[EventsAPI] form ← ${response.statusCode} | '
        '${response.body.length > 200 ? response.body.substring(0, 200) : response.body}',
      );
      body = jsonDecode(response.body) as Map<String, dynamic>;
    }
  }

  if (body['status']?.toString() == '200') {
    final data = body['data'];
    if (data is List) {
      final items = data
          .map((e) => EventListItem.fromJson(e as Map<String, dynamic>))
          .toList();
      debugPrint('[EventsAPI] ✅ ${items.length} events loaded');
      return items;
    }
  }

  debugPrint('[EventsAPI] ℹ️ No events returned');
  return [];
});

// ═════════════════════════════════════════════════════════════════════════════
// SECTION 5 — SCREEN
// ═════════════════════════════════════════════════════════════════════════════

class EventsListScreen extends ConsumerWidget {
  const EventsListScreen({super.key});

  static const Color _maroon = Color(0xFF560827);
  static const String _webBase = 'https://beatflirtevent.com/';
  static const String _apiBase = 'https://app.beatflirtevent.com/App';
  static const String _apiAssetBase = 'https://app.beatflirtevent.com/assets/';

  String _webAsset(String path) => '$_webBase$path';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(eventsListProvider);
    final filter = ref.watch(eventFilterProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF0F5),
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Icon(Icons.arrow_back_ios_new),
          iconSize: 20,
        ),
        // backgroundColor: Colors.white,
        backgroundColor: const Color(0xFFFFF0F5),
        elevation: 0.5,
        title: const Text(
          'Parties And Events',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [
          // ── Filter button with active-dot indicator ────────────────
          // Stack(
          //   alignment: Alignment.topRight,
          //   children: [
          //     IconButton(
          //       icon: Icon(
          //         Icons.tune,
          //         color: filter.hasActiveFilter
          //             ? const Color(0xFF8B0045)
          //             : Colors.black87,
          //       ),
          //       tooltip: 'Search / Filter',
          //       onPressed: () async {
          //         // ✅ FIX 2: Pre-fill dialog with SAVED values
          //         // So reopening always shows previous search
          //         final result = await EventFilterDialog.show(
          //           context,
          //           initialKeyword: filter.keyword, // ← saved keyword
          //           initialLocation: filter.location, // ← saved location
          //         );
          //         // result is null if user dismissed without tapping OK
          //         if (result != null) {
          //           // ✅ FIX 1: apply() updates state →
          //           //    eventsListProvider re-fetches with new keyword
          //           ref.read(eventFilterProvider.notifier).apply(result);
          //         }
          //       },
          //     ),
          //     // Active filter red dot
          //     if (filter.hasActiveFilter)
          //       Positioned(
          //         right: 10,
          //         top: 10,
          //         child: Container(
          //           width: 8,
          //           height: 8,
          //           decoration: const BoxDecoration(
          //             color: Color(0xFF8B0045),
          //             shape: BoxShape.circle,
          //           ),
          //         ),
          //       ),
          //   ],
          // ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: InkWell(
              onTap: () async {
                // ✅ FIX 2: Pre-fill dialog with SAVED values
                // So reopening always shows previous search
                final result = await EventFilterDialog.show(
                  context,
                  initialKeyword: filter.keyword, // ← saved keyword
                  initialLocation: filter.location, // ← saved location
                );
                // result is null if user dismissed without tapping OK
                if (result != null) {
                  // ✅ FIX 1: apply() updates state →
                  //    eventsListProvider re-fetches with new keyword
                  ref.read(eventFilterProvider.notifier).apply(result);
                }
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SvgPicture.asset(
                  'assets/icons/filter.svg',
                  width: 20,
                  height: 20,
                  placeholderBuilder: (_) =>
                      const Icon(Icons.filter_alt, size: 20, color: _maroon),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),

      body: Column(
        children: [
          // ── Event Type tabs ────────────────────────────────────────
          _EventTypeTab(
            selected: filter.eventType,
            onChanged: (type) =>
                ref.read(eventFilterProvider.notifier).setEventType(type),
          ),

          // ── Active filter chips bar ────────────────────────────────
          if (filter.hasActiveFilter)
            _ActiveFilterBar(
              filter: filter,
              onClear: () => ref.read(eventFilterProvider.notifier).clear(),
            ),

          // ── Events list ────────────────────────────────────────────
          Expanded(
            child: eventsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: Color(0xFF8B0045)),
              ),
              error: (err, _) => _ErrorView(
                err: err,
                onRetry: () => ref.refresh(eventsListProvider),
              ),
              data: (events) {
                if (events.isEmpty) {
                  return _EmptyView(
                    hasFilter: filter.hasActiveFilter,
                    onClearFilter: () =>
                        ref.read(eventFilterProvider.notifier).clear(),
                  );
                }
                return RefreshIndicator(
                  color: const Color(0xFF8B0045),
                  onRefresh: () async => ref.refresh(eventsListProvider),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: events.length,
                    itemBuilder: (_, i) => _EventCard(event: events[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// SECTION 6 — WIDGETS
// ═════════════════════════════════════════════════════════════════════════════

class _EventTypeTab extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;

  const _EventTypeTab({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      // color: Colors.white,
      color: Color(0xFFFFF0F5),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          _TabChip(
            label: 'Public Party',
            isSelected: selected == 'public',
            onTap: () => onChanged('public'),
          ),
          const SizedBox(width: 10),
          _TabChip(
            label: 'Private Party',
            isSelected: selected == 'private',
            onTap: () => onChanged('private'),
          ),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF8B0045) : Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected ? const Color(0xFF8B0045) : Colors.grey[300]!,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: isSelected ? Colors.white : Colors.black54,
        ),
      ),
    ),
  );
}

class _ActiveFilterBar extends StatelessWidget {
  final EventFilterState filter;
  final VoidCallback onClear;

  const _ActiveFilterBar({required this.filter, required this.onClear});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: const Color(0xFF8B0045).withValues(alpha: 0.06),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    child: Row(
      children: [
        const Icon(Icons.search, size: 14, color: Color(0xFF8B0045)),
        const SizedBox(width: 6),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              if (filter.keyword.isNotEmpty)
                _Chip(label: '📝 "${filter.keyword}"'),
              if (filter.location.isNotEmpty)
                _Chip(label: '📍 "${filter.location}"'),
            ],
          ),
        ),
        GestureDetector(
          onTap: onClear,
          child: const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Text(
              'Clear',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF8B0045),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Chip extends StatelessWidget {
  final String label;

  const _Chip({required this.label});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: const Color(0xFF8B0045).withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      label,
      style: const TextStyle(fontSize: 11, color: Color(0xFF8B0045)),
    ),
  );
}

class _EventCard extends ConsumerWidget {
  final EventListItem event;

  const _EventCard({required this.event});

  String _fmt(String date, String time) {
    try {
      final p = date.split('-');
      if (p.length < 3) return date;
      const m = [
        '',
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
      final month = int.tryParse(p[1]) ?? 0;
      final day = int.tryParse(p[2]) ?? 0;
      final tp = time.split(':');
      int h = int.tryParse(tp[0]) ?? 0;
      final min = tp.length > 1 ? tp[1] : '00';
      final per = h >= 12 ? 'pm' : 'am';
      h = h % 12;
      if (h == 0) h = 12;
      return '${m[month]} $day, ${p[0]}  $h:$min $per';
    } catch (_) {
      return date;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fullyPaidEvents = ref.watch(fullyPaidEventsProvider);
    final isFullyPaidLocally = fullyPaidEvents.contains(event.id);
    final isPartial = event.isPartial && !isFullyPaidLocally;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: CachedNetworkImage(
              imageUrl: event.eventImage,
              width: double.infinity,
              height: 170,
              fit: BoxFit.cover,
              errorWidget: (_, url, _) => Container(
                width: double.infinity,
                height: 170,
                color: Colors.grey[200],
                child: const Icon(
                  Icons.image_not_supported,
                  color: Colors.grey,
                  size: 40,
                ),
              ),
              placeholder: (_, url) => Container(
                width: double.infinity,
                height: 170,
                color: Colors.grey[100],
                child: const Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF8B0045),
                  ),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name + badge
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        event.eventName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: event.eventType == 'public'
                            ? const Color(0xFF8B0045).withValues(alpha: 0.1)
                            : const Color(0xFF1A0A2E).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        event.eventType == 'public' ? 'Public' : 'Private',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: event.eventType == 'public'
                              ? const Color(0xFF8B0045)
                              : const Color(0xFF1A0A2E),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Date
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 12,
                      color: Colors.black45,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${_fmt(event.eventFromDate, event.eventFromTime)}  –  ${_fmt(event.eventToDate, event.eventToTime)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black54,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),

                // Location
                if (event.formattedAddress.isNotEmpty ||
                    event.cityName.isNotEmpty)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: 12,
                        color: Color(0xFF8B0045),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          event.formattedAddress.isNotEmpty
                              ? event.formattedAddress
                              : event.cityName,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                const SizedBox(height: 10),

                // Gender symbols + Person icon row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.female, size: 20, color: Color(0xFFFF4081)),
                        Icon(Icons.male, size: 20, color: Color(0xFF00E5FF)),
                        SizedBox(width: 6),
                        Icon(Icons.female, size: 20, color: Color(0xFFFF4081)),
                        Icon(Icons.female, size: 20, color: Color(0xFFFF4081)),
                        SizedBox(width: 6),
                        Icon(Icons.female, size: 20, color: Color(0xFFFF4081)),
                        Icon(Icons.male, size: 20, color: Color(0xFF00E5FF)),
                        SizedBox(width: 6),
                        Icon(Icons.male, size: 20, color: Color(0xFF00E5FF)),
                        SizedBox(width: 6),
                        Icon(Icons.female, size: 20, color: Color(0xFFFF4081)),
                        SizedBox(width: 6),
                        Icon(
                          Icons.transgender,
                          size: 20,
                          color: Color(0xFFAB47BC),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EventBookedUserListScreen(
                              eventId: event.id,
                              eventName: event.eventName,
                            ),
                          ),
                        );
                      },
                      child: const Icon(
                        Icons.person_outline,
                        color: Color(0xFFFF4081),
                        size: 20,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Conditional button row / buy ticket button
                if (event.isBooked)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.check_circle,
                              color: Color(0xFF4CAF50),
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isPartial ? 'Partially Paid' : 'Booked',
                              style: const TextStyle(
                                color: Color(0xFF4CAF50),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        if (isPartial)
                          ElevatedButton.icon(
                            onPressed: () =>
                                _handlePayNow(context, ref, event.id),
                            icon: const Icon(Icons.payment, size: 14),
                            label: const Text(
                              'Pay Now',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF8B0045),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          )
                        else
                          TextButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    EventTicketScreen(eventId: event.id),
                              ),
                            ),
                            icon: const Icon(
                              Icons.confirmation_number_outlined,
                              size: 14,
                              color: Color(0xFF1B0318),
                            ),
                            label: const Text(
                              'View Ticket',
                              style: TextStyle(
                                color: Color(0xFF1B0318),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                      ],
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EventDetailScreen(
                            eventId: event.id,
                            onPaymentSuccess: (res) {
                              ref.refresh(eventsListProvider);
                            },
                          ),
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(
                          0xFF1B0318,
                        ), // Dark purple/maroon
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Buy Ticket',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final Object err;
  final VoidCallback onRetry;

  const _ErrorView({required this.err, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 60, color: Color(0xFF8B0045)),
          const SizedBox(height: 16),
          const Text(
            'Failed to load events',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          // Text(
          //   err.toString(),
          //   textAlign: TextAlign.center,
          //   style: const TextStyle(color: Colors.grey, fontSize: 12),
          // ),
          // const SizedBox(height: 20),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8B0045),
            ),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, color: Colors.white, size: 18),
            label: const Text('Retry', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ),
  );
}

class _EmptyView extends StatelessWidget {
  final bool hasFilter;
  final VoidCallback onClearFilter;

  const _EmptyView({required this.hasFilter, required this.onClearFilter});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            hasFilter ? Icons.search_off : Icons.event_busy_outlined,
            size: 70,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            hasFilter ? 'No events match your search' : 'No events available',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black54,
            ),
            textAlign: TextAlign.center,
          ),
          if (hasFilter) ...[
            const SizedBox(height: 8),
            const Text(
              'Try different keywords or clear the filter',
              style: TextStyle(fontSize: 13, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onClearFilter,
              icon: const Icon(Icons.clear, color: Color(0xFF8B0045), size: 16),
              label: const Text(
                'Clear Filter',
                style: TextStyle(color: Color(0xFF8B0045)),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF8B0045)),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// FILTER RESULT MODEL
// ─────────────────────────────────────────────────────────────────────────────

class EventFilterResult {
  final String keyword;
  final String location;

  const EventFilterResult({required this.keyword, required this.location});

  bool get isEmpty => keyword.trim().isEmpty && location.trim().isEmpty;

  @override
  String toString() =>
      'EventFilterResult(keyword: "$keyword", location: "$location")';
}

// ─────────────────────────────────────────────────────────────────────────────
// DIALOG ENTRY POINT
// ─────────────────────────────────────────────────────────────────────────────

class EventFilterDialog {
  /// Shows the filter dialog.
  /// Returns [EventFilterResult] if user tapped OK,
  /// or null if dismissed/cancelled.
  static Future<EventFilterResult?> show(
    BuildContext context, {
    String initialKeyword = '',
    String initialLocation = '',
  }) {
    return showDialog<EventFilterResult>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (_) => _EventFilterDialogBody(
        initialKeyword: initialKeyword,
        initialLocation: initialLocation,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DIALOG BODY
// ─────────────────────────────────────────────────────────────────────────────

class _EventFilterDialogBody extends StatefulWidget {
  final String initialKeyword;
  final String initialLocation;

  const _EventFilterDialogBody({
    required this.initialKeyword,
    required this.initialLocation,
  });

  @override
  State<_EventFilterDialogBody> createState() => _EventFilterDialogBodyState();
}

class _EventFilterDialogBodyState extends State<_EventFilterDialogBody> {
  late final TextEditingController _keywordCtrl;
  late final TextEditingController _locationCtrl;
  final FocusNode _keywordFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _keywordCtrl = TextEditingController(text: widget.initialKeyword);
    _locationCtrl = TextEditingController(text: widget.initialLocation);

    // Auto-focus keyword field
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _keywordFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _keywordCtrl.dispose();
    _locationCtrl.dispose();
    _keywordFocus.dispose();
    super.dispose();
  }

  void _onOk() {
    Navigator.of(context).pop(
      EventFilterResult(
        keyword: _keywordCtrl.text.trim(),
        location: _locationCtrl.text.trim(),
      ),
    );
  }

  void _onClear() {
    _keywordCtrl.clear();
    _locationCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 80),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A0A2E), // dark purple bg — matches screenshot
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Search Event Name ──────────────────────────────────────
            _FilterField(
              controller: _keywordCtrl,
              focusNode: _keywordFocus,
              hint: 'Search Event Name...',
              icon: Icons.search,
              onSubmitted: (_) =>
                  _locationCtrl.selection = TextSelection.fromPosition(
                    TextPosition(offset: _locationCtrl.text.length),
                  ),
            ),

            const SizedBox(height: 8),

            // ── Search Location ────────────────────────────────────────
            _FilterField(
              controller: _locationCtrl,
              hint: 'Search Location...',
              icon: Icons.location_on_outlined,
              onSubmitted: (_) => _onOk(),
            ),

            const SizedBox(height: 8),

            // ── OK Button ──────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _onOk,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black87,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text(
                  'Ok',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
            ),

            // ── Clear (optional subtle link) ───────────────────────────
            TextButton(
              onPressed: _onClear,
              child: const Text(
                'Clear filters',
                style: TextStyle(fontSize: 12, color: Colors.white54),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// REUSABLE FILTER FIELD
// ─────────────────────────────────────────────────────────────────────────────

class _FilterField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;

  const _FilterField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.focusNode,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.next,
      style: const TextStyle(fontSize: 14, color: Colors.black87),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 14, color: Colors.black38),
        prefixIcon: Icon(icon, size: 18, color: Colors.black38),
        suffixIcon: ListenableBuilder(
          listenable: controller,
          builder: (_, _) => controller.text.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    controller.clear();
                  },
                  child: const Icon(
                    Icons.close,
                    size: 16,
                    color: Colors.black38,
                  ),
                )
              : const SizedBox.shrink(),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF8B0045), width: 1.5),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CONVENIENCE FILTER ICON BUTTON — drop in your AppBar actions
// ─────────────────────────────────────────────────────────────────────────────

/// A filter icon button that opens the dialog and calls [onFilter] with result.
///
/// Example usage in AppBar:
///   actions: [
///     EventFilterButton(
///       onFilter: (result) {
///         // result.keyword, result.location
///         ref.read(eventFilterProvider.notifier).apply(result);
///       },
///     ),
///   ]
class EventFilterButton extends StatefulWidget {
  final void Function(EventFilterResult result) onFilter;
  final Color? iconColor;

  const EventFilterButton({super.key, required this.onFilter, this.iconColor});

  @override
  State<EventFilterButton> createState() => _EventFilterButtonState();
}

class _EventFilterButtonState extends State<EventFilterButton> {
  EventFilterResult _current = const EventFilterResult(
    keyword: '',
    location: '',
  );

  @override
  Widget build(BuildContext context) {
    final hasFilter = !_current.isEmpty;
    return Stack(
      alignment: Alignment.topRight,
      children: [
        IconButton(
          icon: Icon(
            Icons.tune,
            color:
                widget.iconColor ??
                (hasFilter ? const Color(0xFF8B0045) : Colors.black87),
          ),
          tooltip: 'Filter Events',
          onPressed: () async {
            final result = await EventFilterDialog.show(
              context,
              initialKeyword: _current.keyword,
              initialLocation: _current.location,
            );
            if (result != null) {
              setState(() => _current = result);
              widget.onFilter(result);
            }
          },
        ),
        // Red dot when filter is active
        if (hasFilter)
          Positioned(
            right: 10,
            top: 10,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Color(0xFF8B0045),
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }
}

class EventBookedUserListScreen extends StatefulWidget {
  final String eventId;
  final String eventName;

  const EventBookedUserListScreen({
    super.key,
    required this.eventId,
    required this.eventName,
  });

  @override
  State<EventBookedUserListScreen> createState() =>
      _EventBookedUserListScreenState();
}

class _EventBookedUserListScreenState extends State<EventBookedUserListScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<dynamic> _users = [];

  @override
  void initState() {
    super.initState();
    _fetchBookedUsers();
  }

  Future<void> _fetchBookedUsers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await _Token.get();
      final response = await http.post(
        Uri.parse(
          'https://app.beatflirtevent.com/App/events/get_all_event_book_user',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          if (token.isNotEmpty) ...{
            'Authorization': 'Bearer $token',
            'access-token': token,
          },
        },
        body: jsonEncode({'event_id': widget.eventId.toString()}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == "200") {
          setState(() {
            _users = data['data'] ?? [];
            _isLoading = false;
          });
        } else {
          setState(() {
            _errorMessage = data['message'] ?? 'Failed to retrieve users';
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _errorMessage = 'Server error: ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Connection error: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color maroonColor = Color(0xFF8B0045);
    const Color bgColor = Color(0xFFFFF4FA);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Event Booked User List',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E0320),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: Colors.white,
                      size: 16,
                    ),
                    label: const Text(
                      'Back',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: maroonColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      elevation: 0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Users List/Grid
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: maroonColor),
                      )
                    : _errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: Colors.red,
                                fontSize: 16,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: _fetchBookedUsers,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: maroonColor,
                              ),
                              child: const Text(
                                'Retry',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      )
                    : _users.isEmpty
                    ? const Center(
                        child: Text(
                          'No users have booked this event yet.',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      )
                    : GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 16,
                              childAspectRatio: 0.85,
                            ),
                        itemCount: _users.length,
                        itemBuilder: (context, index) {
                          final user = _users[index];
                          final username = user['username'] ?? 'User';
                          final age = user['age']?.toString() ?? '';

                          // Extract profile image safely
                          String imageUrl =
                              'https://app.beatflirtevent.com/assets/img/male.png';
                          if (user['image'] != null &&
                              user['image'] is List &&
                              (user['image'] as List).isNotEmpty) {
                            imageUrl =
                                user['image'][0]['profile_image'] ?? imageUrl;
                          }

                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                // Profile Image Avatar
                                Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.grey.shade100,
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.05),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: ClipOval(
                                    child: CachedNetworkImage(
                                      imageUrl: imageUrl,
                                      fit: BoxFit.cover,
                                      errorWidget: (_, url, _) => const Icon(
                                        Icons.person,
                                        size: 40,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ),
                                ),

                                // Username
                                Text(
                                  username,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),

                                // Age
                                if (age.isNotEmpty)
                                  Text(
                                    'Age: $age',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),

                                // View Profile Button
                                SizedBox(
                                  width: double.infinity,
                                  height: 32,
                                  child: OutlinedButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              BeatSingleUserProfileScreen(
                                                userId: user['id']?.toString(),
                                              ),
                                        ),
                                      );
                                    },
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                        color: maroonColor,
                                        width: 1,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      padding: EdgeInsets.zero,
                                    ),
                                    child: const Text(
                                      'View Profile',
                                      style: TextStyle(
                                        color: maroonColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _handlePayNow(
  BuildContext context,
  WidgetRef ref,
  String eventId, {
  VoidCallback? onPaymentSuccess,
}) async {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(
      child: CircularProgressIndicator(color: Color(0xFF8B0045)),
    ),
  );

  try {
    final token = await _Token.get();
    final response = await http.post(
      Uri.parse(
        'https://app.beatflirtevent.com/App/events/get_single_ticket_booking',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        'access-token': token,
      },
      body: jsonEncode({'event_id': eventId}),
    );

    Navigator.pop(context); // Close loading dialog

    if (response.statusCode == 200) {
      final Map<String, dynamic> body = jsonDecode(response.body);
      if (body['status']?.toString() == '200' && body['data'] != null) {
        final data = body['data'] as Map<String, dynamic>;
        final booking =
            data['event_booking_details'] as Map<String, dynamic>? ?? {};
        final paidInstallmentsList =
            data['ticket_booking_partial_payment'] as List? ?? [];
        final paidCount = paidInstallmentsList.length;
        final installmentsQty =
            int.tryParse(booking['payment_type_qty']?.toString() ?? '') ?? 5;

        // ── DEBUG: log exact values to understand the issue ──
        print('═══════════════════════════════════════════');
        print(
          '[INSTALLMENT DEBUG] payment_type_qty raw = ${booking['payment_type_qty']}',
        );
        print('[INSTALLMENT DEBUG] installmentsQty parsed = $installmentsQty');
        print('[INSTALLMENT DEBUG] paidCount (list length) = $paidCount');
        print(
          '[INSTALLMENT DEBUG] paidInstallmentsList = $paidInstallmentsList',
        );
        print(
          '[INSTALLMENT DEBUG] Will show ticket? ${paidCount >= installmentsQty}',
        );
        print('═══════════════════════════════════════════');

        if (installmentsQty <= 0) {
          // All paid! Mark locally as fully paid and directly show the ticket
          ref
              .read(fullyPaidEventsProvider.notifier)
              .update((set) => {...set, eventId});
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => EventTicketScreen(eventId: eventId),
            ),
          );
          return;
        }

        showDialog<void>(
          context: context,
          builder: (_) => PartialPaymentOptionDialog(
            data: data,
            ref: ref,
            onPaymentSuccess: onPaymentSuccess,
          ),
        );
      } else {
        _showError(
          context,
          body['message'] ?? 'Failed to load booking details',
        );
      }
    } else {
      _showError(
        context,
        'Server returned error status: ${response.statusCode}',
      );
    }
  } catch (e) {
    Navigator.pop(context); // Close loading dialog
    _showError(context, 'Error occurred: $e');
  }
}

void _showError(BuildContext context, String message) {
  showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Error'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

class PartialPaymentOptionDialog extends StatelessWidget {
  final Map<String, dynamic> data;
  final WidgetRef ref;
  final VoidCallback? onPaymentSuccess;

  const PartialPaymentOptionDialog({
    super.key,
    required this.data,
    required this.ref,
    this.onPaymentSuccess,
  });

  static const Color maroonColor = Color(0xFF560827);

  double _toDouble(dynamic val) {
    if (val == null) return 0.0;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString()) ?? 0.0;
  }

  String _money(double value) => '\$${value.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final booking =
        data['event_booking_details'] as Map<String, dynamic>? ?? {};
    final eventId = data['id']?.toString() ?? '';
    // booking['id'] is not returned by the API — use event_id + user_id as the booking reference.
    // The payment API's ticket_booking_id is the event_id from the booking details.
    final ticketBookingId =
        booking['ticket_booking_id']?.toString() ??
        booking['id']?.toString() ??
        booking['event_id']?.toString() ??
        eventId;

    final totalAmount = _toDouble(booking['total_amount']);
    // partial_payment_amount_without_fee is the initial installment amount (paid at booking)
    final firstInstallmentAmount = _toDouble(
      booking['partial_payment_amount_without_fee'],
    );
    final partialFee = _toDouble(booking['partial_payment_fee']);
    // Total already paid = first installment (without fee) at booking time
    final alreadyPaidAmount = firstInstallmentAmount;
    // Due amount = what remains after the initial booking payment
    final dueAmount = totalAmount - alreadyPaidAmount;

    // payment_type_qty = number of REMAINING installments (after the initial booking payment)
    final installmentsQty =
        int.tryParse(booking['payment_type_qty']?.toString() ?? '') ?? 5;
    // Each remaining installment amount
    final installmentAmount = installmentsQty > 0
        ? dueAmount / installmentsQty
        : dueAmount;
    final installmentFee = partialFee;
    final installmentTotal = installmentAmount + installmentFee;

    // Number of remaining installments that have been paid (after the booking)
    final paidInstallmentsList =
        data['ticket_booking_partial_payment'] as List? ?? [];
    final paidCount = paidInstallmentsList.length;

    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: 650,
        constraints: const BoxConstraints(maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF3B0827), Color(0xFF5E1D31)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Partial Payment Option',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _summaryLine('Total Amount', _money(totalAmount)),
                    _summaryLine(
                      'Initial Payment (Paid)',
                      _money(alreadyPaidAmount + partialFee),
                    ),
                    _summaryLine('Installment Fee', _money(partialFee)),
                    const Divider(height: 24),
                    _summaryLine(
                      'Remaining Balance',
                      _money(dueAmount),
                      isBold: true,
                    ),
                    _summaryLine(
                      'Each Installment',
                      _money(installmentTotal),
                      isBold: false,
                    ),
                    const Divider(height: 24),
                    _summaryLine(
                      'Paid Installments',
                      '$paidCount / ${paidCount + installmentsQty}',
                      isBold: true,
                    ),
                    const SizedBox(height: 24),

                    const Text(
                      'Payment Installments',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Table(
                      columnWidths: const {
                        0: FlexColumnWidth(2.5),
                        1: FlexColumnWidth(1.5),
                        2: FlexColumnWidth(2.5),
                        3: FlexColumnWidth(2.5),
                        4: FixedColumnWidth(70),
                      },
                      defaultVerticalAlignment:
                          TableCellVerticalAlignment.middle,
                      children: [
                        TableRow(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                          ),
                          children: const [
                            Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Text(
                                'Amount',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Text(
                                'Fee',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Text(
                                'Total',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Text(
                                'Date Paid',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Text(
                                'Status',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                        ...List.generate(paidCount + installmentsQty, (i) {
                          final isPaid = i < paidCount;
                          final isNextToPay = i == paidCount;

                          final isDownPayment = i == 0;
                          final rowAmount = isDownPayment
                              ? firstInstallmentAmount
                              : installmentAmount;
                          final rowFee = isDownPayment
                              ? partialFee
                              : installmentFee;
                          final rowTotal = isDownPayment
                              ? (firstInstallmentAmount + partialFee)
                              : installmentTotal;

                          // Get payment date for paid rows from the API list
                          final paidItem =
                              isPaid && i < paidInstallmentsList.length
                              ? paidInstallmentsList[i] as Map<String, dynamic>?
                              : null;
                          final paidDate =
                              paidItem?['created']?.toString() ??
                              paidItem?['payment_date']?.toString() ??
                              paidItem?['date']?.toString() ??
                              '';

                          return TableRow(
                            decoration: BoxDecoration(
                              color: isPaid ? const Color(0xFFF0FFF4) : null,
                              border: Border(
                                bottom: BorderSide(color: Colors.grey.shade200),
                              ),
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text(
                                  _money(rowAmount),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isPaid
                                        ? Colors.green.shade700
                                        : Colors.black87,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text(
                                  _money(rowFee),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isPaid
                                        ? Colors.green.shade700
                                        : Colors.black87,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text(
                                  _money(rowTotal),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isPaid
                                        ? Colors.green.shade700
                                        : Colors.black87,
                                  ),
                                ),
                              ),
                              // Date Paid column
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text(
                                  isPaid ? paidDate : '—',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isPaid
                                        ? Colors.green.shade600
                                        : Colors.grey.shade400,
                                  ),
                                ),
                              ),
                              // Status column
                              Padding(
                                padding: const EdgeInsets.all(6.0),
                                child: isPaid
                                    ? const Center(
                                        child: Text(
                                          '✓ Paid',
                                          style: TextStyle(
                                            color: Colors.green,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      )
                                    : isNextToPay
                                    ? Center(
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: maroonColor,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            minimumSize: Size.zero,
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                          ),
                                          onPressed: () {
                                            Navigator.of(context).pop();
                                            showDialog<void>(
                                              context: context,
                                              builder: (_) =>
                                                  PartialPaymentFormDialog(
                                                    eventId: eventId,
                                                    ticketBookingId:
                                                        ticketBookingId,
                                                    installmentTotal:
                                                        installmentTotal,
                                                    installmentAmount:
                                                        installmentAmount,
                                                    partialFee: installmentFee,
                                                    dueAmount: dueAmount,
                                                    remainingInstallments:
                                                        installmentsQty,
                                                    ref: ref,
                                                    onPaymentSuccess:
                                                        onPaymentSuccess,
                                                  ),
                                            );
                                          },
                                          child: const Text(
                                            'Pay',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      )
                                    : Center(
                                        child: Text(
                                          '🔒',
                                          style: TextStyle(
                                            color: Colors.grey.shade400,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryLine(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: Colors.black87,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}

class PartialPaymentFormDialog extends StatefulWidget {
  final String eventId;
  final String ticketBookingId;

  /// Installment amount WITH fee (the 'amount' field sent to API)
  final double installmentTotal;

  /// Installment amount WITHOUT fee (the 'partial_amount' field sent to API)
  final double installmentAmount;

  /// Fee per installment (the 'partial_payment_fee' field)
  final double partialFee;

  /// Total remaining balance after booking payment (dueAmount)
  final double dueAmount;

  /// Number of remaining installments still to be paid
  final int remainingInstallments;
  final WidgetRef ref;
  final VoidCallback? onPaymentSuccess;

  const PartialPaymentFormDialog({
    super.key,
    required this.eventId,
    required this.ticketBookingId,
    required this.installmentTotal,
    required this.installmentAmount,
    required this.partialFee,
    required this.dueAmount,
    required this.remainingInstallments,
    required this.ref,
    this.onPaymentSuccess,
  });

  @override
  State<PartialPaymentFormDialog> createState() =>
      _PartialPaymentFormDialogState();
}

class _PartialPaymentFormDialogState extends State<PartialPaymentFormDialog> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _cardNumberController = TextEditingController();
  final TextEditingController _cvvController = TextEditingController();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _middleNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _address1Controller = TextEditingController();
  final TextEditingController _address2Controller = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _zipController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  String? _selectedMonth;
  String? _selectedYear;
  String? _selectedCountryId;
  String? _selectedStateName;

  List<Map<String, dynamic>> _countries = [];
  List<Map<String, dynamic>> _states = [];

  bool _isLoadingCountries = false;
  bool _isLoadingStates = false;
  bool _isProcessing = false;

  final List<String> _months = [
    '01',
    '02',
    '03',
    '04',
    '05',
    '06',
    '07',
    '08',
    '09',
    '10',
    '11',
    '12',
  ];
  final List<String> _years = List.generate(
    15,
    (index) => (DateTime.now().year + index).toString(),
  );

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    await _fetchCountries();
    await _loadPaymentDetailsFromPrefs();
  }

  Future<void> _loadPaymentDetailsFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _cardNumberController.text = prefs.getString('partial_card_number') ?? '';
      _cvvController.text = prefs.getString('partial_card_cvv') ?? '';
      _firstNameController.text = prefs.getString('partial_first_name') ?? '';
      _middleNameController.text = prefs.getString('partial_middle_name') ?? '';
      _lastNameController.text = prefs.getString('partial_last_name') ?? '';
      _address1Controller.text = prefs.getString('partial_address1') ?? '';
      _address2Controller.text = prefs.getString('partial_address2') ?? '';
      _cityController.text = prefs.getString('partial_city') ?? '';
      _zipController.text = prefs.getString('partial_zip') ?? '';
      _phoneController.text = prefs.getString('partial_phone') ?? '';

      final savedMonth = prefs.getString('partial_month') ?? '';
      if (_months.contains(savedMonth)) {
        _selectedMonth = savedMonth;
      }
      final savedYear = prefs.getString('partial_year') ?? '';
      if (_years.contains(savedYear)) {
        _selectedYear = savedYear;
      }

      final savedCountryId = prefs.getString('partial_country_id') ?? '';
      if (savedCountryId.isNotEmpty &&
          _countries.any((c) => c['id'] == savedCountryId)) {
        _selectedCountryId = savedCountryId;
        await _fetchStates(savedCountryId);
        final savedStateName = prefs.getString('partial_state_name') ?? '';
        if (_states.any((s) => s['name'] == savedStateName)) {
          _selectedStateName = savedStateName;
        }
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _savePaymentDetailsToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'partial_card_number',
        _cardNumberController.text.trim(),
      );
      await prefs.setString('partial_card_cvv', _cvvController.text.trim());
      await prefs.setString(
        'partial_first_name',
        _firstNameController.text.trim(),
      );
      await prefs.setString(
        'partial_middle_name',
        _middleNameController.text.trim(),
      );
      await prefs.setString(
        'partial_last_name',
        _lastNameController.text.trim(),
      );
      await prefs.setString(
        'partial_address1',
        _address1Controller.text.trim(),
      );
      await prefs.setString(
        'partial_address2',
        _address2Controller.text.trim(),
      );
      await prefs.setString('partial_city', _cityController.text.trim());
      await prefs.setString('partial_zip', _zipController.text.trim());
      await prefs.setString('partial_phone', _phoneController.text.trim());
      await prefs.setString('partial_month', _selectedMonth ?? '');
      await prefs.setString('partial_year', _selectedYear ?? '');
      await prefs.setString('partial_country_id', _selectedCountryId ?? '');
      await prefs.setString('partial_state_name', _selectedStateName ?? '');
    } catch (_) {}
  }

  Future<void> _fetchCountries() async {
    setState(() => _isLoadingCountries = true);
    try {
      final token = await _Token.get();
      final response = await http.get(
        Uri.parse('https://app.beatflirtevent.com/App/auth/getCountry'),
        headers: {'Authorization': 'Bearer $token', 'access-token': token},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status']?.toString() == '200' && data['data'] != null) {
          setState(() {
            _countries = (data['data'] as List)
                .map(
                  (e) => {
                    'id': e['id']?.toString() ?? '',
                    'name': e['name']?.toString() ?? '',
                  },
                )
                .toList();
          });
        }
      }
    } catch (_) {}
    setState(() => _isLoadingCountries = false);
  }

  Future<void> _fetchStates(String countryId) async {
    setState(() {
      _isLoadingStates = true;
      _states = [];
      _selectedStateName = null;
    });
    try {
      final token = await _Token.get();
      final response = await http.post(
        Uri.parse('https://app.beatflirtevent.com/App/auth/getState'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
          'access-token': token,
        },
        body: jsonEncode({'country_id': countryId}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status']?.toString() == '200' && data['data'] != null) {
          setState(() {
            _states = (data['data'] as List)
                .map(
                  (e) => {
                    'id': e['id']?.toString() ?? '',
                    'name': e['name']?.toString() ?? '',
                  },
                )
                .toList();
          });
        }
      }
    } catch (_) {}
    setState(() => _isLoadingStates = false);
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Color(0xFF560827), width: 1.5),
      ),
      errorStyle: const TextStyle(fontSize: 10, height: 0.8),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0, top: 4.0),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13,
          color: Colors.black87,
        ),
      ),
    );
  }

  Future<void> _submitPayment() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isProcessing = true);

    try {
      final token = await _Token.get();
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id') ?? '';

      // Derive the remaining balance-related fields
      // final_partial_amount = remaining balance (dueAmount) as integer
      final finalPartialAmount = widget.dueAmount.round();
      // partial_payment_fee_total = fee * number of remaining installments
      final partialPaymentFeeTotal =
          (widget.partialFee * widget.remainingInstallments).round();
      // partial_payment_amount = finalPartialAmount + partialPaymentFeeTotal
      final partialPaymentAmount = finalPartialAmount + partialPaymentFeeTotal;

      final payload = {
        'user_id': userId,
        'event_id': widget.eventId,
        'amount': widget.installmentTotal.round(),
        'partial_amount': widget.installmentAmount.round(),
        'partial_payment_fee': widget.partialFee.toStringAsFixed(0),
        'final_partial_amount': finalPartialAmount,
        'partial_payable_amount': finalPartialAmount,
        'partial_payment_amount': partialPaymentAmount,
        'partial_payment_fee_total': partialPaymentFeeTotal,
        'payment_type_qty': widget.remainingInstallments - 1,
        'cardNumber': _cardNumberController.text.trim(),
        'cardCode': _cvvController.text.trim(),
        'month': _selectedMonth,
        'year': _selectedYear,
        'first_name': _firstNameController.text.trim(),
        'middle_name': _middleNameController.text.trim(),
        'last_name': _lastNameController.text.trim(),
        'address1': _address1Controller.text.trim(),
        'address2': _address2Controller.text.trim(),
        'city': _cityController.text.trim(),
        'state': _selectedStateName ?? '',
        'country': _selectedCountryId ?? '',
        'phone': _phoneController.text.trim(),
        'pin_code': _zipController.text.trim(),
      };

      // ── DEBUG ──────────────────────────────────────────────────────────────
      print('══════════════════════════════════════════════');
      print(
        '[PAY] URL  : https://app.beatflirtevent.com/App/payment/remaining_partial_payment',
      );
      print('[PAY] PAYLOAD:');
      payload.forEach((k, v) => print('  $k: $v'));
      print('══════════════════════════════════════════════');
      // ──────────────────────────────────────────────────────────────────────

      final response = await http.post(
        Uri.parse(
          'https://app.beatflirtevent.com/App/payment/remaining_partial_payment',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
          'access-token': token,
        },
        body: jsonEncode(payload),
      );

      // ── DEBUG ──────────────────────────────────────────────────────────────
      print('[PAY] STATUS: ${response.statusCode}');
      print('[PAY] RESPONSE: ${response.body}');
      print('══════════════════════════════════════════════');
      // ──────────────────────────────────────────────────────────────────────

      setState(() => _isProcessing = false);

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status']?.toString() == '200') {
          // Save payment details for next installment autofill
          await _savePaymentDetailsToPrefs();

          Navigator.of(context).pop();
          _showSuccess(body['transaction_id'] ?? 'N/A');

          if (widget.remainingInstallments <= 1) {
            widget.ref
                .read(fullyPaidEventsProvider.notifier)
                .update((set) => {...set, widget.eventId});
          }

          widget.ref.refresh(eventsListProvider);
        } else {
          _showError(body['message'] ?? 'Payment failed. Please try again.');
        }
      } else {
        _showError('Server returned status code: ${response.statusCode}');
      }
    } catch (e) {
      setState(() => _isProcessing = false);
      _showError('An error occurred: $e');
    }
  }

  void _showSuccess(String transactionId) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: 380,
          padding: const EdgeInsets.all(0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Green header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 32),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF2E7D32), Color(0xFF4CAF50)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(51),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.white,
                        size: 50,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Payment Successful!',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              // Body
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Text(
                      'Thank you for your payment. Your installment has been recorded successfully.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.black54,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    // Transaction ID chip
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Transaction ID',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.black45,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            transactionId,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Buttons
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onPaymentSuccess?.call();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3B0827),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Done',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showError(String message) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 620,
          constraints: const BoxConstraints(maxHeight: 720),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 18,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF3B0827), Color(0xFF5E1D31)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Payment Details',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 22,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),

              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel('Card Number *'),
                        TextFormField(
                          controller: _cardNumberController,
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 14,
                          ),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(16),
                          ],
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Required';
                            if (v.length < 12 || v.length > 16) {
                              return 'Enter 12 to 16 digits';
                            }
                            return null;
                          },
                          decoration: _inputDecoration('Enter Card Number'),
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('Expiration Month *'),
                                  DropdownButtonFormField<String>(
                                    initialValue: _selectedMonth,
                                    isExpanded: true,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 14,
                                    ),
                                    validator: (v) =>
                                        v == null ? 'Required' : null,
                                    decoration: _inputDecoration('Month'),
                                    items: _months
                                        .map(
                                          (m) => DropdownMenuItem(
                                            value: m,
                                            child: Text(
                                              m,
                                              style: const TextStyle(
                                                color: Colors.black87,
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) =>
                                        setState(() => _selectedMonth = v),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('Expiry Year(YYYY) *'),
                                  DropdownButtonFormField<String>(
                                    initialValue: _selectedYear,
                                    isExpanded: true,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 14,
                                    ),
                                    validator: (v) =>
                                        v == null ? 'Required' : null,
                                    decoration: _inputDecoration('Year'),
                                    items: _years
                                        .map(
                                          (y) => DropdownMenuItem(
                                            value: y,
                                            child: Text(
                                              y,
                                              style: const TextStyle(
                                                color: Colors.black87,
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) =>
                                        setState(() => _selectedYear = v),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 1,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('CVV *'),
                                  TextFormField(
                                    controller: _cvvController,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 14,
                                    ),
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(4),
                                    ],
                                    validator: (v) {
                                      if (v == null || v.isEmpty) {
                                        return 'Required';
                                      }
                                      if (v.length < 3 || v.length > 4) {
                                        return 'Invalid';
                                      }
                                      return null;
                                    },
                                    decoration: _inputDecoration('CVV'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        _buildLabel('Amount (\$)'),
                        TextFormField(
                          initialValue: widget.installmentTotal.toStringAsFixed(
                            0,
                          ),
                          readOnly: true,
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 14,
                          ),
                          decoration: _inputDecoration('Amount'),
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('First Name *'),
                                  TextFormField(
                                    controller: _firstNameController,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 14,
                                    ),
                                    validator: (v) => v == null || v.isEmpty
                                        ? 'Required'
                                        : null,
                                    decoration: _inputDecoration('First Name'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('Middle Name'),
                                  TextFormField(
                                    controller: _middleNameController,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 14,
                                    ),
                                    decoration: _inputDecoration('Middle Name'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('Last Name *'),
                                  TextFormField(
                                    controller: _lastNameController,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 14,
                                    ),
                                    validator: (v) => v == null || v.isEmpty
                                        ? 'Required'
                                        : null,
                                    decoration: _inputDecoration('Last Name'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        _buildLabel('Address Line 1 *'),
                        TextFormField(
                          controller: _address1Controller,
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 14,
                          ),
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Required' : null,
                          decoration: _inputDecoration('Address Line 1'),
                        ),
                        const SizedBox(height: 12),

                        _buildLabel('Address Line 2'),
                        TextFormField(
                          controller: _address2Controller,
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 14,
                          ),
                          decoration: _inputDecoration('Address Line 2'),
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('Country *'),
                                  DropdownButtonFormField<String>(
                                    initialValue: _selectedCountryId,
                                    isExpanded: true,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 14,
                                    ),
                                    validator: (v) =>
                                        v == null ? 'Required' : null,
                                    decoration: _inputDecoration('Country'),
                                    items: _countries
                                        .map(
                                          (c) => DropdownMenuItem(
                                            value: c['id'].toString(),
                                            child: Text(
                                              c['name'].toString(),
                                              style: const TextStyle(
                                                color: Colors.black87,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) {
                                      setState(() => _selectedCountryId = v);
                                      if (v != null) _fetchStates(v);
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('State *'),
                                  DropdownButtonFormField<String>(
                                    initialValue: _selectedStateName,
                                    isExpanded: true,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 14,
                                    ),
                                    validator: (v) =>
                                        v == null ? 'Required' : null,
                                    decoration: _inputDecoration('State'),
                                    items: _states
                                        .map(
                                          (s) => DropdownMenuItem(
                                            value: s['name'].toString(),
                                            child: Text(
                                              s['name'].toString(),
                                              style: const TextStyle(
                                                color: Colors.black87,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) =>
                                        setState(() => _selectedStateName = v),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('City *'),
                                  TextFormField(
                                    controller: _cityController,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 14,
                                    ),
                                    validator: (v) => v == null || v.isEmpty
                                        ? 'Required'
                                        : null,
                                    decoration: _inputDecoration('City'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('Zip/Postal Code *'),
                                  TextFormField(
                                    controller: _zipController,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 14,
                                    ),
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(10),
                                    ],
                                    validator: (v) {
                                      if (v == null || v.isEmpty) {
                                        return 'Required';
                                      }
                                      if (v.trim().length < 3) {
                                        return 'Invalid zip';
                                      }
                                      return null;
                                    },
                                    decoration: _inputDecoration('Zip'),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildLabel('Phone Number *'),
                                  TextFormField(
                                    controller: _phoneController,
                                    style: const TextStyle(
                                      color: Colors.black87,
                                      fontSize: 14,
                                    ),
                                    keyboardType: TextInputType.phone,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9+\s-]'),
                                      ),
                                      LengthLimitingTextInputFormatter(15),
                                    ],
                                    validator: (v) {
                                      if (v == null || v.isEmpty) {
                                        return 'Required';
                                      }
                                      final cleanVal = v.replaceAll(
                                        RegExp(r'[^0-9]'),
                                        '',
                                      );
                                      if (cleanVal.length < 7 ||
                                          cleanVal.length > 15) {
                                        return 'Invalid phone';
                                      }
                                      return null;
                                    },
                                    decoration: _inputDecoration('Phone'),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        const Center(
                          child: Text(
                            '**Supports all major credit cards(Visa, Mastercard, Discover, American Express, japan Credit Bureau (JCB), Diners Club)**',
                            style: TextStyle(
                              color: Colors.red,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 24),

                        Center(
                          child: ElevatedButton(
                            onPressed: _submitPayment,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF560827),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 40,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            child: const Text(
                              'Buy',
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
            ],
          ),
        ),
      ),
    );
  }
}
