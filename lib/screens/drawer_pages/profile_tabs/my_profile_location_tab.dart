
import 'dart:async';
import 'dart:convert';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

// --- MODEL ---
class LocationSuggestion {
  const LocationSuggestion({
    required this.name,
    required this.placeId,
  });

  final String name;
  final String placeId;
}

// --- STATE ---
class LocationTabState {
  final bool isLoadingCurrent;
  final bool isSearching;
  final List<LocationSuggestion> suggestions;
  final String selectedLocation;
  final double? selectedLat;
  final double? selectedLng;
  final double distanceKm;
  final bool showOnlyNearby;

  const LocationTabState({
    this.isLoadingCurrent = false,
    this.isSearching = false,
    this.suggestions = const [],
    this.selectedLocation = 'No location selected',
    this.selectedLat,
    this.selectedLng,
    this.distanceKm = 25,
    this.showOnlyNearby = true,
  });

  LocationTabState copyWith({
    bool? isLoadingCurrent,
    bool? isSearching,
    List<LocationSuggestion>? suggestions,
    String? selectedLocation,
    double? selectedLat,
    double? selectedLng,
    double? distanceKm,
    bool? showOnlyNearby,
  }) {
    return LocationTabState(
      isLoadingCurrent: isLoadingCurrent ?? this.isLoadingCurrent,
      isSearching: isSearching ?? this.isSearching,
      suggestions: suggestions ?? this.suggestions,
      selectedLocation: selectedLocation ?? this.selectedLocation,
      selectedLat: selectedLat ?? this.selectedLat,
      selectedLng: selectedLng ?? this.selectedLng,
      distanceKm: distanceKm ?? this.distanceKm,
      showOnlyNearby: showOnlyNearby ?? this.showOnlyNearby,
    );
  }
}

// --- NOTIFIER ---
class LocationTabNotifier extends Notifier<LocationTabState> {
  @override
  LocationTabState build() => const LocationTabState();

  Future<void> selectSuggestion(LocationSuggestion item) async {
    state = state.copyWith(
      selectedLocation: item.name,
      suggestions: [],
    );
    try {
      final detailsUri = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/details/json?place_id=${item.placeId}&fields=geometry&key=AIzaSyDTYoTj_UeBdzy9d3_-kNngDpwqQIzKDJk',
      );
      final res = await http.get(detailsUri);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final geometry = decoded['result']?['geometry'];
        final lat = double.tryParse(geometry?['location']?['lat']?.toString() ?? '');
        final lng = double.tryParse(geometry?['location']?['lng']?.toString() ?? '');
        if (lat != null && lng != null) {
          state = state.copyWith(
            selectedLat: lat,
            selectedLng: lng,
          );
        }
      }
    } catch (e) {
      debugPrint('Error getting place details: $e');
    }
  }

  void updateDistanceKm(double v) {
    state = state.copyWith(distanceKm: v);
  }

  void updateShowOnlyNearby(bool v) {
    state = state.copyWith(showOnlyNearby: v);
  }

  Future<String?> fetchCurrentLocation() async {
    state = state.copyWith(isLoadingCurrent: true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await Geolocator.openLocationSettings();
        return 'Turn on GPS/location service and try again.';
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return 'Location permission denied. Please allow access.';
      }
      if (permission == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
        return 'Location permission is permanently denied. Enable it in app settings.';
      }

      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.best,
            timeLimit: Duration(seconds: 12),
          ),
        );
      } catch (_) {
        try {
          pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low,
              timeLimit: Duration(seconds: 12),
            ),
          );
        } catch (_) {
          pos = await Geolocator.getLastKnownPosition();
        }
      }
      if (pos == null) {
        return 'Unable to get current GPS position. Move outdoors and try again.';
      }

      String locationLabel = 'Current location detected';
      try {
        final marks = await placemarkFromCoordinates(
          pos.latitude,
          pos.longitude,
        );
        final place = marks.isNotEmpty ? marks.first : null;
        final label =
            [place?.locality, place?.administrativeArea, place?.country]
                .where((e) => e != null && e.trim().isNotEmpty)
                .map((e) => e?.trim())
                .join(', ');
        if (label.isNotEmpty) locationLabel = label;
      } catch (_) {}

      state = state.copyWith(
        selectedLat: pos.latitude,
        selectedLng: pos.longitude,
        selectedLocation: locationLabel.isEmpty
            ? 'Current location detected'
            : locationLabel,
      );
      return null;
    } catch (e) {
      return 'Could not fetch current location: $e';
    } finally {
      state = state.copyWith(isLoadingCurrent: false);
    }
  }

  Future<String?> searchLocations(String query) async {
    final q = query.trim();
    if (q.length < 2) {
      state = state.copyWith(isSearching: false, suggestions: []);
      return null;
    }
    state = state.copyWith(isSearching: true);
    try {
      final uri = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json?input=${Uri.encodeQueryComponent(q)}&key=AIzaSyDTYoTj_UeBdzy9d3_-kNngDpwqQIzKDJk',
      );
      final res = await http.get(uri);
      final decoded = jsonDecode(res.body);
      if (res.statusCode == 200 && decoded['predictions'] is List) {
        final items = (decoded['predictions'] as List)
            .whereType<Map>()
            .map(
              (m) => LocationSuggestion(
                name: (m['description'] ?? m['name'] ?? '').toString(),
                placeId: (m['place_id'] ?? '').toString(),
              ),
            )
            .where((e) => e.name.isNotEmpty && e.placeId.isNotEmpty)
            .toList();
        state = state.copyWith(suggestions: items);
      } else {
        state = state.copyWith(suggestions: []);
      }
      return null;
    } catch (_) {
      state = state.copyWith(suggestions: []);
      return 'Location search failed';
    } finally {
      state = state.copyWith(isSearching: false);
    }
  }
}

// --- PROVIDER ---
final locationTabProvider =
    NotifierProvider<LocationTabNotifier, LocationTabState>(
      LocationTabNotifier.new,
    );

// --- WIDGET ---
class MyProfileLocationTab extends ConsumerStatefulWidget {
  const MyProfileLocationTab({super.key});

  @override
  ConsumerState<MyProfileLocationTab> createState() =>
      _MyProfileLocationTabState();
}

class _MyProfileLocationTabState extends ConsumerState<MyProfileLocationTab> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  // @override
  // void initState() {
  //   super.initState();
  //   _fetchCurrentLocation();
  // }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchCurrentLocation();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchCurrentLocation() async {
    final error = await ref
        .read(locationTabProvider.notifier)
        .fetchCurrentLocation();
    if (error != null && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _searchLocations(String query) async {
    final error = await ref
        .read(locationTabProvider.notifier)
        .searchLocations(query);
    if (error != null && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _searchLocations(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(locationTabProvider);
    final notifier = ref.read(locationTabProvider.notifier);

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE8E0F2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Location Settings',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Auto-detect your location or search manually.',
              style: TextStyle(color: Colors.grey[700]),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: state.isLoadingCurrent
                        ? null
                        : _fetchCurrentLocation,
                    icon: state.isLoadingCurrent
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                    label: Text(
                      state.isLoadingCurrent
                          ? 'Detecting...'
                          : 'Use Current Location',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              onTapOutside: (_) {
                FocusManager.instance.primaryFocus!.unfocus();
              },
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: _onSearchChanged,
              onSubmitted: _searchLocations,
              decoration: InputDecoration(
                hintText: 'Search location (city, area, address)',
                suffixIcon: IconButton(
                  icon: state.isSearching
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                  onPressed: state.isSearching
                      ? null
                      : () => _searchLocations(_searchController.text),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE8E0F2)),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (state.suggestions.isNotEmpty)
              Container(
                constraints: const BoxConstraints(maxHeight: 220),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFE8E0F2)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: state.suggestions.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = state.suggestions[index];
                    return Material(
                      color: Colors.transparent,
                      child: ListTile(
                        dense: true,
                        leading: const Icon(Icons.location_on_outlined, size: 18),
                        title: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () {
                          notifier.selectSuggestion(item);
                          _searchController.text = item.name;
                        },
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 14),
            _infoRow(Icons.place_outlined, 'Selected', state.selectedLocation),
            _infoRow(
              Icons.map_outlined,
              'Coordinates',
              state.selectedLat == null
                  ? '--'
                  : '${state.selectedLat!.toStringAsFixed(5)}, ${state.selectedLng!.toStringAsFixed(5)}',
            ),
            const SizedBox(height: 16),
            Text(
              'Match Distance: ${state.distanceKm.round()} km',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Slider(
              value: state.distanceKm,
              min: 5,
              max: 200,
              divisions: 39,
              activeColor: const Color(0xFF220027),
              onChanged: (v) => notifier.updateDistanceKm(v),
            ),
            Material(
              color: Colors.transparent,
              child: SwitchListTile(
                value: state.showOnlyNearby,
                onChanged: (v) => notifier.updateShowOnlyNearby(v),
                contentPadding: EdgeInsets.zero,
                title: const Text('Show only nearby matches'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Location preferences updated')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF220027),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                child: const Text('Save Location'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.black54),
          const SizedBox(width: 8),
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w600)),
          Expanded(
            child: Text(value, style: TextStyle(color: Colors.grey[800])),
          ),
        ],
      ),
    );
  }
}
