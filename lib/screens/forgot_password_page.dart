import 'dart:ui';
import 'package:beatflirt/Api_services/api_service.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../beatflirt_landing_page.dart';
import '../core/utils/custom_snackbar.dart';


// --- STATE ---
class ForgotPasswordState {
  final bool isLoading;

  const ForgotPasswordState({this.isLoading = false});

  ForgotPasswordState copyWith({bool? isLoading}) {
    return ForgotPasswordState(isLoading: isLoading ?? this.isLoading);
  }
}

// --- NOTIFIER ---
class ForgotPasswordNotifier extends Notifier<ForgotPasswordState> {
  final ApiService _apiServices = ApiService();

  @override
  ForgotPasswordState build() => const ForgotPasswordState();

  Future<(String message, bool isSuccess)?> requestPasswordReset(
    String usernameOrEmail,
  ) async {
    if (usernameOrEmail.trim().isEmpty) {
      return ('Please enter your username or email first', false);
    }

    state = state.copyWith(isLoading: true);

    try {
      final data = await _apiServices.requestPasswordReset(
        usernameOrEmail: usernameOrEmail,
      );
      final message =
          (data['message'] ??
                  'Reset instructions sent successfully to your email')
              .toString();

      return (message, true);
    } catch (e) {
      return (e.toString().replaceFirst('Exception: ', ''), false);
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }
}

// --- PROVIDER ---
final forgotPasswordProvider =
    NotifierProvider<ForgotPasswordNotifier, ForgotPasswordState>(
      ForgotPasswordNotifier.new,
    );

// --- WIDGET ---
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => ForgotPasswordPageState();
}

class ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final formKey = GlobalKey<FormState>();

  final TextEditingController _usernameOrEmailController =
      TextEditingController();

  static const String backgroundImage =
      // 'https://www.beatflirtevent.com/assets/img/login-img/signup.jpg';
      "assets/img/signup.jpg";

  static const String partyImage =
      // 'https://www.beatflirtevent.com/assets/img/login-img/img1.jpg';
      "assets/img/img1.jpg";

  static const String logoImage =
      // 'https://www.beatflirtevent.com/assets/img/logo/logo.png';
      "assets/logo/logo.png";

  @override
  void dispose() {
    _usernameOrEmailController.dispose();
    super.dispose();
  }

  Future<void> handleSend() async {
    FocusManager.instance.primaryFocus?.unfocus();

    if (!formKey.currentState!.validate()) return;

    final state = ref.read(forgotPasswordProvider);
    if (state.isLoading) return;

    final result = await ref
        .read(forgotPasswordProvider.notifier)
        .requestPasswordReset(_usernameOrEmailController.text.trim());

    if (!mounted || result == null) return;

    CustomSnackbar.show(
      result.$2 ? "Success" : "Error",
      result.$1,
      isError: !result.$2,
    );

    // If successful, automatically return to the login screen so the user can check their email!
    if (result.$2) {
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted && Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      });
    }
  }

  void backToLogin() {
    FocusManager.instance.primaryFocus?.unfocus();

    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(forgotPasswordProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF12051D),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height,
            child: Image.asset(
              backgroundImage,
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

          // Dark overlay exactly like the website
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height,
            child: Container(color: Colors.black.withValues(alpha: 0.45)),
          ),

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
                                        child: buildForgotPasswordCard(state),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 44),
                                  Expanded(
                                    flex: 6,
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: buildPartyImage(),
                                    ),
                                  ),
                                ],
                              )
                            : ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 480,
                                ),
                                child: buildForgotPasswordCard(state),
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
    );
  }

  Widget buildForgotPasswordCard(ForgotPasswordState state) {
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
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const BeatFlirtLandingPage()),
                      (route) => false,
                    );
                  },
                  child: Image.asset(
                    logoImage,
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
                  "Forgot Password",
                  style: TextStyle(
                    fontSize: 28,
                    color: Color(0xFFECEEF2),
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 30),

                _label("Username/Email"),

                const SizedBox(height: 8),

                TextFormField(
                  controller: _usernameOrEmailController,
                  style: const TextStyle(color: Colors.black),
                  // cursorColor: const Color(0xFF6C7CFF),
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.done,
                  onTapOutside: (_) {
                    FocusManager.instance.primaryFocus?.unfocus();
                  },
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Please enter your username or email";
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    hintText: "Enter Your Username/Email",
                    hintStyle: const TextStyle(
                      color: Color(0xFF7C8494),
                      fontSize: 14,
                    ),
                    errorStyle: const TextStyle(
                      color: Color(0xFFFFC4C4),
                      fontWeight: FontWeight.w600,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFD6DCFF)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: Colors.black,
                        width: 1.4,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Colors.redAccent),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: Colors.redAccent,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: backToLogin,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      "back to Login",
                      style: TextStyle(color: Color(0xFFE8EAF0), fontSize: 13),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                _GradientActionButton(
                  label: "Send",
                  isLoading: state.isLoading,
                  onPressed: state.isLoading ? null : handleSend,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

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

  Widget buildPartyImage() {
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
        partyImage,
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

class _GradientActionButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _GradientActionButton({
    required this.label,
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
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      label,
                      style: const TextStyle(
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
