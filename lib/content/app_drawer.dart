
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../core/services/auth_services.dart';
import '../providers/drawer_providers.dart';
import '../screens/drawer_pages.dart';
import '../screens/login_page.dart';
import '../screens/home_screen.dart';
// import '../screens/couple_profile_screen_view.dart';
// import 'package:beatflirt/my_profile_page.dart';


// ╔═══════════════════════════════════════════╗
// ║   BEAT FLIRT  NAVIGATION  DRAWER         ║
// ║   Pixel-matched to beatflirtevent.com     ║
// ╚═══════════════════════════════════════════╝

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  // ── Design Constants (extracted from website CSS) ──
  static const Color _bgDark = Color(0xFF1D032F);
  static const Color _bgMid = Color(0xFF3D0A3C);
  static const Color _bgRose = Color(0xFF761942);
  static const Color _textPrimary = Color(0xFFFFF4FA);
  static const Color _textSecondary = Color(0xCCFFF4FA);
  static const Color _textMuted = Color(0x80FFF4FA);
  static const Color _activeOverlay = Color(0x33FFFFFF);
  static const Color _badgeBg = Color(0xFF13042B);
  static const Color _accent = Color(0xFFE91E63);
  static const Color _divider = Color(0x30FFFFFF);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isProfileExpanded = ref.watch(profileExpansionProvider);
    final headerEmail = ref.watch(drawerEmailProvider);

    return Drawer(
      width: 260,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_bgDark, _bgMid, _bgRose],
            stops: [0.0, 0.45, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ═══ LOGO HEADER ═══
              _buildLogoHeader(context, headerEmail),
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Divider(color: _divider, height: 1),
              ),
              const SizedBox(height: 8),

              // ═══ SCROLLABLE MENU ═══
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    // ── Profile (Expandable) ──
                    _buildExpandableProfile(context, ref, isProfileExpanded),

                    const SizedBox(height: 8),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Divider(color: _divider, height: 1),
                    ),
                    const SizedBox(height: 8),

                    // ── Primary Menu Items ──
                    _buildPillItem(
                      context,
                      icon: FontAwesomeIcons.solidBell,
                      title: 'BeatFlirt Notification',
                      onTap: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        Navigator.pop(context); // Close drawer
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const HomePage()),
                          (route) => false,
                        );
                      },
                    ),
                    _buildPillItem(
                      context,
                      icon: FontAwesomeIcons.crown,
                      title: 'Celebrity Panel',
                      onTap: () =>
                          _openDrawerPage(context, const CelebrityPanelPage()),
                    ),
                    _buildPillItem(
                      context,
                      icon: FontAwesomeIcons.userPlus,
                      title: 'New Members',
                      onTap: () =>
                          // _openDrawerPage(context, const NewMembersPage()),
                      _openDrawerPage(context, const NewMembersScreen()),   //main
                      
                    ),
                    _buildPillItem(
                      context,
                      icon: FontAwesomeIcons.champagneGlasses,
                      // title: 'Events & Party',
                      title: 'Parties & Events',
                      onTap: () =>
                          // _openDrawerPage(context, const EventsPartyPage()),
                      // _openDrawerPage(context, const EventsPage()),   //main
                      _openDrawerPage(context, const EventsListScreen()),
                                         
                       
                    ),
                    _buildPillItem(
                      context,
                      icon: FontAwesomeIcons.bolt,
                      title: 'Speed Date',
                      onTap: () =>
                          _openDrawerPage(context, const SpeedDatePage()),
                    ),
                    _buildPillItem(
                      context,
                      icon: FontAwesomeIcons.comments,
                      title: 'Live Chatroom',
                      onTap: () =>
                          _openDrawerPage(context, const LiveChatroomPage()),
                    ),

                    const SizedBox(height: 12),

                    // ── Section Label ──
                    const Padding(
                      padding: EdgeInsets.only(left: 20, bottom: 6),
                      child: Text(
                        'ACCOUNT',
                        style: TextStyle(
                          color: _textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2.2,
                        ),
                      ),
                    ),

                    _buildPillItem(
                      context,
                      icon: FontAwesomeIcons.userShield,
                      title: 'Privacy',
                      onTap: () =>
                          // _openDrawerPage(context, const PrivacyPage()),
                          _openDrawerPage(context, const PrivacySettingsPage()),
                    ),
                    _buildPillItem(
                      context,
                      icon: FontAwesomeIcons.rocket,
                      title: 'Upgrade',
                      onTap: () =>
                          _openDrawerPage(context, const UpgradePage()),
                    ),
                    _buildPillItem(
                      context,
                      icon: FontAwesomeIcons.rightFromBracket,
                      title: 'Logout',
                      isDestructive: true,
                      onTap: () => _logout(context),
                    ),

                    const SizedBox(height: 16),
                  ],
                ),
              ),

              // ═══ FOOTER DIVIDER ═══
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24),
                child: Divider(color: _divider, height: 1),
              ),

              // ═══ PROFILE FOOTER ═══
              _buildProfileFooter(context, headerEmail),
            ],
          ),
        ),
      ),
    );
  }

  // ──────────────────────────────────────────
  //  LOGO + BRAND HEADER
  // ──────────────────────────────────────────
  Widget _buildLogoHeader(BuildContext context, String email) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Logo box (matches website .logo-white)
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_bgDark, _bgRose, _bgDark],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0x40FFFFFF),
                    width: 1.5,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: Image.asset(
                    'assets/logo/logo.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.favorite_rounded,
                      color: _textPrimary,
                      size: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'BEAT FLIRT',
                style: TextStyle(
                  color: _textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            // email.isNotEmpty ? email : 'Events, Nightlife & Dating',
            'Events, Nightlife & Dating',
            style: const TextStyle(
              color: _textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w300,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────
  //  EXPANDABLE PROFILE SECTION
  // ──────────────────────────────────────────
  Widget _buildExpandableProfile(
    BuildContext context,
    WidgetRef ref,
    bool isExpanded,
  ) {
    return Column(
      children: [
        // Profile toggle pill
        _PillTile(
          icon: FontAwesomeIcons.solidUser,
          label: 'Profile',
          trailing: AnimatedRotation(
            turns: isExpanded ? 0.5 : 0,
            duration: const Duration(milliseconds: 300),
            child: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: _textSecondary,
              size: 22,
            ),
          ),
          onTap: () {
            ref.read(profileExpansionProvider.notifier).state = !isExpanded;
          },
        ),

        // Expanded sub-items
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Column(
              children: [
                _buildSubPill(
                  context,
                  icon: FontAwesomeIcons.idBadge,
                  title: 'My Profile',
                  onTap: () =>
                      _openDrawerPage(context, const MyProfilePage()),  // main
                    //  _openDrawerPage(
                    //   context,
                    //   BeatProfileRouter(),),
                      
                      // _openDrawerPage(context, const MyProfileScreen()),
                ),
                _buildSubPill(
                  context,
                  icon: FontAwesomeIcons.userGear,
                  title: 'Account',
                  onTap: () =>
                      _openDrawerPage(context, const AccountPage()),
                ),
                _buildSubPill(
                  context,
                  icon: FontAwesomeIcons.signal,
                  title: 'Online',
                  onTap: () =>
                      _openDrawerPage(context, const OnlinePage()),
                ),
                _buildSubPill(
                  context,
                  icon: FontAwesomeIcons.userGroup,
                  title: 'Friends',
                  onTap: () =>
                      _openDrawerPage(context, const FriendsPage()),
                ),
                _buildSubPill(
                  context,
                  icon: FontAwesomeIcons.userClock,
                  title: 'Friend Request',
                  // onTap: () =>
                  //     // _openDrawerPage(context, const FriendRequestPage()),
                  //     _openDrawerPage(context, FriendRequestPage()),

                  // onTap: () async {
                  //   final token = await AuthService.getToken();
                  //   if (context.mounted) {
                  //     _openDrawerPage(context, FriendRequestPage(bearerToken: token ?? ''));
                  //   }
                  // },

                  onTap: () =>
                      _openDrawerPage(context, const FriendRequestsPage()),
                ),
                _buildSubPill(
                  context,
                  icon: FontAwesomeIcons.user,
                  title: 'New Member',
                  onTap: () =>
                      // _openDrawerPage(context, const NewMemberPage()),
                      _openDrawerPage(context, const NewMembersScreen()),
                ),
                _buildSubPill(
                  context,
                  icon: FontAwesomeIcons.solidCircleCheck,
                  title: 'Validation',
                  onTap: () =>
                      _openDrawerPage(context, const ValidationPage()),
                ),
                _buildSubPill(
                  context,
                  icon: FontAwesomeIcons.clipboardCheck,
                  title: 'Validation Request',
                  onTap: () =>
                      _openDrawerPage(context, const ValidationRequestPage()),
                ),
                _buildSubPill(
                  context,
                  icon: FontAwesomeIcons.eye,
                  title: 'Viewed Me',
                  onTap: () =>
                      _openDrawerPage(context, ViewedMePage()),
                ),
                _buildSubPill(
                  context,
                  icon: FontAwesomeIcons.solidHeart,
                  title: 'Likes',
                  onTap: () =>
                      _openDrawerPage(context, const LikesPage()),
                ),
                _buildSubPill(
                  context,
                  icon: FontAwesomeIcons.userSlash,
                  title: 'Blocklist',
                  onTap: () =>
                      _openDrawerPage(context, const BlocklistPage()),
                ),
                _buildSubPill(
                  context,
                  icon: FontAwesomeIcons.solidStar,
                  title: 'Favorite',
                  onTap: () =>
                      _openDrawerPage(context, const FavoritePage()),
                ),
                _buildSubPill(
                  context,
                  icon: FontAwesomeIcons.solidNoteSticky,
                  title: 'Notes',
                  onTap: () =>
                      _openDrawerPage(context, const NotesPage()),
                ),
              ],
            ),
          ),
          crossFadeState:
              isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 300),
        ),
      ],
    );
  }

  // ──────────────────────────────────────────
  //  PILL-SHAPED MENU ITEM (Primary)
  // ──────────────────────────────────────────
  Widget _buildPillItem(
    BuildContext context, {
    required FaIconData icon,
    required String title,
    bool isDestructive = false,
    required VoidCallback onTap,
  }) {
    return _PillTile(
      icon: icon,
      label: title,
      isDestructive: isDestructive,
      onTap: onTap,
    );
  }

  // ──────────────────────────────────────────
  //  PILL-SHAPED SUB-MENU ITEM (Indented)
  // ──────────────────────────────────────────
  Widget _buildSubPill(
    BuildContext context, {
    required FaIconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return _PillTile(
      icon: icon,
      label: title,
      isSubItem: true,
      onTap: onTap,
    );
  }

  // ──────────────────────────────────────────
  //  PROFILE FOOTER
  // ──────────────────────────────────────────
  Widget _buildProfileFooter(BuildContext context, String email) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: GestureDetector(
        // onTap: () => _openDrawerPage(context, const MyProfilePage()),
        onTap: () => _openDrawerPage(context, const MyProfilePage()),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            color: _activeOverlay.withValues(alpha: 0.3),
          ),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 20,
                backgroundColor: _accent,
                child: const Icon(Icons.person, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),

              // Name + email
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'My Account',
                      style: TextStyle(
                        color: _textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      // email.isNotEmpty ? email : 'View Profile',
                      'View Profile',
                      style: const TextStyle(
                        color: _textSecondary,
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Arrow
              const Icon(
                Icons.chevron_right_rounded,
                color: _textSecondary,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════
  //  NAVIGATION HELPERS
  // ════════════════════════════════════════

  void _openDrawerPage(BuildContext context, Widget page) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.black),
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              Navigator.pop(dialogContext);
              await AuthService.logout();
              navigator.pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const LoginPage()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

// ╔═══════════════════════════════════════════╗
// ║   REUSABLE PILL TILE  (menu item)        ║
// ╚═══════════════════════════════════════════╝

class _PillTile extends StatelessWidget {
  final FaIconData? icon;
  final String label;
  final Widget? trailing;
  final bool isSubItem;
  final bool isDestructive;
  final VoidCallback onTap;

  const _PillTile({
    required this.icon,
    required this.label,
    this.trailing,
    this.isSubItem = false,
    this.isDestructive = false,
    required this.onTap,
  });

  // Reuse parent constants
  static const Color _textPrimary = Color(0xFFFFF4FA);
  static const Color _textSecondary = Color(0xCCFFF4FA);
  static const Color _activeOverlay = Color(0x33FFFFFF);
  static const Color _accent = Color(0xFFE91E63);

  @override
  Widget build(BuildContext context) {
    final textColor = isDestructive ? _accent : _textSecondary;
    final iconColor = isDestructive ? _accent : _textSecondary;

    return Padding(
      padding: EdgeInsets.only(
        bottom: 4,
        left: isSubItem ? 12 : 0,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(25),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: EdgeInsets.symmetric(
              horizontal: isSubItem ? 12 : 16,
              vertical: isSubItem ? 10 : 13,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(25),
              color: Colors.transparent,
            ),
            child: Row(
              children: [
                // Icon
                FaIcon(
                  icon,
                  color: iconColor,
                  size: isSubItem ? 16 : 18,
                ),
                const SizedBox(width: 12),

                // Label
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: textColor,
                      fontSize: isSubItem ? 13 : 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),

                // Trailing widget (e.g. expand arrow)
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}