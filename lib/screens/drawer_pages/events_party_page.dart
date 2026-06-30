
import 'dart:convert';
import 'package:beatflirt/screens/drawer_pages/event_booking_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:beatflirt/single_user_profile_screen.dart';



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
  });

  factory EventListItem.fromJson(Map<String, dynamic> j) => EventListItem(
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
  );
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
/// NOT autoDispose so the list is cached between navigations.
final eventsListProvider = FutureProvider<List<EventListItem>>((ref) async {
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
        centerTitle:true,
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
            child:
          InkWell(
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
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
              child: SvgPicture.network(
                _webAsset('assets/img/icons/filter.svg'),
                width: 20,
                height: 20,
                placeholderBuilder: (_) => const Icon(Icons.filter_alt, size: 20, color: _maroon),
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
    color: const Color(0xFF8B0045).withOpacity(0.06),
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
      color: const Color(0xFF8B0045).withOpacity(0.12),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      label,
      style: const TextStyle(fontSize: 11, color: Color(0xFF8B0045)),
    ),
  );
}

class _EventCard extends StatelessWidget {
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
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(0.07),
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
          child: Image.network(
            event.eventImage,
            width: double.infinity,
            height: 170,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: double.infinity,
              height: 170,
              color: Colors.grey[200],
              child: const Icon(
                Icons.image_not_supported,
                color: Colors.grey,
                size: 40,
              ),
            ),
            loadingBuilder: (_, child, prog) => prog == null
                ? child
                : Container(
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
                          ? const Color(0xFF8B0045).withOpacity(0.1)
                          : const Color(0xFF1A0A2E).withOpacity(0.1),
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
                      Icon(Icons.transgender, size: 20, color: Color(0xFFAB47BC)),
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

              // Full-width Buy Ticket button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EventDetailScreen(eventId: event.id),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1B0318), // Dark purple/maroon
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                    ),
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
      barrierColor: Colors.black.withOpacity(0.55),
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
          builder: (_, __) => controller.text.isNotEmpty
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
  State<EventBookedUserListScreen> createState() => _EventBookedUserListScreenState();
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
        Uri.parse('https://app.beatflirtevent.com/App/events/get_all_event_book_user'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          if (token.isNotEmpty) ...{
            'Authorization': 'Bearer $token',
            'access-token': token,
          }
        },
        body: jsonEncode({
          'event_id': widget.eventId.toString(),
        }),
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
                    icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 16),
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
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                                  style: const TextStyle(color: Colors.red, fontSize: 16),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton(
                                  onPressed: _fetchBookedUsers,
                                  style: ElevatedButton.styleFrom(backgroundColor: maroonColor),
                                  child: const Text('Retry', style: TextStyle(color: Colors.white)),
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
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
                                  String imageUrl = 'https://app.beatflirtevent.com/assets/img/male.png';
                                  if (user['image'] != null && user['image'] is List && (user['image'] as List).isNotEmpty) {
                                    imageUrl = user['image'][0]['profile_image'] ?? imageUrl;
                                  }

                                  return Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.04),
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
                                            border: Border.all(color: Colors.grey.shade100, width: 2),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.05),
                                                blurRadius: 4,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: ClipOval(
                                            child: Image.network(
                                              imageUrl,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => const Icon(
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
                                                  builder: (_) => BeatSingleUserProfileScreen(
                                                    userId: user['id']?.toString(),
                                                  ),
                                                ),
                                              );
                                            },
                                            style: OutlinedButton.styleFrom(
                                              side: const BorderSide(color: maroonColor, width: 1),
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
