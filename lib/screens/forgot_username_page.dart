import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:http/http.dart' as http;
import 'dart:convert';
import '../beatflirt_landing_page.dart';
import '../core/utils/custom_snackbar.dart';

// --- STATE ---
class ForgotUsernameState {
  final bool isLoading;
  const ForgotUsernameState({this.isLoading = false});

  ForgotUsernameState copyWith({bool? isLoading}) {
    return ForgotUsernameState(isLoading: isLoading ?? this.isLoading);
  }
}

// --- NOTIFIER ---
class ForgotUsernameNotifier extends Notifier<ForgotUsernameState> {
  @override
  ForgotUsernameState build() => const ForgotUsernameState();

  Future<(String message, bool isSuccess)?> requestUsername(String email) async {
    if (email.trim().isEmpty) {
      return ('Please enter your email first', false);
    }

    state = state.copyWith(isLoading: true);

    try {
      final response = await http.post(
        Uri.parse('https://app.beatflirtevent.com/App/auth/forgot_username'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email}),
      );

      final responseBody = json.decode(response.body);

      if (response.statusCode == 200 && responseBody['status'] == '200') {
        final message = (responseBody['message'] ?? 'Please check your email $email').toString();
        return (message, true);
      } else {
        final message = (responseBody['message'] ?? 'Failed to send username. Please try again.').toString();
        return (message, false);
      }
    } catch (e) {
      return (e.toString().replaceFirst('Exception: ', ''), false);
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }
}

// --- PROVIDER ---
final forgotUsernameProvider = NotifierProvider<ForgotUsernameNotifier, ForgotUsernameState>(
  ForgotUsernameNotifier.new,
);

// --- WIDGET ---
class ForgotUsernamePage extends ConsumerStatefulWidget {
  const ForgotUsernamePage({super.key});

  @override
  ConsumerState<ForgotUsernamePage> createState() => ForgotUsernamePageState();
}

class ForgotUsernamePageState extends ConsumerState<ForgotUsernamePage> {
  final formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();

  static const String backgroundImage = "assets/img/signup.jpg";
  static const String logoImage = "assets/logo/logo.png";

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> handleSend() async {
    FocusManager.instance.primaryFocus?.unfocus();

    if (!formKey.currentState!.validate()) return;

    final state = ref.read(forgotUsernameProvider);
    if (state.isLoading) return;

    final result = await ref
        .read(forgotUsernameProvider.notifier)
        .requestUsername(_emailController.text.trim());

    if (!mounted || result == null) return;

    CustomSnackbar.show(
      result.$2 ? "Success" : "Error",
      result.$1,
      isError: !result.$2,
    );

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
    final state = ref.watch(forgotUsernameProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF12051D),
      body: Stack(
        children: [
          // Background Image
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

          // Dark overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height,
            child: Container(color: Colors.black.withValues(alpha: 0.45)),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: buildForgotCard(state),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildForgotCard(ForgotUsernameState state) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 30),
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Logo
                Center(
                  child: GestureDetector(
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
                ),

                const SizedBox(height: 24),

                // Title
                const Center(
                  child: Text(
                    "Forgot Username",
                    style: TextStyle(
                      fontSize: 28,
                      color: Color(0xFFECEEF2),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // Email Label
                _label("Email"),

                // Input Field
                TextFormField(
                  controller: _emailController,
                  style: const TextStyle(color: Colors.black),
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    hintText: "main@gmail.com",
                    hintStyle: const TextStyle(color: Colors.grey, fontSize: 15),
                    fillColor: Colors.white,
                    filled: true,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Colors.blueAccent, width: 1.5),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!value.contains('@')) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                // Back to Login Link
                TextButton(
                    onPressed: backToLogin,
                    child: const Text(
                      "back to Login",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
       

                const SizedBox(height: 10),

                // Send Button
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: state.isLoading ? null : handleSend,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF587CFF), // Royal blue / indigo shade matching screenshot
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: state.isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            "Send",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
