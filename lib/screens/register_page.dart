import 'dart:ui';
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get/get.dart';
import 'package:beatflirt/Api_services/api_service.dart';
import 'package:beatflirt/model/location_model.dart';
import 'terms_and_conditions_popup_signup.dart';
import 'privacy_policy_signup.dart';
import '../core/utils/custom_snackbar.dart';

import '../providers/register_provider.dart';
import 'home_screen.dart';
import '../beatflirt_landing_page.dart';


class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _api = ApiService();

  // ── Controllers ──────────────────────────────────
  final TextEditingController _nameController            = TextEditingController();
  final TextEditingController _emailController           = TextEditingController();
  final TextEditingController _passwordController        = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final TextEditingController _locationController        = TextEditingController();

  // ── Profile & Gender ─────────────────────────────
  String  _profileType     = 'single';
  String? _singleGender;
  String? _coupleGenderFrom;
  String? _coupleGenderTo;

  // ── Terms ─────────────────────────────────────────
  bool _acceptedTerms  = false;
  bool _showTermsError = false;

  // ── Location fields (populated from autocomplete suggestions) ──
  String _lat              = '0.0';
  String _lng              = '0.0';
  String _placeId          = '';
  String _mapUrl           = '';
  String _formattedAddress = '';

  List<LocationSuggestion> _locationSuggestions = [];
  Timer? _locationDebounce;

  bool? _isUsernameAvailable;
  String? _usernameStatusMessage;
  Timer? _usernameDebounce;

  Future<void> _checkUsernameAvailability(String username) async {
    final name = username.trim();
    if (name.length < 2) {
      setState(() {
        _isUsernameAvailable = null;
        _usernameStatusMessage = null;
      });
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('https://app.beatflirtevent.com/App/user/getusername/$name'),
      );
      if (response.statusCode == 200 || response.statusCode == 404) {
        final data = json.decode(response.body);
        final status = data['status']?.toString();
        
        setState(() {
          if (status == '404') {
            _isUsernameAvailable = true;
            _usernameStatusMessage = 'The username is available.';
          } else {
            _isUsernameAvailable = false;
            _usernameStatusMessage = 'The username is already used.';
          }
        });
      } else {
        setState(() {
          _isUsernameAvailable = null;
          _usernameStatusMessage = null;
        });
      }
    } catch (e) {
      debugPrint('Error checking username: $e');
      setState(() {
        _isUsernameAvailable = null;
        _usernameStatusMessage = null;
      });
    }
  }

  Future<void> _searchLocations(String query) async {
    final q = query.trim();
    if (q.length < 2) {
      setState(() {
        _locationSuggestions = [];
      });
      return;
    }
    try {
      final items = await _api.searchPlacesAutocomplete(q);
      setState(() {
        _locationSuggestions = items;
      });
    } catch (e) {
      debugPrint('Error searching location: $e');
    }
  }

  Future<void> _selectLocationSuggestion(LocationSuggestion item) async {
    setState(() {
      _locationController.text = item.name;
      _formattedAddress = item.name;
      _placeId = item.placeId;
      _locationSuggestions = [];
    });
    try {
      final details = await _api.getPlaceDetails(item.placeId);
      if (details != null) {
        setState(() {
          _lat = details['lat'].toString();
          _lng = details['lng'].toString();
          _mapUrl = details['map_url'].toString();
        });
      }
    } catch (e) {
      debugPrint('Error getting place details: $e');
    }
  }

  void _onLocationChanged(String value) {
    _locationDebounce?.cancel();
    _locationDebounce = Timer(const Duration(milliseconds: 350), () {
      _searchLocations(value);
    });
  }

  // ── Assets ────────────────────────────────────────
  static const String _backgroundImage =
      // 'https://www.beatflirtevent.com/assets/img/login-img/signup.jpg';
      "assets/img/signup.jpg";

  static const String _logoImage =
      // 'https://www.beatflirtevent.com/assets/img/logo/logo.png';
      "assets/logo/logo.png";

  @override
  void dispose() {
    _locationDebounce?.cancel();
    _usernameDebounce?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  // ══════════════════════════════════════════════════
  // REGISTER — wired to both Single & Couple API
  // ══════════════════════════════════════════════════
  Future<void> _register() async {
    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      _showTermsError = !_acceptedTerms;
    });

    if (!_formKey.currentState!.validate() || !_acceptedTerms) return;

    final state = ref.read(registerProvider);
    if (state.isLoading) return;

    // Use location controller text as city / formatted address fallback
    final cityName         = _locationController.text.trim();
    final formattedAddress = _formattedAddress.isNotEmpty
        ? _formattedAddress
        : _locationController.text.trim();

    (String, bool)? result;

    // ════════════════════════════════════════════════
    // SINGLE
    // ════════════════════════════════════════════════
    if (_profileType == 'single') {
      if (_singleGender == null) {
        CustomSnackbar.show(
          "Required",
          "Please select your gender",
          isError: true,
        );
        return;
      }

      result = await ref.read(registerProvider.notifier).registerSingle(
        username:         _nameController.text.trim(),
        email:            _emailController.text.trim(),
        password:         _passwordController.text.trim(),
        gender:           _singleGender!,   // "male" | "female" | "transgender"
        lat:              _lat,
        lng:              _lng,
        cityName:         cityName,
        placeId:          _placeId,
        mapUrl:           _mapUrl,
        formattedAddress: formattedAddress,
      );

    // ════════════════════════════════════════════════
    // COUPLE
    // ════════════════════════════════════════════════
    } else {
      if (_coupleGenderFrom == null || _coupleGenderTo == null) {
        CustomSnackbar.show(
          "Required",
          "Please select gender for both partners",
          isError: true,
        );
        return;
      }

      result = await ref.read(registerProvider.notifier).registerCouple(
        username:         _nameController.text.trim(),
        email:            _emailController.text.trim(),
        password:         _passwordController.text.trim(),
        genderFrom:       _coupleGenderFrom!,  // "male" | "female" | "transgender"
        genderTo:         _coupleGenderTo!,    // "male" | "female" | "transgender"
        lat:              _lat,
        lng:              _lng,
        cityName:         cityName,
        placeId:          _placeId,
        mapUrl:           _mapUrl,
        formattedAddress: formattedAddress,
      );
    }

    if (!mounted || result == null) return;

    if (result.$2) {
      // ✅ Success — token already saved by provider via AuthService.login()
      Get.offAll(() => const HomePage());
      CustomSnackbar.show(
        "Success 🎉",
        result.$1,
        isError: false,
      );
    } else {
      // ❌ Failed
      CustomSnackbar.show(
        "Registration Failed",
        "Please Try Again",
        isError: true,
      );
    }
  }

  // ══════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final state    = ref.watch(registerProvider);
    final notifier = ref.read(registerProvider.notifier);

    return Scaffold(
      backgroundColor: const Color(0xFF12051D),
      body: GestureDetector(
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        behavior: HitTestBehavior.opaque,
        child: Stack(
          children: [
          // Background image
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height,
            child: Image.asset(
              _backgroundImage,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) {
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF12051D),
                        Color(0xFF2B0B36),
                        Color(0xFF07133D),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Dark overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height,
            child: Container(color: Colors.black.withValues(alpha: 0.45)),
          ),

          // Content
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 28,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: _buildRegisterCard(state, notifier),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
     ),
    );
  }

  // ══════════════════════════════════════════════════
  // REGISTER CARD
  // ══════════════════════════════════════════════════
  Widget _buildRegisterCard(RegisterState state, RegisterNotifier notifier) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(26, 30, 26, 26),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 40,
                offset: const Offset(0, 22),
              ),
            ],
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Logo
                GestureDetector(
                  onTap: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const BeatFlirtLandingPage()),
                      (route) => false,
                    );
                  },
                  child: Image.asset(
                    _logoImage,
                    width: 120,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) {
                      return const Text(
                        "Beat Flirt",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 18),

                const Text(
                  "REGISTER NOW",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),

                const SizedBox(height: 26),

                // ── Profile Type ──────────────────────
                _label("Profile Type *"),
                const SizedBox(height: 8),
                _profileSelector(),

                const SizedBox(height: 16),

                // ── Gender Section ────────────────────
                _genderSection(),

                const SizedBox(height: 14),

                // ── Username ──────────────────────────
                _field(
                  controller: _nameController,
                  hint: "Username",
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                  ],
                  onChanged: (val) {
                    _usernameDebounce?.cancel();
                    _usernameDebounce = Timer(const Duration(milliseconds: 500), () {
                      _checkUsernameAvailability(val);
                    });
                  },
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Please enter username";
                    }
                    if (value.trim().length < 2) {
                      return "Username must be at least 2 characters";
                    }
                    if (!RegExp(r'^[a-zA-Z0-9]+$').hasMatch(value.trim())) {
                      return "Username can contain only letters and numbers";
                    }
                    if (_isUsernameAvailable == false) {
                      return "The username is already used.";
                    }
                    return null;
                  },
                ),
                if (_usernameStatusMessage != null) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      _usernameStatusMessage!,
                      style: TextStyle(
                        color: _isUsernameAvailable == true
                            ? const Color(0xFF00FF7F) // Vibrant Green
                            : const Color(0xFFFF4D4D), // Red
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 14),

                // ── Email ─────────────────────────────
                _field(
                  controller: _emailController,
                  hint: "Your email address",
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Please enter email";
                    }
                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                        .hasMatch(value.trim())) {
                      return "Please enter a valid email";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                // ── Password ──────────────────────────
                _field(
                  controller: _passwordController,
                  hint: "Password",
                  obscureText: state.obscurePassword,
                  textInputAction: TextInputAction.next,
                  onChanged: notifier.updatePassword,
                  suffixIcon: IconButton(
                    onPressed: notifier.toggleObscurePassword,
                    icon: Icon(
                      state.obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: const Color(0xFF6B75A6),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Please enter password";
                    }
                    if (!ref.read(registerProvider).isStrongByRegex) {
                      return "Password must match required format";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 10),
                _passwordRules(state),
                const SizedBox(height: 14),

                // ── Confirm Password ──────────────────
                _field(
                  controller: _confirmPasswordController,
                  hint: "Confirm Password",
                  obscureText: state.obscureConfirmPassword,
                  textInputAction: TextInputAction.next,
                  suffixIcon: IconButton(
                    onPressed: notifier.toggleObscureConfirmPassword,
                    icon: Icon(
                      state.obscureConfirmPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: const Color(0xFF6B75A6),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Please confirm password";
                    }
                    if (value != _passwordController.text) {
                      return "Passwords do not match";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 14),

                // ── Location ──────────────────────────
                _field(
                  controller: _locationController,
                  hint: "Enter Location (City Name)",
                  textInputAction: TextInputAction.done,
                  onChanged: _onLocationChanged,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Please enter location";
                    }
                    return null;
                  },
                ),

                if (_locationSuggestions.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    elevation: 2,
                    shadowColor: Colors.black.withValues(alpha: 0.1),
                    child: Container(
                      constraints: const BoxConstraints(maxHeight: 180),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE8D0FF)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          itemCount: _locationSuggestions.length,
                          separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFF0E5FF)),
                          itemBuilder: (context, index) {
                            final item = _locationSuggestions[index];
                            return ListTile(
                              dense: true,
                              visualDensity: VisualDensity.compact,
                              leading: const Icon(Icons.location_on_outlined, size: 16, color: Color(0xFF6B75A6)),
                              title: Text(
                                item.name,
                                style: const TextStyle(color: Colors.black, fontSize: 13),
                              ),
                              onTap: () => _selectLocationSuggestion(item),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // ── Terms ─────────────────────────────
                _termsSection(),

                const SizedBox(height: 18),

                // ── Submit Button ─────────────────────
                _GradientRegisterButton(
                  isLoading: state.isLoading,
                  onPressed: state.isLoading ? null : _register,
                ),

                const SizedBox(height: 18),

                TextButton(
                  onPressed: () {
                    if (Navigator.canPop(context)) Navigator.pop(context);
                  },
                  child: const Text(
                    "Existing members log in at Beat Flirt",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF6C7CFF),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  "Exotic Dating for Swingers, Open-Minded Couples & Singles",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFE8EAF0), fontSize: 12),
                ),

                const SizedBox(height: 6),

                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () async {
                        final accepted = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TermsAndConditionsScreen(),
                          ),
                        );
                        if (accepted == true) {
                          setState(() {
                            _acceptedTerms = true;
                            _showTermsError = false;
                          });
                        }
                      },
                      child: const Text(
                        "Terms and Conditions",
                        style: TextStyle(color: Color(0xFF6C7CFF), fontSize: 12),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PrivacyPolicyScreen(),
                          ),
                        );
                      },
                      child: const Text(
                        "Privacy Policy",
                        style: TextStyle(color: Color(0xFF6C7CFF), fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Profile type radio ────────────────────────────
  Widget _profileSelector() {
    return Row(
      children: [
        _profileRadio("single", "Single"),
        const SizedBox(width: 22),
        _profileRadio("couple", "Couple"),
      ],
    );
  }

  Widget _profileRadio(String value, String title) {
    return InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: () => setState(() => _profileType = value),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Radio<String>(
            value: value,
            groupValue: _profileType,
            activeColor: const Color(0xFF2F5BFF),
            onChanged: (selected) {
              if (selected == null) return;
              setState(() => _profileType = selected);
            },
          ),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ── Gender section ────────────────────────────────
  Widget _genderSection() {
    if (_profileType == 'single') {
      return _genderDropdown(
        value: _singleGender,
        onChanged: (v) => setState(() => _singleGender = v),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final twoCol = constraints.maxWidth > 560;
        final from = _genderDropdown(
          value: _coupleGenderFrom,
          onChanged: (v) => setState(() => _coupleGenderFrom = v),
        );
        final to = _genderDropdown(
          value: _coupleGenderTo,
          onChanged: (v) => setState(() => _coupleGenderTo = v),
        );

        return twoCol
            ? Row(children: [
                Expanded(child: from),
                const SizedBox(width: 14),
                Expanded(child: to),
              ])
            : Column(children: [
                from,
                const SizedBox(height: 14),
                to,
              ]);
      },
    );
  }

  Widget _genderDropdown({
    required String? value,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      hint: const Text(
        "Please Select Gender",
        style: TextStyle(
          color: Color(0xFF7C8494),
          fontSize: 14,
          fontWeight: FontWeight.normal,
        ),
      ),
      style: const TextStyle(
        color: Colors.black,
        fontSize: 14,
        // fontWeight: FontWeight.w600,
        fontWeight: FontWeight.normal,
      ),
      // dropdownColor: const Color(0xFF1A1A2E),
      dropdownColor: Colors.white,
      decoration: _inputDecoration(hintText: "Please Select Gender"),
      icon: const Icon(
        Icons.keyboard_arrow_down_rounded,
        color: Color(0xFF6B75A6),
      ),
      items: const [
        DropdownMenuItem(
          value: "male",
          child: Text("Male", style: TextStyle(color: Color(0xFF6B75A6))),
        ),
        DropdownMenuItem(
          value: "female",
          child: Text("Female", style: TextStyle(color: Color(0xFF6B75A6))),
        ),
        DropdownMenuItem(
          value: "transgender",
          child: Text("Transgender", style: TextStyle(color: Color(0xFF6B75A6))),
        ),
      ],
      selectedItemBuilder: (BuildContext context) {
        return [
          "male",
          "female",
          "transgender",
        ].map<Widget>((String val) {
          final displayName = val == "male"
              ? "Male"
              : val == "female"
                  ? "Female"
                  : "Transgender";
          return Align(
            alignment: Alignment.centerLeft,
            child: Text(
              displayName,
              style: const TextStyle(
                color: Colors.black,
                fontSize: 14,
                fontWeight: FontWeight.normal,
              ),
            ),
          );
        }).toList();
      },
      onChanged: onChanged,
      validator: (v) =>
          (v == null || v.isEmpty) ? "Please select gender" : null,
    );
  }

  // ── Form helpers ──────────────────────────────────
  Widget _label(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required String? Function(String?) validator,
    TextInputAction? textInputAction,
    TextInputType? keyboardType,
    bool obscureText = false,
    ValueChanged<String>? onChanged,
    Widget? suffixIcon,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(color: Colors.black, fontSize: 15),
      // cursorColor: const Color(0xFF7B3FA3),
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      onChanged: onChanged,
      inputFormatters: inputFormatters,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      decoration: _inputDecoration(hintText: hint, suffixIcon: suffixIcon),
      validator: validator,
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white,
      hintText: hintText,
      hintStyle: const TextStyle(color: Color(0xFF7C8494), fontSize: 14),
      errorStyle: const TextStyle(
        color: Color(0xFFFFC4C4),
        fontWeight: FontWeight.w600,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      suffixIcon: suffixIcon,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFD4DBFF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.black, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.4),
      ),
    );
  }

  // ── Password rules checklist ──────────────────────
  Widget _passwordRules(RegisterState state) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        children: [
          _passwordRule("At least 8 characters",              state.hasMinLength),
          _passwordRule("At least one uppercase letter (A-Z)", state.hasUppercase),
          _passwordRule("At least one lowercase letter (a-z)", state.hasLowercase),
          _passwordRule("At least one digit (0-9)",            state.hasDigit),
          _passwordRule("At least one special character (!@#\$%&*)", state.hasSpecialChar),
        ],
      ),
    );
  }

  Widget _passwordRule(String text, bool isValid) {
    final color = isValid ? const Color(0xFF35D07F) : const Color(0xFFFF7878);
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle : Icons.cancel,
            size: 17,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Terms & Conditions ────────────────────────────
  Widget _termsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Checkbox(
              value: _acceptedTerms,
              activeColor: const Color(0xFF2F5BFF),
              checkColor: Colors.white,
              side: const BorderSide(color: Colors.white70),
              onChanged: (v) {
                setState(() {
                  _acceptedTerms  = v ?? false;
                  _showTermsError = !_acceptedTerms;
                });
              },
            ),
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    "I agree to the ",
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                  InkWell(
                    onTap: () async {
                      final accepted = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TermsAndConditionsScreen(),
                        ),
                      );
                      if (accepted == true) {
                        setState(() {
                          _acceptedTerms = true;
                          _showTermsError = false;
                        });
                      }
                    },
                    child: const Text(
                      "Terms and Conditions",
                      style: TextStyle(
                        color: Color(0xFF6C7CFF),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_showTermsError)
          const Padding(
            padding: EdgeInsets.only(left: 12, top: 2),
            child: Text(
              "Please accept Terms and Conditions",
              style: TextStyle(
                color: Color(0xFFFFC4C4),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  void _showInfoDialog({required String title, required String message}) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════
// GRADIENT BUTTON
// ══════════════════════════════════════════════════
class _GradientRegisterButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback? onPressed;

  const _GradientRegisterButton({
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? 0.65 : 1,
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFF2F5BFF), Color(0xFF6C7CFF)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2F5BFF).withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(25),
            onTap: onPressed,
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      "Create Account",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
