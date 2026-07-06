import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../model/event_model.dart';
import '../model/event_filter_model.dart';

class _Token {
  static const _key = 'auth_token';
  static Future<String> get() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_key) ?? '';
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

const _eventsApiUrl =
    'https://app.beatflirtevent.com/App/events/get_all_events';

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
