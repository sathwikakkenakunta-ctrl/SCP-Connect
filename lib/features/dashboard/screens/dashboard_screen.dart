import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/profile.dart';
import '../../../providers/role_provider.dart';
import '../../../core/services/update_checker.dart';
import '../../../core/widgets/update_dialog.dart';
import '../../admin/screens/admin_workspace_screen.dart';
import '../../auth/screens/login_screen.dart';
import '../../auth/services/auth_service.dart';
import '../../analytics/analytics_screen.dart';
import '../../assignments/screens/student_assignments_screen.dart';
import '../../notices/models/notice.dart';
import '../../notices/services/notice_service.dart';
import '../../notices/screens/notices_screen.dart';
import '../../profile/profile_screen.dart';
import '../../settings/screens/settings_screen.dart';
import '../../timetable/screens/academic_timetable_screen.dart';
import 'ai_assistant_screen.dart';
import 'attendance_portal_screen.dart';
import 'curriculum_screen.dart';
import 'feature_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with UpdateCheckerMixin {
  late final AuthService _authService;
  late final Future<Profile> _profileFuture;

  @override
  void initState() {
    super.initState();
    _authService = AuthService();
    _profileFuture = RoleProvider(_authService).getCurrentProfile();

    debugPrint('=== Dashboard initState ===');
    debugPrint('UpdateChecker instance: ${UpdateChecker.instance}');

    // Check for updates immediately after dashboard loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForUpdatesAndShowDialog();
    });
  }

  /// Check for updates and show dialog immediately if available
  Future<void> _checkForUpdatesAndShowDialog() async {
    if (!mounted) return;

    debugPrint('=== Dashboard: Checking for updates ===');
    final updateInfo = UpdateChecker.instance.lastUpdateInfo;
    debugPrint('Dashboard: UpdateInfo is null: ${updateInfo == null}');
    debugPrint('Dashboard: UpdateInfo hasUpdate: ${updateInfo?.hasUpdate}');
    debugPrint(
      'Dashboard: UpdateInfo currentVersion: ${updateInfo?.currentVersion}',
    );
    debugPrint(
      'Dashboard: UpdateInfo latestVersion: ${updateInfo?.latestVersion}',
    );

    if (updateInfo?.hasUpdate == true) {
      debugPrint('Dashboard: Update found, showing dialog immediately');
      if (!context.mounted) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;

        debugPrint('Dashboard: Showing update dialog');
        showUpdateDialog(context, updateInfo: updateInfo!).then((_) {
          debugPrint('Dashboard: Dialog opened successfully');
        });
      });
    } else {
      debugPrint('Dashboard: No update available, checking now...');
      await checkForUpdates();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      drawer: const _DashboardDrawer(),
      drawerEnableOpenDragGesture: true,
      appBar: AppBar(
        toolbarHeight: 0,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        children: [
          const _DashboardBackground(),
          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              cacheExtent: 420,
              slivers: [
                SliverToBoxAdapter(
                  child: RepaintBoundary(
                    child: FutureBuilder<Profile>(
                      future: _profileFuture,
                      builder: (context, snapshot) {
                        final profile = snapshot.data;

                        return _DashboardHeader(
                          greeting: "Good ${_getGreeting()}!",
                          date: _getCurrentDate(),
                          name: _displayName(profile),
                          contextLabel: _studentContext(profile),
                        );
                      },
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _dashboardCards[index],
                      childCount: _dashboardCards.length,
                      addAutomaticKeepAlives: false,
                      addSemanticIndexes: true,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220,
                          crossAxisSpacing: 18,
                          mainAxisSpacing: 18,
                          childAspectRatio: 0.86,
                        ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
                SliverToBoxAdapter(child: _DashboardNoticesSection()),
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _displayName(Profile? profile) {
    final savedName = profile?.name.trim();
    if (savedName != null && savedName.isNotEmpty) {
      return savedName;
    }

    final email = profile?.email.trim();
    if (email != null && email.isNotEmpty) {
      return email.split('@').first;
    }

    return 'Student';
  }

  static String _displayEmail(Profile? profile) {
    final email = profile?.email.trim();
    return email?.isNotEmpty == true ? email! : 'No email available';
  }

  static String _initials(Profile? profile) {
    final name = _displayName(profile);
    final parts = name
        .split(RegExp(r'\s+'))
        .where((part) => part.trim().isNotEmpty)
        .toList();

    if (parts.isEmpty) {
      return 'S';
    }

    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }

  static String _studentContext(Profile? profile) {
    final pieces = <String>[];
    final pin = profile?.pin?.trim();
    final branch = profile?.branch?.trim();
    final year = profile?.year?.trim();

    if (pin != null && pin.isNotEmpty) {
      pieces.add('PIN $pin');
    }
    if (branch != null && branch.isNotEmpty) {
      pieces.add(branch);
    }
    if (year != null && year.isNotEmpty) {
      pieces.add('Year $year');
    }

    return pieces.isEmpty ? 'SCP Connect' : pieces.join('  |  ');
  }

  static const List<Widget> _dashboardCards = [
    _ModernFeatureCard(
      title: "Attendance",
      subtitle: "Daily records",
      icon: Icons.check_circle_outline_rounded,
      gradientColors: [Color(0xFF6EE7B7), Color(0xFF14B8A6)],
      accentColor: Color(0xFF047857),
      glowColor: Color(0xFF10B981),
      entryDelay: Duration(milliseconds: 60),
      destination: AttendancePortalScreen(),
    ),
    _ModernFeatureCard(
      title: "Timetable",
      subtitle: "Class schedule",
      icon: Icons.calendar_month_rounded,
      gradientColors: [Color(0xFF93C5FD), Color(0xFF6366F1)],
      accentColor: Color(0xFF3730A3),
      glowColor: Color(0xFF3B82F6),
      entryDelay: Duration(milliseconds: 110),
      destination: AcademicTimetableScreen(),
    ),
    _ModernFeatureCard(
      title: "Assignments",
      subtitle: "Pending work",
      icon: Icons.assignment_turned_in_outlined,
      gradientColors: [Color(0xFFFDE68A), Color(0xFFF59E0B)],
      accentColor: Color(0xFF92400E),
      glowColor: Color(0xFFF59E0B),
      entryDelay: Duration(milliseconds: 160),
      destination: StudentAssignmentsScreen(),
    ),
    _ModernFeatureCard(
      title: "AI Assistant",
      subtitle: "Study helper",
      icon: Icons.auto_awesome_rounded,
      gradientColors: [Color(0xFFA78BFA), Color(0xFF7C3AED)],
      accentColor: Color(0xFF4C1D95),
      glowColor: Color(0xFF8B5CF6),
      entryDelay: Duration(milliseconds: 210),
      destination: AIAssistantScreen(),
    ),
    _ModernFeatureCard(
      title: "Curriculum",
      subtitle: "Syllabus plan",
      icon: Icons.menu_book_rounded,
      gradientColors: [Color(0xFFF9A8D4), Color(0xFFEC4899)],
      accentColor: Color(0xFF831843),
      glowColor: Color(0xFFEC4899),
      entryDelay: Duration(milliseconds: 260),
      destination: CurriculumScreen(),
    ),
    _ModernFeatureCard(
      title: "Notices",
      subtitle: "Latest updates",
      icon: Icons.campaign_rounded,
      gradientColors: [Color(0xFFFFB4A2), Color(0xFFEF4444)],
      accentColor: Color(0xFF7F1D1D),
      glowColor: Color(0xFFEF4444),
      entryDelay: Duration(milliseconds: 310),
      destination: NoticesScreen(),
    ),
  ];

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return "Morning";
    if (hour < 17) return "Afternoon";
    return "Evening";
  }

  String _getCurrentDate() {
    final now = DateTime.now();
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return "${days[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}, ${now.year}";
  }
}

class _DashboardBackground extends StatelessWidget {
  const _DashboardBackground();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [
                    Color(0xFF0F172A),
                    Color(0xFF111827),
                    Color(0xFF0B1120),
                  ]
                : const [
                    Color(0xFFEFF8FF),
                    Color(0xFFF8FBFF),
                    Color(0xFFF1F5F9),
                  ],
          ),
        ),
        child: CustomPaint(painter: _DashboardBackgroundPainter(isDark)),
      ),
    );
  }
}

class _DashboardBackgroundPainter extends CustomPainter {
  final bool isDark;

  const _DashboardBackgroundPainter(this.isDark);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF0F172A)).withValues(
        alpha: isDark ? 0.035 : 0.025,
      )
      ..strokeWidth = 1;

    for (double y = 92; y < size.height; y += 44) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 22), paint);
    }

    final headerPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [Color(0xFF1E3A8A), Color(0xFF115E59)]
            : const [Color(0xFFC7D2FE), Color(0xFFA7F3D0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, 230));

    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, 188)
        ..quadraticBezierTo(size.width * 0.52, 238, 0, 194)
        ..close(),
      headerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _DashboardBackgroundPainter oldDelegate) {
    return oldDelegate.isDark != isDark;
  }
}

class _DashboardHeader extends StatelessWidget {
  final String greeting;
  final String date;
  final String name;
  final String contextLabel;

  const _DashboardHeader({
    required this.greeting,
    required this.date,
    required this.name,
    required this.contextLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF172033);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.38),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.55),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Builder(
                  builder: (context) {
                    return IconButton.filledTonal(
                      tooltip: "Menu",
                      icon: const Icon(Icons.menu_rounded, size: 26),
                      onPressed: () => Scaffold.of(context).openDrawer(),
                    );
                  },
                ),
                const SizedBox(height: 20),
                Text(
                  greeting,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor.withValues(alpha: 0.78),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _HeaderChip(icon: Icons.today_outlined, label: date),
                    _HeaderChip(
                      icon: Icons.badge_outlined,
                      label: contextLabel,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeaderChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final maxChipWidth = MediaQuery.sizeOf(context).width - 64;

    return Container(
      constraints: BoxConstraints(maxWidth: maxChipWidth),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: const Color(0xFF2563EB)),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF263647),
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModernFeatureCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;
  final Color accentColor;
  final Color glowColor;
  final Duration entryDelay;
  final Widget destination;

  const _ModernFeatureCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradientColors,
    required this.accentColor,
    required this.glowColor,
    required this.entryDelay,
    required this.destination,
  });

  @override
  State<_ModernFeatureCard> createState() => _ModernFeatureCardState();
}

class _ModernFeatureCardState extends State<_ModernFeatureCard>
    with TickerProviderStateMixin {
  late final AnimationController _entryController;
  late final AnimationController _pressController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _pressScaleAnimation;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      duration: const Duration(milliseconds: 520),
      vsync: this,
    );
    _pressController = AnimationController(
      duration: const Duration(milliseconds: 180),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(
          CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic),
        );
    _pressScaleAnimation = Tween<double>(begin: 1.0, end: 0.965).animate(
      CurvedAnimation(parent: _pressController, curve: Curves.easeInOut),
    );

    Future.delayed(widget.entryDelay, () {
      if (mounted) {
        _entryController.forward();
      }
    });
  }

  @override
  void dispose() {
    _entryController.dispose();
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: GestureDetector(
          onTapDown: (_) => _pressController.forward(),
          onTapUp: (_) {
            _pressController.reverse();
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => widget.destination),
            );
          },
          onTapCancel: () => _pressController.reverse(),
          child: ScaleTransition(
            scale: _pressScaleAnimation,
            child: RepaintBoundary(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: widget.glowColor.withValues(alpha: 0.24),
                      blurRadius: 26,
                      offset: const Offset(0, 16),
                    ),
                    BoxShadow(
                      color: widget.accentColor.withValues(alpha: 0.14),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: widget.gradientColors,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.36),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: -26,
                        bottom: -22,
                        child: Icon(
                          widget.icon,
                          size: 130,
                          color: Colors.white.withValues(alpha: 0.13),
                        ),
                      ),
                      Positioned(
                        left: -24,
                        top: -18,
                        child: Container(
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.20),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.82),
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: [
                                  BoxShadow(
                                    color: widget.accentColor.withValues(
                                      alpha: 0.20,
                                    ),
                                    blurRadius: 16,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Icon(
                                widget.icon,
                                color: widget.accentColor,
                                size: 31,
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    height: 1.05,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  widget.subtitle,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.82),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardDrawer extends StatefulWidget {
  const _DashboardDrawer();

  @override
  State<_DashboardDrawer> createState() => _DashboardDrawerState();
}

class _DashboardDrawerState extends State<_DashboardDrawer> {
  final AuthService _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF0F172A), Color(0xFF111827)]
                : const [Color(0xFFF8FBFF), Color(0xFFEFF8FF)],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 22),
            children: [
              const _DrawerProfileHeader(),
              const SizedBox(height: 16),
              FutureBuilder<RoleAccess>(
                future: RoleProvider(_authService).getCurrentAccess(),
                builder: (context, snapshot) {
                  if (snapshot.data?.canUseAdminWorkspace != true) {
                    return const SizedBox.shrink();
                  }

                  return _DrawerTile(
                    icon: Icons.admin_panel_settings_outlined,
                    label: "Admin Workspace",
                    onTap: () => _open(context, const AdminWorkspaceScreen()),
                  );
                },
              ),
              _DrawerTile(
                icon: Icons.account_balance_outlined,
                label: "College Details",
                onTap: () => _open(
                  context,
                  const FeatureDetailScreen(
                    title: "College Details",
                    icon: Icons.account_balance_outlined,
                    showCollegeDetails: true,
                  ),
                ),
              ),
              _DrawerTile(
                icon: Icons.analytics_outlined,
                label: "Analytics",
                onTap: () => _open(context, const AnalyticsScreen()),
              ),
              _DrawerTile(
                icon: Icons.person_outline,
                label: "Profile",
                onTap: () => _open(context, const ProfileScreen()),
              ),
              _DrawerTile(
                icon: Icons.folder_outlined,
                label: "Files",
                onTap: () =>
                    _openPlaceholder(context, "Files", Icons.folder_outlined),
              ),
              _DrawerTile(
                icon: Icons.bookmark_border,
                label: "Bookmarks",
                onTap: () => _openPlaceholder(
                  context,
                  "Bookmarks",
                  Icons.bookmark_border,
                ),
              ),
              _DrawerTile(
                icon: Icons.settings_outlined,
                label: "Settings",
                onTap: () => _open(context, const SettingsScreen()),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Divider(height: 1),
              ),
              _DrawerTile(
                icon: Icons.help_outline,
                label: "Help",
                onTap: () =>
                    _openPlaceholder(context, "Help", Icons.help_outline),
              ),
              _DrawerTile(
                icon: Icons.logout,
                label: "Log Out",
                isDestructive: true,
                onTap: () async {
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  navigator.pop();

                  try {
                    await _authService.signOut();
                  } catch (error) {
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('Logout failed: ${error.toString()}'),
                      ),
                    );
                    return;
                  }

                  if (!mounted) return;
                  navigator.pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(),
                    ),
                    (route) => false,
                  );
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 22, 0, 0),
                child: Text(
                  "v. 1.0.0",
                  style: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _openPlaceholder(BuildContext context, String title, IconData icon) {
    _open(context, FeatureDetailScreen(title: title, icon: icon));
  }
}

class _DrawerProfileHeader extends StatefulWidget {
  const _DrawerProfileHeader();

  @override
  State<_DrawerProfileHeader> createState() => _DrawerProfileHeaderState();
}

class _DrawerProfileHeaderState extends State<_DrawerProfileHeader> {
  late final Future<Profile> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = RoleProvider(AuthService()).getCurrentProfile();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return FutureBuilder<Profile>(
      future: _profileFuture,
      builder: (context, snapshot) {
        final profile = snapshot.data;

        return ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(
                  alpha: isDark ? 0.58 : 0.72,
                ),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.64),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF3B82F6).withValues(alpha: 0.10),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF93C5FD), Color(0xFF7C3AED)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFF7C3AED,
                          ).withValues(alpha: 0.20),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _DashboardScreenState._initials(profile),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _DashboardScreenState._displayName(profile),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.colorScheme.onSurface,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _DashboardScreenState._displayEmail(profile),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DashboardNoticesSection extends StatefulWidget {
  const _DashboardNoticesSection();

  @override
  State<_DashboardNoticesSection> createState() =>
      _DashboardNoticesSectionState();
}

class _DashboardNoticesSectionState extends State<_DashboardNoticesSection> {
  late final Future<List<Notice>> _noticesFuture;

  @override
  void initState() {
    super.initState();
    _noticesFuture = _loadNotices();
  }

  Future<List<Notice>> _loadNotices() async {
    final authService = AuthService();
    final access = await RoleProvider(authService).getCurrentAccess();
    return await NoticeService().fetchForProfile(access);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.48),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3B82F6).withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: isDark ? 0.06 : 0.42),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFB4A2), Color(0xFFEF4444)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFFEF4444,
                              ).withValues(alpha: 0.20),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.campaign_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Latest Notices',
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF172033),
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'Recent updates and announcements',
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.7)
                                    : const Color(
                                        0xFF172033,
                                      ).withValues(alpha: 0.7),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NoticesScreen(),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF172033),
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                FutureBuilder<List<Notice>>(
                  future: _noticesFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: theme.colorScheme.error,
                                size: 32,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Failed to load notices',
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final notices = snapshot.data ?? [];
                    if (notices.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.campaign_outlined,
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.4)
                                    : const Color(
                                        0xFF172033,
                                      ).withValues(alpha: 0.4),
                                size: 32,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'No notices yet',
                                style: TextStyle(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.6)
                                      : const Color(
                                          0xFF172033,
                                        ).withValues(alpha: 0.6),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final displayNotices = notices.take(3).toList();
                    return Column(
                      children: [
                        ...displayNotices.map(
                          (notice) => _DashboardNoticeCard(notice: notice),
                        ),
                        if (notices.length > 3)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                            child: GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const NoticesScreen(),
                                  ),
                                );
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'View all ${notices.length} notices',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF172033),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardNoticeCard extends StatelessWidget {
  const _DashboardNoticeCard({required this.notice});

  final Notice notice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.25),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.15 : 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  notice.title,
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF172033),
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  notice.targetDisplay,
                  style: TextStyle(
                    color: const Color(0xFFEF4444),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            notice.description,
            style: TextStyle(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.75)
                  : const Color(0xFF172033).withValues(alpha: 0.75),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Text(
            DateFormat('MMM d, yyyy').format(notice.createdAt),
            style: TextStyle(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.5)
                  : const Color(0xFF172033).withValues(alpha: 0.5),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  const _DrawerTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = isDestructive
        ? theme.colorScheme.error
        : theme.colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        tileColor: theme.colorScheme.surface.withValues(alpha: 0.40),
        dense: true,
        minLeadingWidth: 34,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: foreground.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: foreground, size: 20),
        ),
        title: Text(
          label,
          style: TextStyle(
            color: foreground,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: foreground.withValues(alpha: 0.42),
          size: 20,
        ),
        onTap: onTap,
      ),
    );
  }
}
