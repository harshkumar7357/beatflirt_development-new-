import 'dart:ui';
import 'package:beatflirt/Api_services/api_service.dart';
import 'package:beatflirt/core/services/auth_services.dart';
import 'package:beatflirt/model/login_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'forgot_password_page.dart';
import 'forgot_username_page.dart';
import 'home_screen.dart';
import 'register_page.dart';
import '../beatflirt_landing_page.dart';
import '../core/utils/custom_snackbar.dart';


// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════
class LoginNotifier extends Notifier<LoginState> {

  @override
  LoginState build() => const LoginState();

  void toggleObscurePassword() {
    state = state.copyWith(obscurePassword: !state.obscurePassword);
  }

  Future<(String, bool)?> login({
    required String username,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true);

    try {
      final api = ApiService();
      final body = await api.login(username: username, password: password);
      final apiStatus = body['status']?.toString() ?? '';

      if (apiStatus == '200') {
        final data = body['data'] as Map<String, dynamic>? ?? {};
        final token = (data['token'] ?? '').toString().trim();
        final sign = (data['sign'] ?? '').toString().trim();
        final userId = (data['userid'] ?? '').toString();
        final email = (data['email'] ?? username).toString();

        if (token.isEmpty) {
          throw Exception('Login succeeded but no token was received.');
        }

        await AuthService.login(token: token, email: email, userId: userId);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('Access-Token', token);
        await prefs.setString('access_token', token);
        await prefs.setString('accessToken', token);
        await prefs.setString('token', token);

        if (sign.isNotEmpty) {
          await prefs.setString('Access-Sign', sign);
          await prefs.setString('access_sign', sign);
          await prefs.setString('accessSign', sign);
          await prefs.setString('sign', sign);
        }

        final savedToken = await AuthService.getToken();
        debugPrint('🔑 Token saved: $savedToken');

        return (body['message']?.toString() ?? 'Login Successful', true);
      } else {
        throw Exception(body['message'] ?? 'Login failed');
      }
    } catch (e) {
      return (e.toString().replaceFirst('Exception: ', ''), false);
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER
// ══════════════════════════════════════════════════════════════
final loginProvider = NotifierProvider<LoginNotifier, LoginState>(
  LoginNotifier.new,
);

// ══════════════════════════════════════════════════════════════
// WIDGET
// ══════════════════════════════════════════════════════════════
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();

  // ✅ Field is now 'username' to match API payload
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  static const String _backgroundImage =
      // 'https://www.beatflirtevent.com/assets/img/login-img/signup.jpg';
      "assets/img/signup.jpg";
  static const String _partyImage =
      // 'https://www.beatflirtevent.com/assets/img/login-img/img1.jpg';
      "assets/img/img1.jpg";
  static const String _logoImage =
      // 'https://www.beatflirtevent.com/assets/img/logo/logo.png';
      "assets/logo/logo.png";

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ── Submit Login ───────────────────────────────────────────
  Future<void> _submitLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final state = ref.read(loginProvider);
    if (state.isLoading) return;

    final result = await ref
        .read(loginProvider.notifier)
        .login(
          username: _usernameController.text.trim(), // ✅ sends as 'username'
          password: _passwordController.text.trim(),
        );

    if (!mounted || result == null) return;

    if (result.$2) {
      // ✅ Success → go to Home
      Get.offAll(() => const HomePage());
      CustomSnackbar.show(
        "Success",
        result.$1,
        isError: false,
      );
    } else {
      // ❌ Failed → show error
      CustomSnackbar.show(
        "Invalid Credential!",
        "Check Your Username/Email and Password",
        isError: true,
      );
    }
  }

  // ══════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loginProvider);
    final notifier = ref.read(loginProvider.notifier);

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
                errorBuilder: (_, __, ___) {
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
                  final bool isWide = constraints.maxWidth >= 900;

                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isWide ? 32 : 20,
                      vertical: 28,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - 56,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1100),
                          child: isWide
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      flex: 5,
                                      child: Align(
                                        alignment: Alignment.centerRight,
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 480,
                                          ),
                                          child: _buildLoginCard(
                                            state,
                                            notifier,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 44),
                                    Expanded(
                                      flex: 6,
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: _buildPartyImage(),
                                      ),
                                    ),
                                  ],
                                )
                              : ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 480,
                                  ),
                                  child: _buildLoginCard(state, notifier),
                                ),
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

  // ══════════════════════════════════════════════════════════
  // LOGIN CARD
  // ══════════════════════════════════════════════════════════
  Widget _buildLoginCard(LoginState state, LoginNotifier notifier) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 30),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 35,
                offset: const Offset(0, 20),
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
                    width: 125,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) {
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

                const SizedBox(height: 22),

                const Text(
                  // "Login",
                  "Sign In",
                  style: TextStyle(
                    fontSize: 28,
                    color: Color(0xFFECEEF2),
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 30),

                // ── Username field ✅ (API uses 'username') ──
                _label("Username"),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _usernameController,
                  // cursorColor: const Color(0xFF6C7CFF),
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.next,
                  style: const TextStyle(color: Colors.black, fontSize: 15),
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  decoration: _inputDecoration(
                    hintText: "Enter Your Username",
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter Username';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 18),

                // ── Password field ────────────────────────────
                Row(
                  children: [
                    _label("Password"),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.sentiment_satisfied_alt,
                      color: Color(0xFFE8EAF0),
                      size: 16,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  obscureText: state.obscurePassword,
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(color: Colors.black, fontSize: 15),
                  onFieldSubmitted: (_) => _submitLogin(),
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  decoration: _inputDecoration(
                    hintText: "Enter Your Password",
                    suffixIcon: IconButton(
                      icon: Icon(
                        state.obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: const Color(0xFF6B75A6),
                      ),
                      onPressed: notifier.toggleObscurePassword,
                    ),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: -4,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter Password';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 10),

                // ── Forgot Username & Password ───────────────────────────
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ForgotUsernamePage(),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 36),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          "Forgot Username",
                          style: TextStyle(color: Color(0xFFE8EAF0), fontSize: 13),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ForgotPasswordPage(),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 36),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          "Forgot Password",
                          style: TextStyle(color: Color(0xFFE8EAF0), fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 2),

                // ── Go to Register ────────────────────────────
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RegisterPage()),
                    );
                  },
                  child: const Text(
                    "New members Signup in at Beat Flirt",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF6C7CFF),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Login Button ──────────────────────────────
                _GradientLoginButton(
                  isLoading: state.isLoading,
                  onPressed: state.isLoading ? null : _submitLogin,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────
  Widget _label(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          color: Color(0xFFE8EAF0),
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    Widget? suffixIcon,
    bool isDense = false,
    EdgeInsets contentPadding = const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 15,
    ),
  }) {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white,
      hintText: hintText,
      isDense: isDense,
      hintStyle: const TextStyle(color: Color(0xFF7C8494), fontSize: 14),
      errorStyle: const TextStyle(
        color: Color(0xFFFFC4C4),
        fontWeight: FontWeight.w600,
      ),
      contentPadding: contentPadding,
      suffixIcon: suffixIcon,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFD6DCFF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.black, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.4),
      ),
    );
  }

  // ── Party image (wide layout only) ───────────────────────
  Widget _buildPartyImage() {
    return Container(
      width: 480,
      height: 570,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 45,
            offset: const Offset(0, 25),
          ),
        ],
      ),
      child: Image.asset(
        _partyImage,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2F0B3A), Color(0xFF07133D)],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// GRADIENT LOGIN BUTTON
// ══════════════════════════════════════════════════════════════
class _GradientLoginButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback? onPressed;

  const _GradientLoginButton({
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
          borderRadius: BorderRadius.circular(30),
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
            borderRadius: BorderRadius.circular(30),
            onTap: onPressed,
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      "Sign In",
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
