
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/custom_snackbar.dart';
import '../../providers/profile_provider.dart';
import 'profile_tabs/my_profile_album_tab.dart';
import 'profile_tabs/my_profile_edit_tab.dart';
import 'profile_tabs/my_profile_home_tab.dart';
import 'profile_tabs/my_profile_location_tab.dart';
import 'profile_tabs/my_profile_photos_tab.dart';
import 'profile_tabs/my_profile_video_tab.dart';

class MyProfilePage extends ConsumerStatefulWidget {
  const MyProfilePage({super.key});

  @override
  ConsumerState<MyProfilePage> createState() => _MyProfilePageState();
}

class _MyProfilePageState extends ConsumerState<MyProfilePage> {
  static const List<String> _tabLabels = [
    'Home',
    'Edit',
    'Photos',
    'Video',
    'Album',
    'Location',
  ];

  List<Widget> _tabPages() {
    return const [
      // MyProfileHomeTab(),
      ViewSingleProfileHomeTab(),  //main
      
      MyProfileEditTab(),
      MyProfilePhotosTab(),
      MyProfileVideoTab(),
      MyProfileAlbumTab(),
      MyProfileLocationTab(),
    ];
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(profileTabProvider.notifier).state = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedTabIndex = ref.watch(profileTabProvider);
    final pages = _tabPages();

    ref.listen(profileProvider, (previous, next) {
      if (next.errorMessage != null) {
        CustomSnackbar.show(
          'Error',
          next.errorMessage!,
          isError: true,
        );
      }
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF4ECF8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'My Profile',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w700,fontSize: 22),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.black,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildTopTabs(ref, selectedTabIndex),
                const SizedBox(height: 14),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Align(
                      key: ValueKey<int>(selectedTabIndex),
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                        child: pages[selectedTabIndex],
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

  Widget _buildTopTabs(WidgetRef ref, int selectedTabIndex) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Threshold: if available width >= 400, use fixed tabs; else scrollable
        final isWide = constraints.maxWidth >= 400;

        final tabBar = Container(
          margin: const EdgeInsets.fromLTRB(14, 14, 14, 0),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              colors: [Color(0xFF14001C), Color(0xFF3B004B)],
            ),
          ),
          child: isWide
              // ── Fixed layout for wide screens ──
              ? Row(
                  children: List.generate(
                    _tabLabels.length,
                    (index) => _TopTab(
                      label: _tabLabels[index],
                      selected: selectedTabIndex == index,
                      onTap: () {
                        ref.read(profileTabProvider.notifier).state = index;
                      },
                    ),
                  ),
                )
              // ── Scrollable layout for small screens ──
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: List.generate(
                      _tabLabels.length,
                      (index) => _TopTab(
                        label: _tabLabels[index],
                        selected: selectedTabIndex == index,
                        onTap: () {
                          ref.read(profileTabProvider.notifier).state = index;
                        },
                        scrollable: true, // tell the tab not to use Expanded
                      ),
                    ),
                  ),
                ),
        );

        return tabBar;
      },
    );
  }
}

class _TopTab extends StatelessWidget {
  const _TopTab({
    required this.label,
    required this.onTap,
    this.selected = false,
    this.scrollable = false, // NEW
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;
  final bool scrollable; // NEW

  @override
  Widget build(BuildContext context) {
    final child = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 30,
          // Fixed min-width for scrollable mode so text never clips
          constraints: scrollable ? const BoxConstraints(minWidth: 72) : null,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFFF2D87) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );

    // In wide mode use Expanded to fill the row evenly
    // In scrollable mode just return the widget directly
    return scrollable ? child : Expanded(child: child);
  }
}


