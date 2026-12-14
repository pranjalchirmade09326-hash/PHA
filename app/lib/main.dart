import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/auth_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'models/pha_models.dart';
import 'providers/app_providers.dart';
import 'screens/ask_pha_screen.dart';
import 'screens/care_screen.dart';
import 'screens/devices_screen.dart';
import 'screens/manager_screen.dart';
import 'screens/video_ai_screen.dart';
import 'theme/pha_theme.dart';
import 'widgets/pha_profile_modal.dart';

void main() {
  runApp(const PhaApp());
}

class PhaApp extends StatelessWidget {
  const PhaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProviderScope(child: _PhaAppView());
  }
}

class _PhaAppView extends ConsumerWidget {
  const _PhaAppView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final elderMode = ref.watch(elderModeProvider);
    final regionConfig = ref.watch(regionConfigProvider);
    final auth = ref.watch(authProvider);

    final Widget homeScreen;
    if (auth.status != AuthStatus.authenticated) {
      homeScreen = const AuthScreen();
    } else if (auth.needsOnboarding) {
      homeScreen = OnboardingScreen(
        onComplete: () =>
            ref.read(authProvider.notifier).completeOnboarding(),
      );
    } else {
      homeScreen = PhaShell(
        elderMode: elderMode,
        region: regionConfig.region,
        onToggleElder: () => ref.read(elderModeProvider.notifier).toggle(),
        onSelectRegion: (r) =>
            ref.read(regionConfigProvider.notifier).selectRegion(r),
        onCycleRegion: () =>
            ref.read(regionConfigProvider.notifier).cycleRegion(),
      );
    }

    return MaterialApp(
      title: 'PHA — Personal Health Assistant',
      debugShowCheckedModeBanner: false,
      theme: PhaTheme.build(elderMode: elderMode),
      builder: (context, child) {
        final isWide = MediaQuery.sizeOf(context).width > 540;
        return ColoredBox(
          color: isWide ? PhaColors.outerBackdrop : PhaColors.background,
          child: Center(
            child: Container(
              constraints:
                  isWide ? const BoxConstraints(maxWidth: 460) : null,
              margin: isWide
                  ? const EdgeInsets.symmetric(vertical: 14)
                  : EdgeInsets.zero,
              decoration: isWide
                  ? BoxDecoration(
                      color: PhaColors.background,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: PhaColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    )
                  : null,
              clipBehavior: isWide ? Clip.antiAlias : Clip.none,
              child: child,
            ),
          ),
        );
      },
      home: homeScreen,
    );
  }
}

class PhaShell extends ConsumerStatefulWidget {
  const PhaShell({
    super.key,
    required this.elderMode,
    required this.region,
    required this.onToggleElder,
    required this.onSelectRegion,
    required this.onCycleRegion,
  });

  final bool elderMode;
  final PhaRegion region;
  final VoidCallback onToggleElder;
  final ValueChanged<PhaRegion> onSelectRegion;
  final VoidCallback onCycleRegion;

  @override
  ConsumerState<PhaShell> createState() => _PhaShellState();
}

class _PhaShellState extends ConsumerState<PhaShell> {
  VideoSnapshotResult? _latestSnapshot;

  Future<void> _openVideoAi([int initialMode = 0]) async {
    final result = await Navigator.of(context).push<VideoSnapshotResult>(
      MaterialPageRoute<VideoSnapshotResult>(
        fullscreenDialog: true,
        builder: (_) => VideoAiScreen(initialMode: initialMode),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _latestSnapshot = result;
      });
      ref.read(shellNavigationProvider.notifier).setTab(0);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Visual assessment saved to Ask PHA chat'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final nav = ref.watch(shellNavigationProvider);
    final navNotifier = ref.read(shellNavigationProvider.notifier);
    final auth = ref.watch(authProvider);

    final pages = [
      AskPhaScreen(
        elderMode: widget.elderMode,
        region: widget.region,
        onOpenVideoAi: _openVideoAi,
        onOpenCareTab: () => navNotifier.setTab(3),
        onOpenSleepTab: navNotifier.openSleepTab,
        latestSnapshot: _latestSnapshot,
      ),
      ManagerScreen(
        initialSubTab: nav.managerSubTab,
        onOpenVideoAi: () => _openVideoAi(0),
      ),
      const DevicesScreen(),
      CareScreen(
        region: widget.region,
        onCycleRegion: widget.onCycleRegion,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Persistent App Header
            Container(
              color: PhaColors.card,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      gradient: PhaColors.brandGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.health_and_safety,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'PHA',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: PhaColors.pastelBlueBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                widget.region.code,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: PhaColors.deepBlue,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Text(
                          '● Personal Health AI · Safety Verified',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: PhaColors.emeraldText,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _openVideoAi,
                    icon: const Icon(Icons.videocam, size: 15),
                    label: const Text('Live'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: PhaColors.accentBlue,
                      backgroundColor: PhaColors.pastelBlueBg,
                      side: BorderSide.none,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => showPhaProfileModal(
                      context,
                      currentRegion: widget.region,
                      onSelectRegion: widget.onSelectRegion,
                      onOpenRecordsVault: navNotifier.openRecordsVault,
                      elderMode: widget.elderMode,
                      onToggleElder: widget.onToggleElder,
                      userName: auth.user?.fullName,
                      userEmail: auth.user?.email,
                      isGuest: auth.user?.isGuest ?? false,
                      onSignOut: () =>
                          ref.read(authProvider.notifier).signOut(),
                    ),
                    borderRadius: BorderRadius.circular(20),
                    child: const CircleAvatar(
                      radius: 18,
                      backgroundColor: PhaColors.surfaceMuted,
                      child: Icon(
                        Icons.person,
                        size: 20,
                        color: PhaColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: PhaColors.border),
            // Active Screen
            Expanded(
              child: IndexedStack(
                index: nav.tabIndex,
                children: pages,
              ),
            ),
          ],
        ),
      ),
      // 5-Item Bottom Navigation with Elevated Center Video AI FAB
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: PhaColors.card,
          border: Border(top: BorderSide(color: PhaColors.border)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: SafeArea(
          top: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.chat_bubble_outline,
                activeIcon: Icons.chat_bubble,
                label: 'Ask PHA',
                active: nav.tabIndex == 0,
                onTap: () => navNotifier.setTab(0),
              ),
              _NavItem(
                icon: Icons.monitor_heart_outlined,
                activeIcon: Icons.monitor_heart,
                label: 'Manager',
                active: nav.tabIndex == 1,
                onTap: () => navNotifier.setTab(1),
              ),
              GestureDetector(
                onTap: _openVideoAi,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: PhaColors.brandGradient,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: PhaColors.skyBlue.withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.videocam,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Video AI',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: PhaColors.skyBlue,
                      ),
                    ),
                  ],
                ),
              ),
              _NavItem(
                icon: Icons.watch_outlined,
                activeIcon: Icons.watch,
                label: 'Devices',
                active: nav.tabIndex == 2,
                onTap: () => navNotifier.setTab(2),
              ),
              _NavItem(
                icon: Icons.medical_services_outlined,
                activeIcon: Icons.medical_services,
                label: 'Care',
                active: nav.tabIndex == 3,
                onTap: () => navNotifier.setTab(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? PhaColors.accentBlue : PhaColors.textMuted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(active ? activeIcon : icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
