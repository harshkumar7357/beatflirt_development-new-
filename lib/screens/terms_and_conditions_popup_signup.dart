import 'package:flutter/material.dart';

/// ---------------------------------------------------------------------
/// BeatFlirt brand design tokens (colors, gradients, radii) extracted
/// from the live site's stylesheet (styles.css :root variables) and the
/// dark "Terms of Use" modal header seen on the signup page.
/// ---------------------------------------------------------------------
class BeatFlirtColors {
  BeatFlirtColors._();

  // Core brand palette (from :root in styles.css)
  static const Color primary = Color(0xFFE84393); // --primary
  static const Color primaryLight = Color(0xFFFD79A8); // --primary-light
  static const Color primaryDark = Color(0xFFC44569); // --primary-dark
  static const Color violet = Color(0xFF6C5CE7); // --violet
  static const Color violetLight = Color(0xFFA29BFE); // --violet-light
  static const Color sky = Color(0xFF0984E3); // --sky
  static const Color skyLight = Color(0xFF74B9FF); // --sky-light
  static const Color coral = Color(0xFFFF7675); // --coral
  static const Color mint = Color(0xFF00B894); // --mint
  static const Color gold = Color(0xFFFDCB6E); // --gold

  // Backgrounds
  static const Color white = Colors.white;
  static const Color bgTint = Color(0xFFFAFBFF);
  static const Color bgRose = Color(0xFFFFF5F9);
  static const Color bgLavender = Color(0xFFF6F3FF);
  static const Color bgSky = Color(0xFFF0F9FF);

  // Text
  static const Color text = Color(0xFF2D3436);
  static const Color textMuted = Color(0xFF636E72);
  static const Color border = Color(0x142D3436); // rgba(45,52,54,0.08)

  // The dark plum/maroon header bar used on the in-app "Terms of Use"
  // modal (sampled directly from the screenshot: RGB 45,14,45).
  static const Color modalHeaderStart = Color(0xFF2D0E2D);
  static const Color modalHeaderEnd = Color(0xFF1E082B);
  static const Color modalCloseBg = Color(0xFF170817);

  // Brand gradient: linear-gradient(135deg, #e84393 0%, #6c5ce7 50%, #0984e3 100%)
  static const LinearGradient gradientBrand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, violet, sky],
    stops: [0.0, 0.5, 1.0],
  );

  // Soft background gradient: linear-gradient(135deg, #fff5f9 0%, #f6f3ff 50%, #f0f9ff 100%)
  static const LinearGradient gradientSoft = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [bgRose, bgLavender, bgSky],
    stops: [0.0, 0.5, 1.0],
  );

  // Dark header gradient for the modal-style bar
  static const LinearGradient gradientModalHeader = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [modalHeaderStart, modalHeaderEnd],
  );

  static const double radius = 16;
  static const double radiusSm = 10;

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x146C5CE7), // rgba(108,92,231,0.08)
      blurRadius: 24,
      offset: Offset(0, 4),
    ),
  ];
}

/// Terms & Conditions screen, styled to match BeatFlirt's UI.
class TermsAndConditionsScreen extends StatelessWidget {
  const TermsAndConditionsScreen({super.key});

  static const String? _fontFamily = null;

  static const TextStyle _bodyStyle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14.0,
    height: 1.6,
    color: BeatFlirtColors.text,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle _boldStyle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14.0,
    height: 1.6,
    color: BeatFlirtColors.text,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle _headingStyle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16.0,
    height: 1.35,
    color: BeatFlirtColors.primaryDark,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BeatFlirtColors.bgTint,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeaderBar(context),
            Expanded(child: _buildContentCard(context)),
          ],
        ),
      ),
    );
  }

  /// Dark plum header bar with title + close (X) button, matching the
  /// "Term of use NightParty" modal header seen on beatflirtevent.com.
  Widget _buildHeaderBar(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        gradient: BeatFlirtColors.gradientModalHeader,
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Terms of Use — BeatFlirt',
              style: TextStyle(
                fontFamily: _fontFamily,
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: BeatFlirtColors.modalCloseBg,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.close, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  /// White rounded content card holding the scrollable Terms of Use body,
  /// echoing the card look (16px radius, soft shadow) from styles.css.
  Widget _buildContentCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: BeatFlirtColors.white,
        borderRadius: BorderRadius.circular(BeatFlirtColors.radius),
        boxShadow: BeatFlirtColors.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
              children: [
                // ----- Title block -----
                const Center(
                  child: Text(
                    'TERMS AND CONDITIONS',
                    style: TextStyle(
                      fontFamily: _fontFamily,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: BeatFlirtColors.text,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Center(
                  child: Text(
                    'Operated by Technoderivation Pvt. Ltd.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: _fontFamily,
                      fontSize: 13,
                      color: BeatFlirtColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: BeatFlirtColors.gradientSoft,
                      borderRadius: BorderRadius.circular(50),
                      border: Border.all(
                        color: BeatFlirtColors.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: const Text(
                      'IMPORTANT LEGAL NOTICE',
                      style: TextStyle(
                        fontFamily: _fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: BeatFlirtColors.primaryDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Divider(color: BeatFlirtColors.border, thickness: 1, height: 1),
                const SizedBox(height: 24),

                // ----- Introduction -----
                const Padding(
                  padding: EdgeInsets.only(bottom: 24),
                  child: Text(
                    'Welcome to BeatFlirt. These Terms and Conditions govern your use of the BeatFlirt mobile application and all associated services. Please read them carefully before using the App. By creating an account or using the App, you acknowledge that you have read, understood, and agree to be bound by these Terms.',
                    style: _boldStyle,
                    textAlign: TextAlign.justify,
                  ),
                ),

                // ----- Sections -----
                _buildSection(1, 'Acceptance of Terms', [
                  'By downloading, installing, accessing, or using the BeatFlirt mobile application ("App"), you agree to be bound by these Terms and Conditions ("Terms"). If you do not agree with any part of these Terms, you must not use the App.',
                  'These Terms constitute a legally binding agreement between you ("User," "you," or "your") and BeatFlirt ("we," "us," or "our"), operated by Technoderivation Pvt. Ltd.',
                ]),

                _buildSection(2, 'Description of Service', [
                  'BeatFlirt is a global collaboration network platform designed for the nightlife, entertainment, and events industry. The App connects influencers, DJs, event managers, club owners, promoters, models, digital marketing agencies, bartenders, security professionals, and other creative professionals worldwide.',
                  'The App facilitates professional networking, event collaboration, talent discovery, and business partnerships within the entertainment and nightlife ecosystem.',
                ]),

                _buildSection(3, 'User Eligibility', [
                  'You must be at least 18 years of age to create an account and use the App.',
                  'By using the App, you represent and warrant that you are at least 18 years old and have the legal capacity to enter into these Terms.',
                  'Users under 18 are strictly prohibited from using the App.',
                ]),

                _buildSection(4, 'Account Registration', [
                  'To access certain features, you must register for an account by providing accurate, current, and complete information including but not limited to your name, email address, phone number, and professional category.',
                  'You are responsible for maintaining the confidentiality of your account credentials and for all activities that occur under your account.',
                  'You must notify BeatFlirt immediately of any unauthorized use of your account.',
                  'Providing false, misleading, or incomplete registration information may result in immediate account suspension or termination.',
                ]),

                _buildSection(5, 'User Conduct and Responsibilities', [
                  'You agree to use the App only for lawful purposes and in accordance with these Terms. You agree NOT to:',
                  '• Use the App in any way that violates applicable local, national, or international laws or regulations.',
                  '• Impersonate any person or entity or falsely state or misrepresent your professional affiliation.',
                  '• Upload, post, or share content that is obscene, offensive, defamatory, threatening, harassing, or otherwise objectionable.',
                  '• Engage in any form of harassment, discrimination, or bullying toward other users.',
                  '• Use the App for any unauthorized commercial solicitation or spam.',
                  '• Attempt to gain unauthorized access to other users\' accounts, the App\'s systems, or networks.',
                  '• Interfere with or disrupt the App\'s servers or networks.',
                  '• Use any automated system, bot, or scraper to access the App.',
                  '• Share or distribute content that infringes upon the intellectual property rights of others.',
                ]),

                _buildSection(6, 'Content and Intellectual Property', [
                  'All content on the App, including text, graphics, logos, images, audio, and software, is the property of BeatFlirt or its content suppliers and is protected by intellectual property laws.',
                  'Users retain ownership of the content they submit to the App. By posting content, you grant BeatFlirt a non-exclusive, worldwide, royalty-free license to use, reproduce, modify, and distribute such content in connection with the App\'s services.',
                  'You are solely responsible for ensuring that the content you post does not violate any third-party intellectual property rights or applicable laws.',
                ]),

                _buildSection(7, 'Professional Networking and Collaboration', [
                  'BeatFlirt serves as a platform to facilitate professional connections. We do not guarantee the quality, safety, or legality of the services offered by other users, nor do we guarantee the accuracy of user profiles or listings.',
                  'Users are advised to conduct their own due diligence before entering into any professional agreements, collaborations, or transactions with other users.',
                  'BeatFlirt is not a party to any agreements between users and shall not be liable for any disputes, losses, or damages arising from user-to-user interactions.',
                ]),

                _buildSection(8, 'Events and Promotions', [
                  'Event listings, promotions, and related content on the App are provided by users and third parties. BeatFlirt does not organize, host, or guarantee the events listed on the platform.',
                  'BeatFlirt is not responsible for cancellations, changes, or any issues related to events promoted through the App.',
                  'Users attending or participating in events discovered through the App do so at their own risk.',
                ]),

                _buildSection(9, 'Payments and Subscriptions', [
                  'Certain features of the App may require payment or subscription. All payments are processed through secure third-party payment providers.',
                  'Subscription fees are non-refundable except as required by applicable law or as expressly stated in our refund policy.',
                  'BeatFlirt reserves the right to modify pricing at any time with prior notice to users.',
                ]),

                _buildSection(10, 'Privacy', [
                  'Your use of the App is also governed by our Privacy Policy, which explains how we collect, use, store, and share your personal information.',
                  'By using the App, you consent to the data practices described in our Privacy Policy.',
                ]),

                _buildSection(11, 'Termination', [
                  'BeatFlirt reserves the right to suspend, disable, or terminate your account at any time for any reason, including but not limited to violation of these Terms.',
                  'Upon termination, your right to use the App will immediately cease. Provisions of these Terms that by their nature should survive termination shall remain in effect.',
                  'You may deactivate your account at any time through the App\'s settings or by contacting our support team.',
                ]),

                _buildSection(12, 'Limitation of Liability', [
                  'To the fullest extent permitted by law, BeatFlirt and its affiliates, directors, employees, and agents shall not be liable for any indirect, incidental, special, consequential, or punitive damages, including but not limited to loss of profits, data, or goodwill, arising from your use of or inability to use the App.',
                  'BeatFlirt does not warrant that the App will be uninterrupted, error-free, or free of harmful components.',
                ]),

                _buildSection(13, 'Indemnification', [
                  'You agree to indemnify, defend, and hold harmless BeatFlirt and its affiliates, officers, directors, employees, and agents from and against any and all claims, damages, losses, and expenses (including reasonable attorneys\' fees) arising from your use of the App, your violation of these Terms, or your violation of any rights of another party.',
                ]),

                _buildSection(14, 'Modifications to Terms', [
                  'BeatFlirt reserves the right to modify these Terms at any time. Changes will be effective upon posting the updated Terms within the App or notifying you via email or in-app notification.',
                  'Your continued use of the App after any such changes constitutes your acceptance of the new Terms.',
                  'It is your responsibility to review these Terms periodically for updates.',
                ]),

                _buildSection(15, 'Governing Law and Dispute Resolution', [
                  'These Terms shall be governed by and construed in accordance with the laws of India, without regard to its conflict of law provisions.',
                  'Any disputes arising out of or in connection with these Terms shall be subject to the exclusive jurisdiction of the courts in Jaipur, Rajasthan, India.',
                  'You agree to attempt to resolve any disputes with BeatFlirt informally before initiating any legal proceedings.',
                ]),

                _buildSection(16, 'Severability', [
                  'If any provision of these Terms is found to be unenforceable or invalid, that provision shall be limited or eliminated to the minimum extent necessary so that these Terms shall otherwise remain in full force and effect.',
                ]),

                _buildSection(17, 'Entire Agreement', [
                  'These Terms, together with the Privacy Policy, constitute the entire agreement between you and BeatFlirt regarding your use of the App, superseding any prior agreements.',
                ]),

                _buildSection(18, 'Contact Information', [
                  'If you have any questions, concerns, or feedback regarding these Terms, please contact us at:',
                  '• Email: support@beatflirtevent.com',
                  '• Phone: +91 9549828228',
                  '• Website: www.beatflirtevent.com',
                  '• Address: Technoderivation Pvt. Ltd., Jaipur, Rajasthan, India',
                ]),
              ],
            ),
          ),
          
          // ----- Bottom acceptance actions -----
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: const BoxDecoration(
              color: Color(0xFFFAFBFF),
              border: Border(
                top: BorderSide(color: BeatFlirtColors.border),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: BeatFlirtColors.gradientSoft,
                    borderRadius: BorderRadius.circular(BeatFlirtColors.radiusSm),
                  ),
                  child: const Text(
                    'By continuing to use BeatFlirt, you acknowledge that you have '
                    'read, understood, and agree to be bound by these Terms of Use.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: _fontFamily,
                      fontSize: 12,
                      height: 1.4,
                      color: BeatFlirtColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: BeatFlirtColors.violet),
                          foregroundColor: BeatFlirtColors.violet,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(50),
                          ),
                        ),
                        child: const Text(
                          'Decline',
                          style: TextStyle(
                            fontFamily: _fontFamily,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Ink(
                        decoration: BoxDecoration(
                          gradient: BeatFlirtColors.gradientBrand,
                          borderRadius: BorderRadius.circular(50),
                          boxShadow: [
                            BoxShadow(
                              color: BeatFlirtColors.primary.withValues(alpha: 0.35),
                              blurRadius: 20,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(50),
                          onTap: () => Navigator.of(context).pop(true),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Center(
                              child: Text(
                                'I Agree',
                                style: TextStyle(
                                  fontFamily: _fontFamily,
                                  color: Colors.black,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(int number, String title, List<String> paragraphs) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                margin: const EdgeInsets.only(right: 12, top: 2),
                decoration: const BoxDecoration(
                  gradient: BeatFlirtColors.gradientBrand,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '$number',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  title,
                  style: _headingStyle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...paragraphs.map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  p,
                  textAlign: TextAlign.justify,
                  style: _bodyStyle,
                ),
              )),
        ],
      ),
    );
  }
}
