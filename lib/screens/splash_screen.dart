/*
import 'package:beatflirt/beatflirt_landing_page.dart';
import 'package:beatflirt/screens/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:beatflirt/providers/membership_provider.dart';
import 'package:get/get.dart';
import '../core/services/auth_services.dart';
import 'home_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final AnimationController _pulseController;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<Offset> _titleOffset;
  late final Animation<double> _taglineOpacity;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _logoScale = Tween<double>(begin: 0.68, end: 1).animate(
      CurvedAnimation(parent: _introController, curve: Curves.easeOutBack),
    );
    _logoOpacity = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _introController, curve: Curves.easeIn));
    _titleOffset = Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _introController, curve: Curves.easeOutCubic),
        );
    _taglineOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.45, 1, curve: Curves.easeIn),
      ),
    );

    _introController.forward();
    _checkLogin();
  }

  Future<void> _checkLogin() async {
    try {
      print("STEP 1: Starting auth check");

      await AuthService.probeAuth(); // Trigger the auth probe
      print("STEP 2: probeAuth completed");
      final results = await Future.wait<dynamic>([
        AuthService.isLoggedIn(),
        Future<void>.delayed(const Duration(milliseconds: 2600)),
      ]);
      print("STEP 3: isLoggedIn and delay completed");
      if (!mounted) return;
      print("STEP 4: Navigator called (loggedIn: ${results.first})");
      final bool loggedIn = results.first as bool;

      if (loggedIn) {
        // Fetch membership details initially at start
        ref.read(membershipProvider.notifier).fetchAllMemberships();
        ref.read(membershipProvider.notifier).fetchUserMembershipPlan();
      }

      final Widget nextPage = loggedIn
          ? const HomePage()
          : const BeatFlirtLandingPage();

      Get.offAll(() => nextPage);
    } catch (_) {
      if (!mounted) return;
      Get.offAll(() => const LoginPage());
    }
  }

  @override
  void dispose() {
    _introController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.pink.withValues(alpha: 0.92),
              Colors.pink.withValues(alpha: 0.65),
              Colors.white,
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -80,
              right: -50,
              child: _GlowOrb(
                size: 220,
                color: Colors.white.withValues(alpha: 0.26),
              ),
            ),
            Positioned(
              bottom: -70,
              left: -30,
              child: _GlowOrb(
                size: 180,
                color: Colors.pink.withValues(alpha: 0.25),
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _introController,
                    _pulseController,
                  ]),
                  builder: (context, _) {
                    final glow = 0.15 + (_pulseController.value * 0.35);
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Opacity(
                          opacity: _logoOpacity.value,
                          child: Transform.scale(
                            scale: _logoScale.value,
                            child: Container(
                              width: 122,
                              height: 122,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.pink.withValues(alpha: glow),
                                    blurRadius: 42,
                                    spreadRadius: 8,
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  "assets/logo/logo.png",
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        SlideTransition(
                          position: _titleOffset,
                          child: FadeTransition(
                            opacity: _logoOpacity,
                            child: const Text(
                              'Beat Flirt',
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.4,
                                shadows: [
                                  Shadow(
                                    color: Colors.black26,
                                    blurRadius: 10,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        FadeTransition(
                          opacity: _taglineOpacity,
                          child: Text(
                            // 'Connect. Vibe. Celebrate.',
                            'Flirt. Connect. Celebrate.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.95),
                              fontSize: 15,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 34),
                        FadeTransition(
                          opacity: _taglineOpacity,
                          child: SizedBox(
                            width: 170,
                            child: LinearProgressIndicator(
                              minHeight: 5,
                              borderRadius: BorderRadius.circular(999),
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.35,
                              ),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}
*/



// import 'package:beatflirt/beatflirt_landing_page.dart';
// import 'package:beatflirt/screens/login_page.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:beatflirt/providers/membership_provider.dart';
// import 'package:get/get.dart';
// import '../core/services/auth_services.dart';
// import 'home_screen.dart';

// // Brand colors matching the premium dark theme of the app
// const Color kBgDark = Color(0xFF120E16);
// const Color kBgMid = Color(0xFF1D032F);
// const Color kBgRose = Color(0xFF761942);
// const Color kBrandPink = Color(0xFFD42E7A);
// const Color kBrandPurple = Color(0xFF6B1D8C);

// class SplashScreen extends ConsumerStatefulWidget {
//   const SplashScreen({super.key});

//   @override
//   ConsumerState<SplashScreen> createState() => _SplashScreenState();
// }

// class _SplashScreenState extends ConsumerState<SplashScreen>
//     with TickerProviderStateMixin {
//   late final AnimationController _introController;
//   late final AnimationController _pulseController;
//   late final Animation<double> _logoScale;
//   late final Animation<double> _logoOpacity;
//   late final Animation<Offset> _titleOffset;
//   late final Animation<double> _taglineOpacity;

//   @override
//   void initState() {
//     super.initState();
//     _introController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1400),
//     );
//     _pulseController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1500),
//     )..repeat(reverse: true);

//     _logoScale = Tween<double>(begin: 0.68, end: 1).animate(
//       CurvedAnimation(parent: _introController, curve: Curves.easeOutBack),
//     );
//     _logoOpacity = Tween<double>(
//       begin: 0,
//       end: 1,
//     ).animate(CurvedAnimation(parent: _introController, curve: Curves.easeIn));
//     _titleOffset = Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero)
//         .animate(
//       CurvedAnimation(parent: _introController, curve: Curves.easeOutCubic),
//     );
//     _taglineOpacity = Tween<double>(begin: 0, end: 1).animate(
//       CurvedAnimation(
//         parent: _introController,
//         curve: const Interval(0.45, 1, curve: Curves.easeIn),
//       ),
//     );

//     _introController.forward();
//     _checkLogin();
//   }

//   Future<void> _checkLogin() async {
//     try {
//       debugPrint("STEP 1: Starting auth check");

//       await AuthService.probeAuth(); // Trigger the auth probe
//       debugPrint("STEP 2: probeAuth completed");
//       final results = await Future.wait<dynamic>([
//         AuthService.isLoggedIn(),
//         Future<void>.delayed(const Duration(milliseconds: 2600)),
//       ]);
//       debugPrint("STEP 3: isLoggedIn and delay completed");
//       if (!mounted) return;
//       debugPrint("STEP 4: Navigator called (loggedIn: ${results.first})");
//       final bool loggedIn = results.first as bool;

//       if (loggedIn) {
//         // Fetch membership details initially at start
//         ref.read(membershipProvider.notifier).fetchAllMemberships();
//         ref.read(membershipProvider.notifier).fetchUserMembershipPlan();
//       }

//       final Widget nextPage = loggedIn
//           ? const HomePage()
//           : const BeatFlirtLandingPage();

//       Get.offAll(() => nextPage);
//     } catch (_) {
//       if (!mounted) return;
//       Get.offAll(() => const LoginPage());
//     }
//   }

//   @override
//   void dispose() {
//     _introController.dispose();
//     _pulseController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: kBgDark,
//       body: Stack(
//         children: [
//           // 1. Sleek Background Radial/Linear Gradients
//           Positioned.fill(
//             child: Container(
//               decoration: const BoxDecoration(
//                 gradient: LinearGradient(
//                   begin: Alignment.topLeft,
//                   end: Alignment.bottomRight,
//                   colors: [
//                     kBgMid,
//                     kBgDark,
//                     Color(0xFF0F0B12),
//                   ],
//                 ),
//               ),
//             ),
//           ),
          
//           // 2. Immersive Glow Orbs
//           Positioned(
//             top: -100,
//             right: -80,
//             child: _GlowOrb(
//               size: 300,
//               color: kBgRose.withValues(alpha: 0.45),
//             ),
//           ),
//           Positioned(
//             bottom: -80,
//             left: -60,
//             child: _GlowOrb(
//               size: 260,
//               color: kBrandPurple.withValues(alpha: 0.35),
//             ),
//           ),
//           Positioned(
//             top: MediaQuery.of(context).size.height * 0.4 - 150,
//             left: MediaQuery.of(context).size.width * 0.5 - 150,
//             child: _GlowOrb(
//               size: 300,
//               color: kBrandPink.withValues(alpha: 0.08),
//             ),
//           ),

//           // 3. Central Content
//           Center(
//             child: Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 24),
//               child: AnimatedBuilder(
//                 animation: Listenable.merge([
//                   _introController,
//                   _pulseController,
//                 ]),
//                 builder: (context, _) {
//                   final glowMultiplier = 0.2 + (_pulseController.value * 0.4);
//                   return Column(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       // Logo Container (Matches the premium branding logo layout)
//                       Opacity(
//                         opacity: _logoOpacity.value,
//                         child: Transform.scale(
//                           scale: _logoScale.value,
//                           child: Container(
//                             width: 122,
//                             height: 122,
//                             decoration: BoxDecoration(
//                               gradient: const LinearGradient(
//                                 colors: [kBgMid, kBgRose, kBgMid],
//                               ),
//                               shape: BoxShape.circle,
//                               border: Border.all(
//                                 color: const Color(0x40FFFFFF),
//                                 width: 1.5,
//                               ),
//                               boxShadow: [
//                                 BoxShadow(
//                                   color: kBrandPink.withValues(alpha: glowMultiplier),
//                                   blurRadius: 42,
//                                   spreadRadius: 8,
//                                 ),
//                                 BoxShadow(
//                                   color: kBrandPurple.withValues(alpha: glowMultiplier * 0.5),
//                                   blurRadius: 24,
//                                   spreadRadius: 2,
//                                 ),
//                               ],
//                             ),
//                             alignment: Alignment.center,
//                             child: Image.asset(
//                               "assets/logo/logo.png",
//                               width: 122 * 0.55,
//                               errorBuilder: (context, error, stackTrace) => const Icon(
//                                 Icons.music_note_rounded,
//                                 color: Colors.white,
//                                 size: 45,
//                               ),
//                             ),
//                           ),
//                         ),
//                       ),
//                       const SizedBox(height: 28),
                      
//                       // App Title
//                       SlideTransition(
//                         position: _titleOffset,
//                         child: FadeTransition(
//                           opacity: _logoOpacity,
//                           child: Text(
//                             'Beat Flirt',
//                             style: TextStyle(
//                               fontSize: 38,
//                               fontWeight: FontWeight.w900,
//                               color: Colors.white,
//                               letterSpacing: 1.2,
//                               shadows: [
//                                 Shadow(
//                                   color: kBrandPink.withValues(alpha: 0.8),
//                                   blurRadius: 12,
//                                 ),
//                                 Shadow(
//                                   color: kBrandPurple.withValues(alpha: 0.6),
//                                   blurRadius: 24,
//                                 ),
//                               ],
//                             ),
//                           ),
//                         ),
//                       ),
//                       const SizedBox(height: 10),
                      
//                       // Tagline
//                       FadeTransition(
//                         opacity: _taglineOpacity,
//                         child: Text(
//                           'Flirt. Connect. Celebrate.',
//                           style: TextStyle(
//                             color: Colors.white.withValues(alpha: 0.85),
//                             fontSize: 15,
//                             letterSpacing: 1.5,
//                             fontWeight: FontWeight.w500,
//                           ),
//                         ),
//                       ),
//                       const SizedBox(height: 42),
                      
//                       // Modern, Thin Loader
//                       FadeTransition(
//                         opacity: _taglineOpacity,
//                         child: SizedBox(
//                           width: 150,
//                           height: 3,
//                           child: ClipRRect(
//                             borderRadius: BorderRadius.circular(10),
//                             child: LinearProgressIndicator(
//                               backgroundColor: Colors.white.withValues(alpha: 0.12),
//                               valueColor: const AlwaysStoppedAnimation<Color>(
//                                 kBrandPink,
//                               ),
//                             ),
//                           ),
//                         ),
//                       ),
//                     ],
//                   );
//                 },
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// class _GlowOrb extends StatelessWidget {
//   const _GlowOrb({required this.size, required this.color});

//   final double size;
//   final Color color;

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       width: size,
//       height: size,
//       decoration: BoxDecoration(
//         shape: BoxShape.circle,
//         gradient: RadialGradient(
//           colors: [
//             color,
//             color.withValues(alpha: 0),
//           ],
//         ),
//       ),
//     );
//   }
// }




// =============================================================
//  BEAT FLIRT — PREMIUM SPLASH SCREEN
//  File: lib/splash/splash_screen.dart
// =============================================================
//
//  WHAT THIS FILE IS
//  ----------------
//  A self-contained, fully animated splash screen widget for your
//  existing Flutter app. It shows the Beat Flirt branding, a logo,
//  a tagline and a premium loading indicator, then automatically
//  transitions to your next screen (login / home / onboarding).
//
//  HOW TO USE
//  ---------
//  Option A (recommended): Call it as the first route in
//  MaterialApp (see notes in main.dart at the bottom of this file).
//
//  Option B: Push it manually from anywhere:
//    Navigator.of(context).push(
//      MaterialPageRoute(builder: (_) => const SplashScreen()),
//    );
//
//  IMAGE / ASSET INTEGRATION CHECKLIST
//  -----------------------------------
//  1. Put your images in:  assets/splash/   (create the folder)
//  2. Recommended assets (replace placeholders with your own):
//       assets/splash/logo.png          -> main app logo (transparent PNG)
//       assets/splash/logo_white.png    -> logo for dark backgrounds
//       assets/splash/bg_gradient.jpg   -> optional full-screen backdrop
//       assets/splash/glow.png          -> soft radial glow overlay
//  3. Register the folder in pubspec.yaml (see pubspec snippet below).
//  4. If you DON'T have an image yet, the widget falls back to a
//     pure-Vector (Flutter-drawn) logo so the app still runs.
//
//  pubspec.yaml  ->  add under "flutter:"
//    assets:
//      - assets/splash/
//    (and ensure fonts / animations deps are present, see below)
// =============================================================

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get/get.dart';
import 'package:beatflirt/beatflirt_landing_page.dart';
import 'package:beatflirt/screens/login_page.dart';
import 'package:beatflirt/providers/membership_provider.dart';
import 'package:beatflirt/screens/home_screen.dart';
import '../core/services/auth_services.dart';

/// The premium splash screen.
///
/// It runs a ~2.8s sequence of animations, then invokes [onInitializationDone].
/// Pass your own callback to route into the real app.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({
    super.key,
    // 👇 REPLACE THIS CALLBACK with navigation to your app's first real screen.
    //    Example inside the callback:
    //    Navigator.of(context).pushReplacementNamed('/login');
    this.onInitializationDone,
    this.minDisplayDuration = const Duration(milliseconds: 2800),
  });

  /// Called once the splash animation has finished and the minimum
  /// display time has elapsed. If null, the screen just stays put
  /// (useful for previewing the animation during development).
  final Future<void> Function(BuildContext context)? onInitializationDone;

  /// Minimum time the splash stays on screen even if work finishes early.
  final Duration minDisplayDuration;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  // -----------------------------------------------------------
  //  ANIMATION CONTROLLERS
  //  Each controls a different layer of the premium feel:
  //   - _bgController      : slow background gradient / glow drift
  //   - _logoController     : logo scale + fade "pop-in"
  //   - _ringController     : rotating accent ring around the logo
  //   - _textController     : staggered fade/slide of brand + tagline
  //   - _progressController : shimmer loading bar
  // -----------------------------------------------------------
  late final AnimationController _bgController;
  late final AnimationController _logoController;
  late final AnimationController _ringController;
  late final AnimationController _textController;
  late final AnimationController _progressController;

  // Cached animations
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _ringRotation;
  late final Animation<double> _ringOpacity;
  late final Animation<Offset> _brandSlide;
  late final Animation<double> _brandOpacity;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _taglineOpacity;
  late final Animation<double> _progressWidth;

  final bool _hasAssetLogo = true; // toggled to false if your image is missing

  @override
  void initState() {
    super.initState();

    // ----- Background drift (very slow, 12s loop) -----
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat(reverse: true);

    // ----- Logo pop-in (0 -> 1 over 1.1s) -----
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _logoScale = CurvedAnimation(
      parent: _logoController,
      curve: const Interval(0.0, 0.8, curve: Curves.elasticOut),
    );
    _logoOpacity = CurvedAnimation(
      parent: _logoController,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
    );

    // ----- Rotating accent ring (continuous) -----
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
    _ringRotation = CurvedAnimation(
      parent: _ringController,
      curve: Curves.linear,
    );
    _ringOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.4, 0.9, curve: Curves.easeIn),
      ),
    );

    // ----- Brand + tagline staggered reveal -----
    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _brandSlide = Tween<Offset>(
      begin: const Offset(0, 0.4),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _textController,
        curve: const Interval(0.45, 0.8, curve: Curves.easeOutCubic),
      ),
    );
    _brandOpacity = CurvedAnimation(
      parent: _textController,
      curve: const Interval(0.45, 0.8, curve: Curves.easeOut),
    );
    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _textController,
        curve: const Interval(0.6, 0.95, curve: Curves.easeOutCubic),
      ),
    );
    _taglineOpacity = CurvedAnimation(
      parent: _textController,
      curve: const Interval(0.6, 0.95, curve: Curves.easeOut),
    );

    // ----- Loading progress shimmer bar -----
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _progressWidth = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _progressController,
        curve: Curves.easeInOutCubic,
      ),
    );

    // Kick off the sequence.
    _startAnimationSequence();
    _checkLogin();
  }

  void _startAnimationSequence() {
    _logoController.forward();
    // Start text slightly after the logo begins popping in.
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _textController.forward();
    });
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _progressController.forward();
    });
  }

  Future<void> _checkLogin() async {
    try {
      debugPrint("STEP 1: Starting auth check");

      await AuthService.probeAuth(); // Trigger the auth probe
      debugPrint("STEP 2: probeAuth completed");
      final results = await Future.wait<dynamic>([
        AuthService.isLoggedIn(),
        Future<void>.delayed(const Duration(milliseconds: 2600)),
      ]);
      debugPrint("STEP 3: isLoggedIn and delay completed");
      if (!mounted) return;
      debugPrint("STEP 4: Navigator called (loggedIn: ${results.first})");
      final bool loggedIn = results.first as bool;

      if (loggedIn) {
        // Fetch membership details initially at start
        ref.read(membershipProvider.notifier).fetchAllMemberships();
        ref.read(membershipProvider.notifier).fetchUserMembershipPlan();
      }

      final Widget nextPage = loggedIn
          ? const HomePage()
          : const BeatFlirtLandingPage();

      Get.offAll(() => nextPage);
    } catch (_) {
      if (!mounted) return;
      Get.offAll(() => const LoginPage());
    }
  }

  @override
  void dispose() {
    _bgController.dispose();
    _logoController.dispose();
    _ringController.dispose();
    _textController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Make the splash immersive (no system UI bars) for a premium feel.
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    final size = MediaQuery.of(context).size;
    final isSmall = size.height < 700;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1) Animated gradient + glow background.
          _buildBackground(size),

          // 2) Optional full-screen backdrop image.
          //    👇 Swap this for your own image asset when ready.
          //    If you don't have one yet, leave it commented out.
          // Image.asset(
          //   'assets/splash/bg_gradient.jpg',
          //   fit: BoxFit.cover,
          // ),

          // 3) Subtle vignette for depth.
          _buildVignette(),

          // 4) Foreground content (logo, ring, text, loader).
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 3),
                _buildLogoStack(isSmall),
                const SizedBox(height: 36),
                _buildBrandText(),
                const SizedBox(height: 10),
                _buildTagline(),
                const Spacer(flex: 2),
                _buildLoader(),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // -----------------------------------------------------------
  //  BACKGROUND: dark premium gradient with drifting glow.
  //  Tweak the colors to match your brand palette. Beat Flirt's
  //  site uses deep purples/magentas + electric accents.
  // -----------------------------------------------------------
  Widget _buildBackground(Size size) {
    const topColor = Color(0xFF1A0B2E); // deep night purple
    const midColor = Color(0xFF2D0B45); // rich violet
    const botColor = Color(0xFF0B0414); // near-black base

    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [topColor, midColor, botColor],
            ),
          ),
        ),
        // Drifting radial glow (animated via _bgController).
        AnimatedBuilder(
          animation: _bgController,
          builder: (context, child) {
            final t = _bgController.value; // 0..1
            final dx = (0.5 + 0.18 * math.sin(t * math.pi * 2)) * size.width;
            final dy = (0.32 + 0.12 * math.cos(t * math.pi * 2)) * size.height;
            return Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: FractionalOffset(
                      dx / size.width,
                      dy / size.height,
                    ),
                    radius: 0.9,
                    colors: [
                      const Color(0xFFE91E8C).withValues(alpha: 0.35), // magenta glow
                      Colors.transparent,
                    ],
                    stops: const [0.0, 1.0],
                  ),
                ),
              ),
            );
          },
        ),
        // Secondary cool glow (bottom-right) for a "club light" vibe.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const FractionalOffset(0.85, 0.9),
                radius: 0.8,
                colors: [
                  const Color(0xFF6A11CB).withValues(alpha: 0.30), // violet glow
                  Colors.transparent,
                ],
                stops: const [0.0, 1.0],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVignette() {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: FractionalOffset.center,
            radius: 0.95,
            colors: [
              Colors.transparent,
              Colors.black.withValues(alpha: 0.55),
            ],
            stops: const [0.55, 1.0],
          ),
        ),
      ),
    );
  }

  // -----------------------------------------------------------
  //  LOGO STACK: rotating accent ring + animated logo.
  //  👇 REPLACE the placeholder logo with your asset:
  //     - Drop your logo into assets/splash/logo.png
  //     - Set _hasAssetLogo = true and use the Image.asset branch.
  //     - The fallback draws a Vector "BF" monogram so the app runs.
  // -----------------------------------------------------------
  Widget _buildLogoStack(bool isSmall) {
    final ringSize = isSmall ? 168.0 : 200.0;
    final logoSize = isSmall ? 96.0 : 116.0;

    return SizedBox(
      width: ringSize,
      height: ringSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Rotating dashed accent ring.
          AnimatedBuilder(
            animation: _ringRotation,
            builder: (context, child) {
              return Transform.rotate(
                angle: _ringRotation.value * math.pi * 2,
                child: FadeTransition(
                  opacity: _ringOpacity,
                  child: CustomPaint(
                    size: Size(ringSize, ringSize),
                    painter: _RingPainter(),
                  ),
                ),
              );
            },
          ),

          // Soft glow behind the logo.
          Container(
            width: logoSize * 1.7,
            height: logoSize * 1.7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFFE91E8C).withValues(alpha: 0.45),
                  Colors.transparent,
                ],
              ),
            ),
          ),

          // The logo itself (scale + fade pop-in).
          ScaleTransition(
            scale: _logoScale,
            child: FadeTransition(
              opacity: _logoOpacity,
              child: _buildLogo(logoSize),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo(double size) {
    if (_hasAssetLogo) {
      // 👇 USE YOUR OWN LOGO:
      //    Make sure assets/splash/logo.png exists and is registered
      //    in pubspec.yaml. If the asset is missing the app will throw,
      //    so flip _hasAssetLogo to false while you fetch the image.
      return Image.asset(
        'assets/logo/logo.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        // If you prefer a network logo during dev, you can use:
        // Image.network('https://web.beatflirtevent.com/assets/img/logo/logo.png', ...)
      );
    }

    // FALLBACK: a premium Vector "BF" monogram (no asset needed).
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFFE91E8C), Color(0xFF6A11CB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE91E8C).withValues(alpha: 0.5),
            blurRadius: 30,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Center(
        child: Text(
          'BF',
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.42,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildBrandText() {
    return SlideTransition(
      position: _brandSlide,
      child: FadeTransition(
        opacity: _brandOpacity,
        child: const Text(
          'BEAT FLIRT',
          style: TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: 6,
            shadows: [
              Shadow(
                color: Colors.black54,
                blurRadius: 12,
                offset: Offset(0, 3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTagline() {
    return SlideTransition(
      position: _taglineSlide,
      child: FadeTransition(
        opacity: _taglineOpacity,
        child: const Text(
          'Events · Nightlife · Dating',
          style: TextStyle(
            color: Color(0xFFE0C3FC),
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: 2.5,
          ),
        ),
      ),
    );
  }

  // -----------------------------------------------------------
  //  LOADER: a thin gradient progress bar with shimmer sweep.
  // -----------------------------------------------------------
  Widget _buildLoader() {
    const barWidth = 180.0;
    return Column(
      children: [
        SizedBox(
          width: barWidth,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 4,
              child: AnimatedBuilder(
                animation: _progressWidth,
                builder: (context, child) {
                  return Stack(
                    children: [
                      Container(color: Colors.white.withValues(alpha: 0.12)),
                      FractionallySizedBox(
                        widthFactor: _progressWidth.value,
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFF6A11CB),
                                Color(0xFFE91E8C),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        FadeTransition(
          opacity: _taglineOpacity,
          child: const Text(
            'Loading your night…',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 12,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

/// Custom painter that draws a premium dashed/segmented accent ring
/// around the logo. Pure Flutter drawing — no image asset needed.
class _RingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    const segments = 36;
    const gap = 0.45; // gap fraction between segments

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        colors: [
          Color(0xFF6A11CB),
          Color(0xFFE91E8C),
          Color(0xFF6A11CB),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    for (int i = 0; i < segments; i++) {
      final start = (i / segments) * 2 * math.pi;
      final end = start + (1 - gap) * (2 * math.pi / segments);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        end - start,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
