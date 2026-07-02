import 'package:flutter/material.dart';

/// ---------------------------------------------------------------------
/// BeatFlirt brand design tokens (colors, gradients, radii) extracted
/// from the live site's stylesheet (styles.css :root variables) and the
/// dark "Privacy Policy" modal header seen on the signup page.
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

  // The dark plum/maroon header bar used on the in-app "Privacy Policy"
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

/// Privacy Policy screen, styled to match BeatFlirt's UI.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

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
  /// "Privacy Policy BeatFlirt" modal header.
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
              'Privacy Policy — BeatFlirt',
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

  /// White rounded content card holding the scrollable Privacy Policy body,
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
                    'PRIVACY POLICY',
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
                      'DATA PROTECTION COMPLIANCE',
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
                    'BeatFlirt is committed to protecting your privacy and ensuring the security of your personal information. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you use our mobile application. Please read this policy carefully. By using the App, you consent to the practices described in this Privacy Policy.',
                    style: _boldStyle,
                    textAlign: TextAlign.justify,
                  ),
                ),

                // ----- Sections -----
                _buildSection(1, 'Information We Collect', [
                  'We collect information to provide better services to our users. The types of information we collect include:',
                  'a) Information You Provide:',
                  '• Personal identification information: name, email address, phone number, date of birth, gender.',
                  '• Professional information: professional category (DJ, influencer, event manager, promoter, model, etc.), portfolio, experience, social media profiles.',
                  '• Account credentials: username and encrypted password.',
                  '• Profile content: photos, videos, bios, and other content you upload to your profile.',
                  '• Communications: messages you send to other users through the App.',
                  '• Payment information: billing details for premium features or subscriptions (processed by third-party payment providers; we do not store full card details).',
                  'b) Information Collected Automatically:',
                  '• Device information: device type, operating system, unique device identifiers, and mobile network information.',
                  '• Log data: IP address, browser type, pages viewed, access times, referring URLs, and App usage patterns.',
                  '• Location data: approximate location based on IP address and, with your permission, precise GPS location to enable location-based features.',
                  '• Cookies and similar technologies: to enhance your experience and analyze App usage.',
                  'c) Information from Third Parties:',
                  '• Social media account information if you choose to link or sign in through social media accounts.',
                  '• Information from our partners and service providers to verify your identity or enhance your profile.',
                ]),

                _buildSection(2, 'How We Use Your Information', [
                  'We use the information we collect for the following purposes:',
                  '• To create, maintain, and personalize your account and profile.',
                  '• To facilitate professional networking, collaboration, and connections between users.',
                  '• To enable event discovery, promotion, and management features.',
                  '• To communicate with you regarding your account, updates, security alerts, and customer support.',
                  '• To send you promotional communications and newsletters (you may opt out at any time).',
                  '• To analyze usage patterns and improve our App\'s features, performance, and user experience.',
                  '• To detect, prevent, and address fraud, security breaches, and other illegal activities.',
                  '• To comply with legal obligations and enforce our Terms and Conditions.',
                  '• To provide customized content and targeted advertising within the App.',
                ]),

                _buildSection(3, 'How We Share Your Information', [
                  'We do not sell your personal information. We may share your information in the following circumstances:',
                  'a) With Other Users:',
                  '• Your profile information (name, professional category, portfolio, photos) is visible to other users to facilitate professional networking and collaboration.',
                  '• Messages you send are shared with the intended recipients.',
                  'b) With Service Providers:',
                  '• We share information with trusted third-party service providers who assist us in operating the App, including hosting, analytics, payment processing, and communication services.',
                  '• These providers are contractually obligated to use your information only as directed by us and in compliance with applicable privacy laws.',
                  'c) For Legal and Safety Reasons:',
                  '• We may disclose your information if required by law, regulation, or legal process.',
                  '• To protect the rights, property, or safety of BeatFlirt, our users, or the public.',
                  '• To investigate or prevent suspected fraud, security breaches, or violations of our Terms.',
                  'd) Business Transfers:',
                  '• In connection with a merger, acquisition, reorganization, or sale of assets, your information may be transferred to the acquiring entity, subject to continued compliance with this Privacy Policy.',
                ]),

                _buildSection(4, 'Data Security', [
                  'We implement industry-standard security measures to protect your personal information, including:',
                  '• Encryption of data in transit (SSL/TLS) and at rest.',
                  '• Regular security assessments and audits.',
                  '• Access controls limiting employee access to personal information on a need-to-know basis.',
                  '• Secure authentication and session management.',
                  'While we strive to protect your information, no method of transmission or storage is 100% secure. We cannot guarantee absolute security.',
                ]),

                _buildSection(5, 'Data Retention', [
                  'We retain your personal information for as long as your account is active or as needed to provide you services.',
                  'If you delete your account, we will delete or anonymize your personal information within 30 days, except where retention is required by law or for legitimate business purposes (e.g., resolving disputes, enforcing agreements).',
                  'We may retain aggregated, de-identified data indefinitely for analytical purposes.',
                ]),

                _buildSection(6, 'Your Rights and Choices', [
                  'Depending on your jurisdiction, you may have the following rights:',
                  '• Access: You can request a copy of the personal information we hold about you.',
                  '• Correction: You can update or correct your personal information through the App\'s settings.',
                  '• Deletion: You can request deletion of your account and associated data.',
                  '• Data Portability: You can request your data in a structured, commonly used format.',
                  '• Objection: You can object to certain processing activities, including direct marketing.',
                  '• Restriction: You can request restriction of processing in certain circumstances.',
                  'To exercise any of these rights, contact us at support@beatflirtevent.com.',
                ]),

                _buildSection(7, 'Push Notifications', [
                  'With your consent, we may send push notifications to your device to inform you of new connections, messages, event updates, and promotional offers.',
                  'You can manage or disable push notifications at any time through your device settings or within the App.',
                ]),

                _buildSection(8, 'Third-Party Links and Services', [
                  'The App may contain links to third-party websites, services, or applications. We are not responsible for the privacy practices or content of these third-party services.',
                  'We encourage you to review the privacy policies of any third-party services you access through the App.',
                ]),

                _buildSection(9, 'Children\'s Privacy', [
                  'BeatFlirt is not intended for use by individuals under the age of 18. We do not knowingly collect personal information from children under 18.',
                  'If we become aware that we have collected personal information from a child under 18, we will take steps to delete such information promptly.',
                  'If you believe a child under 18 has provided us with personal information, please contact us immediately.',
                ]),

                _buildSection(10, 'International Data Transfers', [
                  'Your information may be transferred to and processed in countries other than your country of residence.',
                  'We ensure that appropriate safeguards are in place, including Standard Contractual Clauses approved by relevant authorities, to protect your data during international transfers.',
                ]),

                _buildSection(11, 'Compliance with Indian Data Protection Laws', [
                  'We comply with the Digital Personal Data Protection Act, 2023 (DPDP Act) and other applicable Indian data protection laws.',
                  'We act as the data fiduciary and are responsible for determining the purposes and means of processing your personal data.',
                  'We have appointed a Data Protection Officer who can be reached at dpo@beatflirtevent.com.',
                ]),

                _buildSection(12, 'Changes to This Privacy Policy', [
                  'We may update this Privacy Policy from time to time. We will notify you of significant changes by posting the updated policy within the App and, where appropriate, sending you a notification or email.',
                  'Your continued use of the App after changes are posted constitutes your acceptance of the revised Privacy Policy.',
                  'We encourage you to review this Privacy Policy periodically.',
                ]),

                _buildSection(13, 'Contact Us', [
                  'If you have any questions, concerns, or requests regarding this Privacy Policy or our data practices, please contact us:',
                  '• Email: support@beatflirtevent.com',
                  '• Data Protection Officer: dpo@beatflirtevent.com',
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
                    'read, understood, and agree to be bound by this Privacy Policy.',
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
                          'Close',
                          style: TextStyle(
                            fontFamily: _fontFamily,
                            fontWeight: FontWeight.w600,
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
