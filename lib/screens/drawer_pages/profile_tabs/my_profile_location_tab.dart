import 'dart:async';
import 'dart:convert';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:beatflirt/model/location_model.dart';
import '../../../core/utils/custom_snackbar.dart';
import '../../../providers/profile_provider.dart';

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
  LocationTabState build() {
    final profileState = ref.watch(profileProvider);
    final user = profileState.profile;
    
    // Fallback if not loaded
    if (user == null) {
      return const LocationTabState();
    }
    
    final String initialLocation = user.locationDisplay;
        
    return LocationTabState(
      selectedLocation: initialLocation,
      selectedLat: double.tryParse(user.lat ?? ''),
      selectedLng: double.tryParse(user.lng ?? ''),
    );
  }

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
      CustomSnackbar.show(
        'Location Detection',
        error,
        isError: true,
      );
    }
  }

  Future<void> _searchLocations(String query) async {
    final error = await ref
        .read(locationTabProvider.notifier)
        .searchLocations(query);
    if (error != null && mounted) {
      CustomSnackbar.show(
        'Location Search',
        error,
        isError: true,
      );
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
        color: const Color(0xFFFAF0F6), // Clean premium rose canvas background
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFEADBEC)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF3B0827).withValues(alpha: 0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your Current location is',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                state.selectedLocation,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 18),
              // Custom search input bar exactly like reference
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFF8B4D73), width: 1.2),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          onTapOutside: (_) {
                            FocusManager.instance.primaryFocus!.unfocus();
                          },
                          controller: _searchController,
                          textInputAction: TextInputAction.search,
                          onChanged: _onSearchChanged,
                          onSubmitted: _searchLocations,
                          decoration: const InputDecoration(
                            hintText: 'Enter Location',
                            hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: state.isSearching
                          ? null
                          : () => _searchLocations(_searchController.text),
                      child: Container(
                        width: 54,
                        height: double.infinity,
                        decoration: const BoxDecoration(
                          color: Color(0xFF3B0827), // Burgundy button color
                          borderRadius: BorderRadius.only(
                            topRight: Radius.circular(22.8),
                            bottomRight: Radius.circular(22.8),
                          ),
                        ),
                        child: Center(
                          child: state.isSearching
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : const Icon(Icons.search, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Autocomplete suggestions panel
              if (state.suggestions.isNotEmpty)
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    constraints: const BoxConstraints(maxHeight: 180),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFFE8E0F2)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: state.suggestions.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = state.suggestions[index];
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.location_on_outlined, size: 16),
                          title: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () {
                            notifier.selectSuggestion(item);
                            _searchController.text = item.name;
                          },
                        );
                      },
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              // Update locations button
              SizedBox(
                height: 44,
                child: ElevatedButton(
                  onPressed: () async {
                    try {
                      final locationLabel = state.selectedLocation;
                      final latVal = state.selectedLat?.toString() ?? '';
                      final lngVal = state.selectedLng?.toString() ?? '';
                      
                      await ref.read(profileProvider.notifier).updateProfile({
                        'lat': latVal,
                        'lng': lngVal,
                        'city': locationLabel,
                        'address': locationLabel,
                      });
                      
                      CustomSnackbar.show(
                        'Success',
                        'Location preferences updated',
                        isError: false,
                      );
                    } catch (e) {
                      CustomSnackbar.show(
                        'Error',
                        'Failed to update location: $e',
                        isError: true,
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B0827), // Dark burgundy
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Update Locations',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
      ),
      )
    );
  }
}
