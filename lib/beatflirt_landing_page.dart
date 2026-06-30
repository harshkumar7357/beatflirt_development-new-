

import 'dart:convert';

import 'package:beatflirt/screens/login_page.dart';
import 'package:beatflirt/screens/register_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:get/get.dart' hide StateNotifier, StateProvider;
import 'package:http/http.dart' as http;

// ─────────────────────────────────────────────────────────────────────────────
// COLORS
// ─────────────────────────────────────────────────────────────────────────────
const kBg = Color(0xFF0D0D0D);
const kCard = Color(0xFF1A1A2E);
const kPink = Color(0xFFE91E8C);
const kPurple = Color(0xFF9B27AF);
const kText = Color(0xFFFFFFFF);
const kSubText = Color(0xFFB0B0C3);
const kDivider = Color(0xFF2A2A3E);
const kGreen = Color(0xFF4CAF50);
const kRed = Color(0xFFEF5350);
const kAmber = Color(0xFFFFC107);

// ─────────────────────────────────────────────────────────────────────────────
// SPACING — tune ALL gaps here
// ─────────────────────────────────────────────────────────────────────────────
// Each section now uses ONLY top padding (no bottom) so adjacent sections don't
// stack 32+48px of empty space between them. This kills the big black voids.
const double kSectionPadTop =
    36; // single gap that separates one section from the previous
const double kSectionPadBottom =
    0; // no bottom padding → next section's top is the only gap
const double kCardGap = 12; // gap between stacked cards

// ─────────────────────────────────────────────────────────────────────────────
// API CONFIG  (reverse-engineered from the live beatflirtevent.com Angular app)
// ─────────────────────────────────────────────────────────────────────────────
class BeatFlirtApi {
  static const String _base =
      'https://crm.technoderivation.com/api/App/admin/user';
  static const String newsletterUrl = '$_base/add_beatflirt_event_newsletter';
  static const String queryUrl = '$_base/add_beatflirt_event_query';
  static const String ipApiUrl = 'https://ipapi.co/json/';

  static const String _tag = '[BeatFlirtApi]';

  /// Subscribe an email to the newsletter.
  /// Body: { "email": "..." }
  static Future<bool> subscribeNewsletter(String email) async {
    final body = jsonEncode({'email': email});
    print('$_tag → POST $newsletterUrl');
    print('$_tag   request body: $body');
    try {
      final res = await http.post(
        Uri.parse(newsletterUrl),
        headers: const {'Content-Type': 'application/json'},
        body: body,
      );
      print('$_tag ← status: ${res.statusCode}');
      print('$_tag   response body: ${res.body}');
      final ok = _ok(res);
      print('$_tag   subscribeNewsletter result: $ok');
      return ok;
    } catch (e, st) {
      print('$_tag ✖ subscribeNewsletter error: $e');
      print('$_tag   stacktrace: $st');
      rethrow;
    }
  }

  /// Send a booking / registration query.
  /// NOTE: the backend field is literally spelled `coutry_code` (their typo).
  static Future<bool> submitBooking({
    required String name,
    required String email,
    required String countryCode, // e.g. "+91"
    required String phone,
    required String message,
  }) async {
    final body = jsonEncode({
      'name': name,
      'email': email,
      'coutry_code': countryCode,
      'phone': phone,
      'message': message,
    });
    print('$_tag → POST $queryUrl');
    print('$_tag   request body: $body');
    try {
      final res = await http.post(
        Uri.parse(queryUrl),
        headers: const {'Content-Type': 'application/json'},
        body: body,
      );
      print('$_tag ← status: ${res.statusCode}');
      print('$_tag   response body: ${res.body}');
      final ok = _ok(res);
      print('$_tag   submitBooking result: $ok');
      return ok;
    } catch (e, st) {
      print('$_tag ✖ submitBooking error: $e');
      print('$_tag   stacktrace: $st');
      rethrow;
    }
  }

  /// Auto-detect the visitor's dialing code (e.g. "+91"). Returns null on failure.
  static Future<String?> detectCountryCode() async {
    print('$_tag → GET $ipApiUrl');
    try {
      final res = await http.get(Uri.parse(ipApiUrl));
      print('$_tag ← status: ${res.statusCode}');
      print('$_tag   response body: ${res.body}');
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final code = data['country_calling_code'] as String?;
        print('$_tag   detected country_calling_code: $code');
        return code;
      }
      print('$_tag   detectCountryCode: non-200, returning null');
    } catch (e, st) {
      print('$_tag ✖ detectCountryCode error: $e');
      print('$_tag   stacktrace: $st');
    }
    return null;
  }

  static bool _ok(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      print('$_tag   _ok: status ${res.statusCode} not 2xx → false');
      return false;
    }
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map && decoded['status'] != null) {
        final ok = decoded['status'].toString() == '200';
        print(
          '$_tag   _ok: status field = ${decoded['status']} → $ok'
          '${decoded['message'] != null ? " (message: ${decoded['message']})" : ""}',
        );
        return ok;
      }
    } catch (_) {
      print('$_tag   _ok: non-JSON 2xx body → treating as success');
    }
    return true;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MODELS
// ─────────────────────────────────────────────────────────────────────────────
class PlanModel {
  final String name, price, period, tag, fee;
  final List<String> features, missing;
  final Color color;
  final bool popular;
  const PlanModel({
    required this.name,
    required this.price,
    required this.period,
    required this.tag,
    required this.fee,
    required this.features,
    required this.missing,
    required this.color,
    required this.popular,
  });
}

class CountryCode {
  final String name, code;
  const CountryCode(this.name, this.code);
}

class RegistrationFormState {
  final String name, email, phone, message, countryCode;
  final bool isSubmitted, isLoading;
  final String? error;
  const RegistrationFormState({
    this.name = '',
    this.email = '',
    this.phone = '',
    this.message = '',
    this.countryCode = '+91',
    this.isSubmitted = false,
    this.isLoading = false,
    this.error,
  });

  RegistrationFormState copyWith({
    String? name,
    String? email,
    String? phone,
    String? message,
    String? countryCode,
    bool? isSubmitted,
    bool? isLoading,
    Object? error = _sentinel,
  }) => RegistrationFormState(
    name: name ?? this.name,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    message: message ?? this.message,
    countryCode: countryCode ?? this.countryCode,
    isSubmitted: isSubmitted ?? this.isSubmitted,
    isLoading: isLoading ?? this.isLoading,
    error: error == _sentinel ? this.error : error as String?,
  );

  static const Object _sentinel = Object();
}

// ─────────────────────────────────────────────────────────────────────────────
// RIVERPOD PROVIDERS
// ─────────────────────────────────────────────────────────────────────────────
final selectedPlanProvider = StateProvider<int>((ref) => 1);
final openFaqIndexProvider = StateProvider<int?>((ref) => null);

// Newsletter submit state: null = idle, true = sending
final newsletterLoadingProvider = StateProvider<bool>((ref) => false);

final registrationFormProvider =
    StateNotifierProvider<RegistrationFormNotifier, RegistrationFormState>(
      (ref) => RegistrationFormNotifier()..autoDetectCountry(),
    );

class RegistrationFormNotifier extends StateNotifier<RegistrationFormState> {
  RegistrationFormNotifier() : super(const RegistrationFormState());

  void updateName(String v) => state = state.copyWith(name: v);
  void updateEmail(String v) => state = state.copyWith(email: v);
  void updatePhone(String v) => state = state.copyWith(phone: v);
  void updateMessage(String v) => state = state.copyWith(message: v);
  void updateCountry(String v) => state = state.copyWith(countryCode: v);
  void reset() => state = const RegistrationFormState();

  Future<void> autoDetectCountry() async {
    print('[Registration] autoDetectCountry: starting…');
    final code = await BeatFlirtApi.detectCountryCode();
    if (code != null && kCountries.any((c) => c.code == code)) {
      print('[Registration] autoDetectCountry: applying $code');
      state = state.copyWith(countryCode: code);
    } else {
      print(
        '[Registration] autoDetectCountry: keeping default ${state.countryCode}',
      );
    }
  }

  Future<void> submit(GlobalKey<FormState> formKey) async {
    if (!(formKey.currentState?.validate() ?? false)) {
      print('[Registration] submit: form invalid, aborting');
      return;
    }
    print(
      '[Registration] submit: name=${state.name}, email=${state.email}, '
      'country=${state.countryCode}, phone=${state.phone}',
    );
    state = state.copyWith(isLoading: true, error: null);
    try {
      final ok = await BeatFlirtApi.submitBooking(
        name: state.name.trim(),
        email: state.email.trim(),
        countryCode: state.countryCode,
        phone: state.phone.trim(),
        message: state.message.trim().isEmpty
            ? 'Event registration request'
            : state.message.trim(),
      );
      print('[Registration] submit: ok=$ok');
      state = ok
          ? state.copyWith(isLoading: false, isSubmitted: true)
          : state.copyWith(
              isLoading: false,
              error: 'Failed to send. Please try again.',
            );
    } catch (e) {
      print('[Registration] submit: caught error → $e');
      state = state.copyWith(
        isLoading: false,
        error: 'Network error. Please try again.',
      );
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// STATIC DATA  (prices corrected to match the live website)
// ─────────────────────────────────────────────────────────────────────────────
const List<PlanModel> kPlans = [
  PlanModel(
    name: 'Starter Nightlife',
    price: '\$49',
    period: '/month',
    tag: 'Best for small clubs & first-time organizers',
    fee: 'Platform Fee: 2% per ticket',
    features: [
      'Up to 50 Events / Month',
      'Up to 1,000 Attendees / Month',
      'Club Page & Website',
      'Ticket Sales & QR Check-In',
      'Door Payments (Card / UPI)',
      'Guest List Management',
      'Speed Dating Module',
      'User Profiles & Interests',
      "Who's Attending View",
      '3,000 Messages / Month',
      'Basic Analytics & Reports',
    ],
    missing: [
      'Private Chat & Ice-Breakers',
      'VIP Table Reservations',
      'Community Groups & Feeds',
      'Paid Memberships',
      'Multi-Day / Hotel Takeovers',
      'Custom Branding',
      'Priority Support',
      'Celebrity Panel & Media',
    ],
    color: Color(0xFF1565C0),
    popular: false,
  ),
  PlanModel(
    name: 'Social Club Pro',
    price: '\$99',
    period: '/month',
    tag: 'For premium clubs, mixers & speed dating events',
    fee: 'Platform Fee: 1.5% per ticket',
    features: [
      'Everything in Starter Plan',
      'Up to 80 Events / Month',
      'Up to 5,000 Attendees / Month',
      'Advanced Analytics',
      'Private Chat & Ice-Breakers',
      'VIP Table Reservations',
      'Community Groups & Feeds',
      '15,000 Messages / Month',
      'Priority Support',
    ],
    missing: [
      'Paid Memberships',
      'Multi-Day / Hotel Takeovers',
      'Custom Branding',
      'Celebrity Panel & Media',
    ],
    color: kPink,
    popular: true,
  ),
  PlanModel(
    name: 'Lifestyle Elite',
    price: '\$149',
    period: '/month',
    tag: 'For premium clubs, resorts & lifestyle communities',
    fee: 'Platform Fee: 1.5% per ticket',
    features: [
      'Everything in Social Club Pro',
      'Unlimited Events',
      'Unlimited Attendees',
      'Paid Memberships',
      'Multi-Day / Hotel Takeovers',
      'Custom Branding',
      'Celebrity Panel & Media',
      '50,000 Messages / Month',
    ],
    missing: [],
    color: kPurple,
    popular: false,
  ),
];

// Subset of the site's full country list (the API accepts any valid dialing code).
const List<CountryCode> kCountries = [
  CountryCode('India', '+91'),
  CountryCode('USA', '+1'),
  CountryCode('UK', '+44'),
  CountryCode('UAE', '+971'),
  CountryCode('Australia', '+61'),
  CountryCode('Canada', '+1'),
  CountryCode('Singapore', '+65'),
  CountryCode('Germany', '+49'),
  CountryCode('France', '+33'),
  CountryCode('Japan', '+81'),
  CountryCode('Brazil', '+55'),
  CountryCode('South Africa', '+27'),
];

const List<Map<String, String>> kFaqs = [
  {
    'q': 'What is Beat Flirt?',
    'a':
        'Beat Flirt is an all-in-one event management platform designed to help organizers manage bookings, schedules, guest lists, and event operations seamlessly from a single dashboard.',
  },
  {
    'q': 'Who can use Beat Flirt?',
    'a':
        'Beat Flirt is ideal for event organizers, club & venue owners, DJs and party hosts, and nightlife / social event planners of all sizes.',
  },
  {
    'q': 'Can I manage multiple events at once?',
    'a':
        'Yes! Beat Flirt allows you to manage multiple events simultaneously — including scheduling, attendee limits, and different event categories — all from one platform.',
  },
  {
    'q': 'Can I customize the platform for my brand?',
    'a':
        'Absolutely. Beat Flirt supports full customization including branding, UI changes, white-label options, and feature integrations based on your business needs.',
  },
];

const List<Map<String, dynamic>> kTestimonials = [
  {
    'name': 'Elcia Petty',
    'role': 'Event Manager',
    'initials': 'EP',
    'color': kPink,
    'quote':
        'Managing events has never been easier. This software provides all the tools we need to handle registrations, payments, and schedules without any hassle.',
  },
  {
    'name': 'Enderson Will',
    'role': 'Club Owner',
    'initials': 'EW',
    'color': kPurple,
    'quote':
        'We improved our event operations and customer experience significantly. It is reliable, easy to use, and helps us manage bookings efficiently.',
  },
  {
    'name': 'Sushi Vega',
    'role': 'Party Host',
    'initials': 'SV',
    'color': Color(0xFF1565C0),
    'quote':
        'A powerful solution for event organizers. The system is fast, secure, and user-friendly — helping us deliver successful events every single time.',
  },
  {
    'name': 'Ferry Bush',
    'role': 'Venue Director',
    'initials': 'FB',
    'color': Color(0xFF00897B),
    'quote':
        'This platform made managing our events simple and stress-free. From ticket bookings to attendee management, everything runs smoothly.',
  },
];

// Additional services list (from the live site).
const List<String> kAdditionalServices = [
  'Secure Ticketing',
  'VIP Memberships',
  'Integrated Payments',
  'Customer Engagement',
  'Event Management',
  'Hotel Booking Integration',
  'Branding Support',
  'White-Label Support',
  'Marketing & Promotions',
  'Various Payment Solutions',
];

// ─────────────────────────────────────────────────────────────────────────────
// MAIN LANDING PAGE
// ─────────────────────────────────────────────────────────────────────────────
class BeatFlirtLandingPage extends ConsumerWidget {
  const BeatFlirtLandingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final featuresKey = GlobalKey();
    final pricingKey = GlobalKey();
    final registrationKey = GlobalKey();

    void scrollToSection(GlobalKey key) {
      final ctx = key.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOutCubic,
          alignment: 0.05,
        );
      }
    }

    return Scaffold(
      backgroundColor: kBg,
      body: Stack(
        children: [
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                HeroSection(
                  onGetStarted: () => scrollToSection(registrationKey),
                ),
                AboutUsSection(
                  onBookNow: () => scrollToSection(registrationKey),
                ),
                HowBeatFlirtWorksSection(
                  onCreateEvents: () => scrollToSection(featuresKey),
                  onAcceptPayments: () => scrollToSection(pricingKey),
                  onGuestManagement: () => scrollToSection(featuresKey),
                  onTrackRevenue: () => scrollToSection(pricingKey),
                ),
                const AdditionalServicesSection(),
                FeaturesSection(key: featuresKey),
                PricingSection(key: pricingKey),
                const TestimonialsSection(),
                const NewsletterSection(),
                const FAQSection(),
                RegistrationSection(key: registrationKey),
              ],
            ),
          ),
          const Positioned(top: 0, left: 0, right: 0, child: BFNavBar()),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// NAV BAR
// ─────────────────────────────────────────────────────────────────────────────
class BFNavBar extends StatelessWidget {
  const BFNavBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top,
        left: 16,
        right: 8,
        bottom: 10,
      ),
      // Solid background so scrolled content is hidden cleanly behind the
      // navbar instead of bleeding through the old fading gradient.
      decoration: BoxDecoration(
        color: kBg,
        border: Border(bottom: BorderSide(color: kDivider.withOpacity(0.6))),
        boxShadow: [
          BoxShadow(color: kBg, blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          const BFLogo(),
          const Spacer(),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginPage()),
            ),
            child: const Text(
              'Login',
              style: TextStyle(
                color: kText,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
          GradientButton(
            label: 'Sign Up',
            compact: true,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RegisterPage()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION 1 — HERO
// ─────────────────────────────────────────────────────────────────────────────
class HeroSection extends StatelessWidget {
  final VoidCallback onGetStarted;
  const HeroSection({super.key, required this.onGetStarted});

  @override
  Widget build(BuildContext context) {
    // NOTE: do NOT force minHeight: screenHeight — that created a large empty
    // void below the hero content. Let the hero size to its content instead.
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.3),
          radius: 1.2,
          colors: [Color(0xFF2D0A3E), kBg],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          // top 72 clears the fixed navbar; bottom is small so the next
          // section sits right under the hero (no giant gap).
          padding: const EdgeInsets.fromLTRB(24, 72, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 12),
              Text(
                'Beat Flirt',
                style: TextStyle(
                  color: kText,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                  shadows: [
                    const Shadow(blurRadius: 8, color: Colors.pink),
                    const Shadow(blurRadius: 16, color: Colors.pink),
                    Shadow(blurRadius: 24, color: Colors.pink.withOpacity(0.7)),
                    Shadow(blurRadius: 32, color: Colors.pink.withOpacity(0.8)),
                    Shadow(blurRadius: 40, color: Colors.pink.withOpacity(0.8)),
                    Shadow(blurRadius: 48, color: Colors.pink.withOpacity(0.8)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: kPink.withOpacity(0.5)),
                  borderRadius: BorderRadius.circular(20),
                  color: kPink.withOpacity(0.08),
                ),
                child: const Text(
                  '🎉  The All-in-One Platform for Events, Nightlife & Dating',
                  style: TextStyle(color: kPink, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
              const FittedBox(
                child: Text(
                  'EVENT\nMANAGEMENT\nSOFTWARE',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: kText,
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                    letterSpacing: 2,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Manage your events easily with our smart software solution.',
                textAlign: TextAlign.center,
                style: TextStyle(color: kSubText, fontSize: 14, height: 1.7),
              ),
              const SizedBox(height: 28),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [
                  GradientButton(label: 'Get Started', onTap: onGetStarted),
                  OutlinedButton(
                    onPressed: () => _showDemoDialog(context),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: kPink),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                    ),
                    child: const Text(
                      'Request Demo',
                      style: TextStyle(color: kPink),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: const [
                  StatChip(value: '50+', label: 'Events/mo'),
                  StatChip(value: '5K+', label: 'Attendees'),
                  StatChip(value: '99%', label: 'Uptime'),
                  StatChip(value: '24/7', label: 'Support'),
                ],
              ),
              const SizedBox(height: 28),
              const Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  Pill(
                    icon: Icons.confirmation_number_rounded,
                    label: 'Secure Ticketing',
                  ),
                  Pill(
                    icon: Icons.qr_code_scanner_rounded,
                    label: 'QR Check-In',
                  ),
                  Pill(icon: Icons.star_rounded, label: 'VIP Memberships'),
                  Pill(icon: Icons.favorite_rounded, label: 'Speed Dating'),
                  Pill(icon: Icons.analytics_rounded, label: 'Live Analytics'),
                  Pill(icon: Icons.hotel_rounded, label: 'Hotel Booking'),
                ],
              ),
              const SizedBox(height: 28),
              Column(
                children: [
                  Text(
                    'Scroll to explore',
                    style: TextStyle(
                      color: kSubText.withOpacity(0.5),
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: kPink,
                    size: 24,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDemoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: kCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Request a Demo',
          style: TextStyle(color: kText, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Our team will reach out to you within 24 hours to schedule a personalized demo.\n\nPlease register below and we\'ll contact you!',
          style: TextStyle(color: kSubText, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: kSubText)),
          ),
          GradientButton(
            label: 'OK, Got It',
            onTap: () => Navigator.pop(context),
            compact: true,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION 2 — ABOUT US
// ─────────────────────────────────────────────────────────────────────────────
class AboutUsSection extends StatelessWidget {
  final VoidCallback onBookNow;
  const AboutUsSection({super.key, required this.onBookNow});

  @override
  Widget build(BuildContext context) {
    return SectionContent(
      tag: 'ABOUT US',
      title: 'Effortless Event Control',
      subtitle:
          'Beat Flirt simplifies event management with secure bookings, smart scheduling, and seamless customer engagement in one powerful platform.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.network(
              'https://beatflirtevent.com/assets/img/home/about.png',
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
              loadingBuilder: (c, child, p) =>
                  p == null ? child : const _ImagePlaceholder(height: 220),
              errorBuilder: (c, e, s) => const _ImageError(height: 220),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'It helps organizers increase revenue, while delivering smooth, efficient, and memorable event experiences.',
            style: TextStyle(color: kSubText, fontSize: 14, height: 1.65),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: GradientButton(label: 'Book Now', onTap: onBookNow),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION 3 — HOW BEAT FLIRT WORKS  (gaps between cards reduced)
// ─────────────────────────────────────────────────────────────────────────────
class HowBeatFlirtWorksSection extends StatelessWidget {
  final VoidCallback onCreateEvents,
      onAcceptPayments,
      onGuestManagement,
      onTrackRevenue;
  const HowBeatFlirtWorksSection({
    super.key,
    required this.onCreateEvents,
    required this.onAcceptPayments,
    required this.onGuestManagement,
    required this.onTrackRevenue,
  });

  @override
  Widget build(BuildContext context) {
    final steps = [
      {
        'title': 'Create Events',
        'desc':
            'Set up your event in minutes — add details, set capacity, ticket pricing, and publish instantly.',
        'image': 'https://beatflirtevent.com/assets/img/home/feature/img1.jpg',
        'onTap': onCreateEvents,
      },
      {
        'title': 'Accept Payments',
        'desc':
            'Collect payments seamlessly via Card, UPI, and multiple payment gateways with full security.',
        'image': 'https://beatflirtevent.com/assets/img/home/feature/img2.jpg',
        'onTap': onAcceptPayments,
      },
      {
        'title': 'Guest Management',
        'desc':
            'Manage guest lists, check-ins, VIP tables, and attendee data from one smart dashboard.',
        'image': 'https://beatflirtevent.com/assets/img/home/feature/img3.jpg',
        'onTap': onGuestManagement,
      },
      {
        'title': 'Track Revenue',
        'desc':
            'Monitor ticket sales, revenue, and attendance in real time with powerful analytics tools.',
        'image': 'https://beatflirtevent.com/assets/img/home/feature/img4.jpg',
        'onTap': onTrackRevenue,
      },
    ];

    return SectionContent(
      tag: 'HOW BEAT FLIRT WORKS',
      title: 'Launch, Manage & Grow\nYour Events',
      subtitle:
          'From ticket creation to real-time insights — Beat Flirt handles everything.',
      child: Column(
        children: List.generate(steps.length, (i) {
          final step = steps[i];
          return GestureDetector(
            onTap: step['onTap'] as VoidCallback,
            child: Container(
              // ↓ gap reduced from 20 → kCardGap, and no gap after the last card
              margin: EdgeInsets.only(
                bottom: i == steps.length - 1 ? 0 : kCardGap,
              ),
              decoration: BoxDecoration(
                color: kCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kDivider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                    child: Image.network(
                      step['image'] as String,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      loadingBuilder: (c, child, p) => p == null
                          ? child
                          : const _ImagePlaceholder(height: 160),
                      errorBuilder: (c, e, s) => const _ImageError(height: 160),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step['title'] as String,
                          style: const TextStyle(
                            color: kText,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          step['desc'] as String,
                          style: const TextStyle(
                            color: kSubText,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: const [
                            Text(
                              'Learn more',
                              style: TextStyle(
                                color: kPink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(width: 6),
                            Icon(
                              Icons.arrow_forward_rounded,
                              color: kPink,
                              size: 18,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION — ADDITIONAL SERVICES  (from the live site)
// ─────────────────────────────────────────────────────────────────────────────
class AdditionalServicesSection extends StatelessWidget {
  const AdditionalServicesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return SectionContent(
      tag: 'ADDITIONAL SERVICES',
      title: 'Best Event Management\nSoftware',
      subtitle:
          'A seamless event management experience designed for modern organizers — secure bookings, smart automation, and easy tools.',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: kAdditionalServices
            .map(
              (s) => Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: kCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: kDivider),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: kGreen,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(s, style: const TextStyle(color: kText, fontSize: 12)),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION 4 — FEATURES
// ─────────────────────────────────────────────────────────────────────────────
class FeaturesSection extends StatelessWidget {
  const FeaturesSection({super.key});

  static const features = [
    FeatureData(
      Icons.confirmation_number_rounded,
      'Secure Ticketing',
      'Sell tickets with full fraud protection and QR validation at entry.',
    ),
    FeatureData(
      Icons.star_border_rounded,
      'VIP Memberships',
      'Create exclusive VIP tiers with premium perks and table reservations.',
    ),
    FeatureData(
      Icons.account_balance_wallet_rounded,
      'Integrated Payments',
      'Accept Card, UPI, and global payment methods with instant payouts.',
    ),
    FeatureData(
      Icons.forum_outlined,
      'Customer Engagement',
      'Send campaigns, push notifications, and keep your audience connected.',
    ),
    FeatureData(
      Icons.calendar_today_rounded,
      'Event Management',
      'Manage schedules, vendors, and operations all from one dashboard.',
    ),
    FeatureData(
      Icons.hotel_rounded,
      'Hotel Booking',
      'Offer multi-day event packages with integrated hotel accommodations.',
    ),
    FeatureData(
      Icons.branding_watermark_rounded,
      'Custom Branding',
      'White-label the platform with your logo, colors, and custom domain.',
    ),
    FeatureData(
      Icons.favorite_rounded,
      'Speed Dating',
      'Run structured speed dating rounds with smart matchmaking algorithms.',
    ),
    FeatureData(
      Icons.campaign_rounded,
      'Marketing & Promos',
      'Run targeted promotions, discount codes, and influencer campaigns.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SectionContent(
      tag: 'FEATURES',
      title: 'Everything You Need\nIn One Platform',
      subtitle: 'Powerful tools built for modern event organizers.',
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.92,
        ),
        itemCount: features.length,
        itemBuilder: (_, i) => FeatureCard(feature: features[i]),
      ),
    );
  }
}

class FeatureData {
  final IconData icon;
  final String title, desc;
  const FeatureData(this.icon, this.title, this.desc);
}

class FeatureCard extends StatelessWidget {
  final FeatureData feature;
  const FeatureCard({required this.feature, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [kPink, kPurple],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(feature.icon, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            feature.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: kText,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Text(
              feature.desc,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: kSubText,
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION 5 — PRICING
// ─────────────────────────────────────────────────────────────────────────────
class PricingSection extends ConsumerWidget {
  const PricingSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedPlanProvider);
    final plan = kPlans[selected];
    return SectionContent(
      tag: 'PRICING',
      title: 'Choose the Perfect\nPlan for You',
      subtitle:
          'Flexible plans for every organizer — from first-timers to elite brands.',
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: kDivider),
            ),
            padding: const EdgeInsets.all(4),
            child: Row(
              children: List.generate(kPlans.length, (i) {
                final isSelected = selected == i;
                return Expanded(
                  child: GestureDetector(
                    onTap: () =>
                        ref.read(selectedPlanProvider.notifier).state = i,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? LinearGradient(colors: [kPlans[i].color, kPurple])
                            : null,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Text(
                        kPlans[i].name,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isSelected ? kText : kSubText,
                          fontSize: 10,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.04),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: PlanCard(plan: plan, key: ValueKey(selected)),
          ),
          const SizedBox(height: kCardGap),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kPink.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.business_rounded, color: kPink, size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'White-Label',
                        style: TextStyle(
                          color: kText,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'Custom pricing for large brands & international expansion.',
                        style: TextStyle(color: kSubText, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () => _showContactDialog(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: kPink),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  child: const Text(
                    'Contact Us',
                    style: TextStyle(color: kPink, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: kCardGap),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kDivider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Optional Add-On Modules',
                  style: TextStyle(
                    color: kText,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 12),
                ...[
                  ('Speed Dating Add-On (per event)', '\$49'),
                  ('Featured Event Listing', '\$29 / event'),
                  ('Extra Messaging Pack (10k messages)', '\$25'),
                  ('SMS + WhatsApp Campaign Pack', '\$39'),
                  ('Advanced Matchmaking AI', '\$79 / month'),
                ].map(
                  (e) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.add_circle_outline_rounded,
                          color: kPink,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            e.$1,
                            style: const TextStyle(
                              color: kSubText,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Text(
                          e.$2,
                          style: const TextStyle(
                            color: kPink,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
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

  void _showContactDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: kCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'White-Label Enquiry',
          style: TextStyle(color: kText, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'For custom white-label pricing and enterprise solutions, please reach out to our sales team.\n\n📧 sales@beatflirtevent.com\n📞 +1 (800) BEAT-FLT',
          style: TextStyle(color: kSubText, height: 1.7),
        ),
        actions: [
          GradientButton(
            label: 'Got It',
            onTap: () => Navigator.pop(context),
            compact: true,
          ),
        ],
      ),
    );
  }
}

class PlanCard extends StatelessWidget {
  final PlanModel plan;
  const PlanCard({required this.plan, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: plan.popular ? kPink : kDivider,
          width: plan.popular ? 2 : 1,
        ),
        boxShadow: plan.popular
            ? [BoxShadow(color: kPink.withOpacity(0.15), blurRadius: 20)]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (plan.popular)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [kPink, kPurple]),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'MOST POPULAR',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          Text(
            plan.name,
            style: const TextStyle(
              color: kText,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(plan.tag, style: const TextStyle(color: kSubText, fontSize: 12)),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                plan.price,
                style: TextStyle(
                  color: plan.color,
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  plan.period,
                  style: const TextStyle(color: kSubText, fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(plan.fee, style: const TextStyle(color: kPink, fontSize: 12)),
          const SizedBox(height: 16),
          const Divider(color: kDivider),
          const SizedBox(height: 12),
          ...plan.features.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: kGreen,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      f,
                      style: const TextStyle(color: kText, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (plan.missing.isNotEmpty) ...[
            const SizedBox(height: 4),
            ...plan.missing.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  children: [
                    const Icon(Icons.cancel_rounded, color: kRed, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        m,
                        style: const TextStyle(color: kSubText, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: plan.color,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 4,
              ),
              child: const Text(
                'Get Started',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION 6 — TESTIMONIALS
// ─────────────────────────────────────────────────────────────────────────────
class TestimonialsSection extends StatelessWidget {
  const TestimonialsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return SectionContent(
      tag: 'TESTIMONIALS',
      title: 'What Our Customers\nAre Saying',
      subtitle:
          'Trusted by event organizers and nightlife professionals worldwide.',
      child: Column(
        children: List.generate(
          kTestimonials.length,
          (i) => Padding(
            padding: EdgeInsets.only(
              bottom: i == kTestimonials.length - 1 ? 0 : kCardGap,
            ),
            child: TestimonialCard(data: kTestimonials[i]),
          ),
        ),
      ),
    );
  }
}

class TestimonialCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const TestimonialCard({required this.data, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kDivider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: (data['color'] as Color).withOpacity(0.2),
                radius: 22,
                child: Text(
                  data['initials'] as String,
                  style: TextStyle(
                    color: data['color'] as Color,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['name'] as String,
                      style: const TextStyle(
                        color: kText,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      data['role'] as String,
                      style: const TextStyle(color: kSubText, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Row(
                children: List.generate(
                  5,
                  (_) =>
                      const Icon(Icons.star_rounded, color: kAmber, size: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '"${data['quote']}"',
            style: const TextStyle(
              color: kSubText,
              fontSize: 13,
              height: 1.6,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION — NEWSLETTER  (wired to real API)
// ─────────────────────────────────────────────────────────────────────────────
class NewsletterSection extends ConsumerStatefulWidget {
  const NewsletterSection({super.key});
  @override
  ConsumerState<NewsletterSection> createState() => _NewsletterSectionState();
}

class _NewsletterSectionState extends ConsumerState<NewsletterSection> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      print('[Newsletter] _submit: form invalid, aborting');
      return;
    }
    print('[Newsletter] _submit: email=${_emailCtrl.text.trim()}');
    ref.read(newsletterLoadingProvider.notifier).state = true;
    bool ok;
    try {
      ok = await BeatFlirtApi.subscribeNewsletter(_emailCtrl.text.trim());
    } catch (e) {
      print('[Newsletter] _submit: caught error → $e');
      ok = false;
    }
    print('[Newsletter] _submit: ok=$ok');
    ref.read(newsletterLoadingProvider.notifier).state = false;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: ok ? kGreen : kRed,
        content: Text(
          ok
              ? 'Subscribed to newsletter successfully!'
              : 'Failed to subscribe. Please try again.',
        ),
      ),
    );
    if (ok) _emailCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(newsletterLoadingProvider);
    return SectionContent(
      tag: 'STAY UPDATED',
      title: 'Get Weekly Newsletters',
      subtitle: 'Stay updated with upcoming events & special offers.',
      child: Form(
        key: _formKey,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1A0A2E), Color(0xFF0D1A2E)],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kDivider),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: kText, fontSize: 14),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Email required';
                    if (!RegExp(
                      r'^[\w.\-]+@([\w\-]+\.)+[\w\-]{2,4}$',
                    ).hasMatch(v.trim())) {
                      return 'Enter a valid email';
                    }
                    return null;
                  },
                  decoration: const InputDecoration(
                    hintText: 'Your email address',
                    hintStyle: TextStyle(color: kSubText),
                    prefixIcon: Icon(
                      Icons.email_outlined,
                      color: kSubText,
                      size: 20,
                    ),
                    border: InputBorder.none,
                    errorStyle: TextStyle(color: kRed, fontSize: 11),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              loading
                  ? const SizedBox(
                      width: 40,
                      height: 40,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: kPink,
                          strokeWidth: 2,
                        ),
                      ),
                    )
                  : GradientButton(
                      label: 'Subscribe',
                      onTap: _submit,
                      compact: true,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION 7 — FAQ
// ─────────────────────────────────────────────────────────────────────────────
class FAQSection extends ConsumerWidget {
  const FAQSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final openIndex = ref.watch(openFaqIndexProvider);
    return SectionContent(
      tag: 'FAQ',
      title: 'Frequently Asked\nQuestions',
      subtitle: 'Everything you need to know about using Beat Flirt.',
      child: Column(
        children: List.generate(kFaqs.length, (i) {
          final faq = kFaqs[i];
          final isOpen = openIndex == i;
          return GestureDetector(
            onTap: () => ref.read(openFaqIndexProvider.notifier).state = isOpen
                ? null
                : i,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: EdgeInsets.only(
                bottom: i == kFaqs.length - 1 ? 0 : kCardGap,
              ),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isOpen ? kPink.withOpacity(0.08) : kCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isOpen ? kPink.withOpacity(0.4) : kDivider,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          faq['q']!,
                          style: TextStyle(
                            color: isOpen ? kPink : kText,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      AnimatedRotation(
                        turns: isOpen ? 0.5 : 0,
                        duration: const Duration(milliseconds: 250),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: isOpen ? kPink : kSubText,
                        ),
                      ),
                    ],
                  ),
                  AnimatedCrossFade(
                    firstChild: const SizedBox.shrink(),
                    secondChild: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        faq['a']!,
                        style: const TextStyle(
                          color: kSubText,
                          fontSize: 13,
                          height: 1.6,
                        ),
                      ),
                    ),
                    crossFadeState: isOpen
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    duration: const Duration(milliseconds: 250),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION 8 — REGISTRATION  (wired to real booking API)
// ─────────────────────────────────────────────────────────────────────────────
class RegistrationSection extends ConsumerStatefulWidget {
  const RegistrationSection({super.key});
  @override
  ConsumerState<RegistrationSection> createState() =>
      _RegistrationSectionState();
}

class _RegistrationSectionState extends ConsumerState<RegistrationSection> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController nameCtrl, emailCtrl, phoneCtrl, messageCtrl;

  @override
  void initState() {
    super.initState();
    final fs = ref.read(registrationFormProvider);
    nameCtrl = TextEditingController(text: fs.name);
    emailCtrl = TextEditingController(text: fs.email);
    phoneCtrl = TextEditingController(text: fs.phone);
    messageCtrl = TextEditingController(text: fs.message);

    final n = ref.read(registrationFormProvider.notifier);
    nameCtrl.addListener(() => n.updateName(nameCtrl.text));
    emailCtrl.addListener(() => n.updateEmail(emailCtrl.text));
    phoneCtrl.addListener(() => n.updatePhone(phoneCtrl.text));
    messageCtrl.addListener(() => n.updateMessage(messageCtrl.text));
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    messageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(registrationFormProvider);
    final notifier = ref.read(registrationFormProvider.notifier);

    // surface API errors as a snackbar
    ref.listen(registrationFormProvider, (prev, next) {
      if (next.error != null && next.error != prev?.error) {
        // ScaffoldMessenger.of(context).showSnackBar(
        //   SnackBar(backgroundColor: kRed, content: Text(next.error!)),
        // );
        Get.snackbar('Error', next.error!, backgroundColor: kRed, colorText: Colors.white ,snackPosition: SnackPosition.TOP,duration: const Duration(seconds: 3));
      }
    });

    return SectionContent(
      tag: 'RESERVATION',
      title: 'Event Registration',
      subtitle: 'Register easily and manage your events seamlessly.',
      child: form.isSubmitted
          ? _buildSuccess(notifier)
          : _buildForm(form, notifier),
    );
  }

  Widget _buildSuccess(RegistrationFormNotifier notifier) {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 24),
          Container(
            width: 90,
            height: 90,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [kPink, kPurple]),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 50,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Registration Successful!',
            style: TextStyle(
              color: kText,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          const Text(
            "Thank you for registering!\nWe'll send confirmation details to your email shortly.",
            textAlign: TextAlign.center,
            style: TextStyle(color: kSubText, fontSize: 14, height: 1.6),
          ),
          const SizedBox(height: 24),
          GradientButton(
            label: 'Register Another',
            onTap: () {
              notifier.reset();
              nameCtrl.clear();
              emailCtrl.clear();
              phoneCtrl.clear();
              messageCtrl.clear();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildForm(
    RegistrationFormState form,
    RegistrationFormNotifier notifier,
  ) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildField(
            controller: nameCtrl,
            hint: 'Full Name',
            icon: Icons.person_outline_rounded,
            keyboardType: TextInputType.name,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Please enter your full name'
                : null,
          ),
          const SizedBox(height: 14),
          _buildField(
            controller: emailCtrl,
            hint: 'Email Address',
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Email is required';
              if (!RegExp(
                r'^[\w.\-]+@([\w\-]+\.)+[\w\-]{2,4}$',
              ).hasMatch(v.trim())) {
                return 'Enter a valid email address';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: _buildCountryDropdown(form, notifier)),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: _buildField(
                  controller: phoneCtrl,
                  hint: 'Phone Number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Phone required';
                    if (!RegExp(r'^[0-9]{8,15}$').hasMatch(v.trim())) {
                      return 'Enter 8–15 digits';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildField(
            controller: messageCtrl,
            hint: 'Event Name / Message',
            icon: Icons.event_rounded,
            maxLines: 3,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Please enter event name / message'
                : null,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: form.isLoading
                ? Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [kPink, kPurple]),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  )
                : ElevatedButton(
                    onPressed: () => notifier.submit(_formKey),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPink,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 6,
                      shadowColor: kPink.withOpacity(0.4),
                    ),
                    child: const Text(
                      'BOOK NOW',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      maxLines: maxLines,
      style: const TextStyle(color: kText, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: kSubText),
        prefixIcon: Icon(icon, color: kSubText, size: 20),
        filled: true,
        fillColor: kCard,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kDivider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kDivider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kPink, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kRed),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kRed, width: 2),
        ),
        errorStyle: const TextStyle(color: kRed, fontSize: 11),
      ),
    );
  }

  Widget _buildCountryDropdown(
    RegistrationFormState form,
    RegistrationFormNotifier notifier,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      height: 52,
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kDivider),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: kCountries.any((c) => c.code == form.countryCode)
              ? form.countryCode
              : null,
          dropdownColor: kCard,
          style: const TextStyle(color: kText, fontSize: 12),
          icon: const Icon(Icons.arrow_drop_down_rounded, color: kSubText),
          isExpanded: true,
          items: kCountries
              .map(
                (c) => DropdownMenuItem(
                  value: c.code,
                  child: Text(
                    '${c.name} (${c.code})',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) notifier.updateCountry(v);
          },
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SHARED CONTENT WRAPPER  (reduced padding → smaller gaps between sections)
// ─────────────────────────────────────────────────────────────────────────────
class SectionContent extends StatelessWidget {
  final String tag, title, subtitle;
  final Widget child;
  const SectionContent({
    super.key,
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: kBg,
      padding: EdgeInsets.fromLTRB(20, kSectionPadTop, 20, kSectionPadBottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: kPink.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kPink.withOpacity(0.3)),
            ),
            child: Text(
              tag,
              style: const TextStyle(
                color: kPink,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: kText,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(color: kSubText, fontSize: 13, height: 1.6),
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SHARED SMALL WIDGETS
// ─────────────────────────────────────────────────────────────────────────────
class BFLogo extends StatelessWidget {
  final bool large;
  const BFLogo({super.key, this.large = false});

  @override
  Widget build(BuildContext context) {
    final size = large ? 44.0 : 36.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [kPink, kPurple]),
            borderRadius: BorderRadius.circular(size * 0.22),
          ),
          alignment: Alignment.center,
          // Use a bundled asset; falls back to a music icon if missing.
          child: Image.asset(
            'assets/logo/logo.png',
            width: size * 0.55,
            errorBuilder: (_, __, ___) => Icon(
              Icons.music_note_rounded,
              color: Colors.white,
              size: size * 0.55,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'Beat Flirt',
          style: TextStyle(
            color: kText,
            fontSize: large ? 20 : 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }
}

class StatChip extends StatelessWidget {
  final String value, label;
  const StatChip({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (b) =>
              const LinearGradient(colors: [kPink, kPurple]).createShader(b),
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Text(label, style: const TextStyle(color: kSubText, fontSize: 11)),
      ],
    );
  }
}

class Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  const Pill({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kDivider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: kPink, size: 16),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: kText, fontSize: 12)),
        ],
      ),
    );
  }
}

class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool compact;
  const GradientButton({
    super.key,
    required this.label,
    this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 9)
            : const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [kPink, kPurple]),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: kPink.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: compact ? 13 : 15,
          ),
        ),
      ),
    );
  }
}

// Small reusable image loading / error placeholders.
class _ImagePlaceholder extends StatelessWidget {
  final double height;
  const _ImagePlaceholder({required this.height});
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    color: kCard,
    child: const Center(child: CircularProgressIndicator(color: kPink)),
  );
}

class _ImageError extends StatelessWidget {
  final double height;
  const _ImageError({required this.height});
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      color: kCard,
      borderRadius: BorderRadius.circular(20),
    ),
    child: const Center(
      child: Icon(
        Icons.image_not_supported_outlined,
        color: kSubText,
        size: 48,
      ),
    ),
  );
}
