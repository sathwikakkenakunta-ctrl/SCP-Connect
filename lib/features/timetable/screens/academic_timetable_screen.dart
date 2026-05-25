import 'dart:async';

import 'package:flutter/material.dart';

import '../../../providers/role_provider.dart';
import '../../../theme/app_theme.dart';
import '../../auth/services/auth_service.dart';
import '../models/published_timetable.dart';
import '../models/timetable_period.dart';
import '../services/timetable_service.dart';
import 'timetable_editor_screen.dart';

class AcademicTimetableScreen extends StatefulWidget {
  const AcademicTimetableScreen({super.key});

  @override
  State<AcademicTimetableScreen> createState() =>
      _AcademicTimetableScreenState();
}

class _AcademicTimetableScreenState extends State<AcademicTimetableScreen>
    with TickerProviderStateMixin {
  final TimetableService _timetableService = TimetableService();
  late final Future<RoleAccess> _accessFuture;
  late final TabController _tabController;
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  List<PublishedTimetable> _publishedTimetables = const [];
  bool _isLoading = true;

  static const List<String> _weekDays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _weekDays.length, vsync: this);
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _accessFuture = RoleProvider(AuthService()).getCurrentAccess();
    _loadTimetables();

    _fadeController.forward();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadTimetables() async {
    final access = await _accessFuture;
    final timetables = await _timetableService.fetchForProfile(access);

    if (!mounted) return;

    setState(() {
      _publishedTimetables = timetables;
      _isLoading = false;
    });
  }

  Future<void> _openTimetableEditor() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const TimetableEditorScreen()),
    );

    if (changed == true && mounted) {
      _loadTimetables();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Timetable updated successfully')),
      );
    }
  }

  List<TimetablePeriod> _getPeriodsForDay(String day) {
    if (_publishedTimetables.isEmpty) return [];

    final timetable = _publishedTimetables.first;
    final timetableData = timetable.timetableData;

    if (timetableData == null || timetableData.trim().isEmpty) {
      return [];
    }

    try {
      final academicTimetable = AcademicTimetable.fromJsonString(timetableData);
      return academicTimetable.week[day] ?? [];
    } catch (e) {
      // Return empty list if parsing fails
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Academic Timetable'),
        elevation: 0,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.powderBlue.withValues(alpha: isDark ? 0.8 : 0.9),
                AppTheme.powderBlueDark.withValues(alpha: isDark ? 0.9 : 1.0),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      floatingActionButton: FutureBuilder<RoleAccess>(
        future: _accessFuture,
        builder: (context, snapshot) {
          final canEdit = snapshot.data?.canEditTimetable ?? false;
          if (!canEdit) {
            return const SizedBox.shrink();
          }

          return FloatingActionButton.extended(
            onPressed: _openTimetableEditor,
            backgroundColor: AppTheme.powderBlueDark,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.schedule_outlined),
            label: const Text('Manage Timetable'),
          );
        },
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _publishedTimetables.isEmpty
            ? _buildEmptyState()
            : _buildTimetableContent(),
      ),
    );
  }

  Widget _buildEmptyState() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: isDark ? 0.05 : 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: isDark ? 0.1 : 0.2),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.schedule_outlined,
              size: 80,
              color: AppTheme.powderBlue.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 20),
            Text(
              'No Timetable Available',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : AppTheme.powderBlueDark,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Academic timetable will appear here once published',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDark ? Colors.white70 : Colors.black54,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimetableContent() {
    return Column(
      children: [
        _buildHeaderInfo(),
        _buildDayTabs(),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: _weekDays.map((day) => _buildDaySchedule(day)).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderInfo() {
    if (_publishedTimetables.isEmpty) return const SizedBox.shrink();

    final timetable = _publishedTimetables.first;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.15 : 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.powderBlue.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: AppTheme.powderBlueDark, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  timetable.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : AppTheme.powderBlueDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${timetable.branch} • Year ${timetable.year}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          if (timetable.fileUrl?.isNotEmpty == true)
            _buildFileChip(timetable.fileUrl!, timetable.fileType),
        ],
      ),
    );
  }

  Widget _buildFileChip(String fileUrl, String? fileType) {
    final fileExt = fileType?.toUpperCase() ?? 'FILE';

    return GestureDetector(
      onTap: () => _launchFile(fileUrl),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.green.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.download_outlined, size: 16, color: Colors.green),
            const SizedBox(width: 6),
            Text(
              fileExt,
              style: const TextStyle(
                color: Colors.green,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _launchFile(String url) async {
    // Will implement with url_launcher
    try {
      // if (await canLaunchUrl(Uri.parse(url))) {
      //   await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      // }
    } catch (e) {
      // Handle error
    }
  }

  Widget _buildDayTabs() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isDark ? 0.05 : 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        indicator: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppTheme.powderBlue, AppTheme.powderBlueDark],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: isDark ? Colors.white70 : Colors.black54,
        indicatorSize: TabBarIndicatorSize.tab,
        tabs: _weekDays.map((day) => Tab(text: day.substring(0, 3))).toList(),
      ),
    );
  }

  Widget _buildDaySchedule(String day) {
    final periods = _getPeriodsForDay(day);

    if (periods.isEmpty) {
      return _buildNoPeriodsDay(day);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: periods.length,
      itemBuilder: (context, index) {
        final period = periods[index];
        return _buildPeriodCard(period);
      },
    );
  }

  Widget _buildNoPeriodsDay(String day) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: Container(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.free_breakfast_outlined,
              size: 60,
              color: Colors.grey.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No classes on $day',
              style: theme.textTheme.titleMedium?.copyWith(
                color: isDark ? Colors.white70 : Colors.black54,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodCard(TimetablePeriod period) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: isDark ? 0.08 : 0.9),
            Colors.white.withValues(alpha: isDark ? 0.05 : 0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.powderBlue.withValues(alpha: isDark ? 0.2 : 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.powderBlue.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.powderBlue, AppTheme.powderBlueDark],
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  period.subject,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${period.startTime} - ${period.endTime}',
                  style: TextStyle(
                    color: Colors.orange.shade700,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                Icons.person_outline,
                size: 18,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  period.faculty,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDark ? Colors.white70 : Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (period.room?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.room_outlined,
                  size: 18,
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    period.room!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark ? Colors.white70 : Colors.black54,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
