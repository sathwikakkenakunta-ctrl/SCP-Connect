import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../providers/role_provider.dart';
import '../../auth/services/auth_service.dart';
import '../models/personal_event.dart';
import '../services/personal_event_service.dart';
import 'personal_event_editor_screen.dart';

class PersonalCalendarScreen extends StatefulWidget {
  const PersonalCalendarScreen({super.key});

  @override
  State<PersonalCalendarScreen> createState() => _PersonalCalendarScreenState();
}

class _PersonalCalendarScreenState extends State<PersonalCalendarScreen>
    with TickerProviderStateMixin {
  late final Future<RoleAccess> _accessFuture;
  late final AnimationController _fabController;
  late final AnimationController _calendarController;
  late final Animation<double> _fabAnimation;
  late final Animation<double> _calendarAnimation;

  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  List<PersonalEvent> _events = const [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _calendarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fabAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fabController, curve: Curves.elasticOut),
    );

    _calendarAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _calendarController, curve: Curves.easeInOut),
    );

    _accessFuture = RoleProvider(AuthService()).getCurrentAccess();
    _loadEvents();

    _calendarController.forward();
  }

  @override
  void dispose() {
    _fabController.dispose();
    _calendarController.dispose();
    super.dispose();
  }

  Future<void> _loadEvents() async {
    final access = await _accessFuture;
    final events = await PersonalEventService.fetchEventsForUser(access);

    if (!mounted) return;

    setState(() {
      _events = events;
      _isLoading = false;
    });
  }

  List<PersonalEvent> _eventsForDay(DateTime day) {
    final date = DateUtils.dateOnly(day);
    return _events
        .where((event) => DateUtils.isSameDay(event.dateTime, date))
        .toList()
      ..sort((first, second) => first.dateTime.compareTo(second.dateTime));
  }

  Future<void> _openEventEditor([PersonalEvent? event]) async {
    await _fabController.reverse();

    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PersonalEventEditorScreen(event: event),
      ),
    );

    if (changed == true && mounted) {
      _loadEvents();
      _showSnack(event == null ? 'Event created' : 'Event updated');
    }

    _fabController.forward();
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Personal Calendar'),
        elevation: 0,
        backgroundColor: Colors.transparent,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.purple.withValues(alpha: isDark ? 0.8 : 0.9),
                Colors.purple.shade700.withValues(alpha: isDark ? 0.9 : 1.0),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      floatingActionButton: ScaleTransition(
        scale: _fabAnimation,
        child: FloatingActionButton.extended(
          onPressed: () => _openEventEditor(),
          backgroundColor: Colors.purple.shade600,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_circle_outline),
          label: const Text('Add Event'),
        ),
      ),
      body: SafeArea(
        child: FadeTransition(
          opacity: _calendarAnimation,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    _buildUpcomingEvents(),
                    Expanded(child: _buildCalendar()),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildUpcomingEvents() {
    final now = DateTime.now();
    final upcomingEvents = _events
        .where((event) => event.dateTime.isAfter(now))
        .take(5)
        .toList();

    if (upcomingEvents.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.purple.withValues(alpha: isDark ? 0.1 : 0.05),
            Colors.purple.withValues(alpha: isDark ? 0.05 : 0.02),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.purple.withValues(alpha: isDark ? 0.2 : 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.upcoming_outlined,
                color: Colors.purple.shade600,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Upcoming Events',
                style: TextStyle(
                  color: Colors.purple.shade600,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...upcomingEvents.map((event) => _buildUpcomingEventCard(event)),
        ],
      ),
    );
  }

  Widget _buildUpcomingEventCard(PersonalEvent event) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isDark ? 0.05 : 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.1 : 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _getCategoryColor(event.category).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _getCategoryIcon(event.category),
              size: 16,
              color: _getCategoryColor(event.category),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      Icons.access_time_outlined,
                      size: 12,
                      color: isDark ? Colors.white70 : Colors.black54,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      DateFormat('MMM d, h:mm a').format(event.dateTime),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark ? Colors.white70 : Colors.black54,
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

  Widget _buildCalendar() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: TableCalendar<PersonalEvent>(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _focusedDay,
        selectedDayPredicate: (day) {
          return DateUtils.isSameDay(_selectedDay, day);
        },
        eventLoader: (day) => _eventsForDay(day),
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            _selectedDay = selectedDay;
            _focusedDay = focusedDay;
          });
        },
        onPageChanged: (focusedDay) {
          _focusedDay = focusedDay;
        },
        calendarStyle: CalendarStyle(
          outsideDaysVisible: true,
          weekendTextStyle: TextStyle(
            color: Colors.purple.shade600,
            fontWeight: FontWeight.w700,
          ),
          holidayTextStyle: TextStyle(
            color: Colors.red.shade600,
            fontWeight: FontWeight.w700,
          ),
          defaultTextStyle: TextStyle(
            color: isDark ? Colors.white : Colors.black87,
            fontWeight: FontWeight.w600,
          ),
          selectedTextStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
          todayTextStyle: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
          defaultDecoration: BoxDecoration(
            color: Colors.transparent,
            shape: BoxShape.circle,
          ),
          selectedDecoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.purple.shade400, Colors.purple.shade600],
            ),
            shape: BoxShape.circle,
          ),
          todayDecoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.purple.shade300, Colors.purple.shade500],
            ),
            shape: BoxShape.circle,
          ),
          markerDecoration: BoxDecoration(
            color: Colors.pink.shade400,
            shape: BoxShape.circle,
          ),
        ),
        headerStyle: HeaderStyle(
          formatButtonVisible: true,
          titleCentered: true,
          titleTextStyle: TextStyle(
            color: Colors.purple.shade600,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
          leftChevronIcon: Icon(
            Icons.chevron_left,
            color: Colors.purple.shade600,
          ),
          rightChevronIcon: Icon(
            Icons.chevron_right,
            color: Colors.purple.shade600,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.purple.withValues(alpha: isDark ? 0.1 : 0.05),
                Colors.purple.withValues(alpha: isDark ? 0.05 : 0.02),
              ],
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(22),
              topRight: Radius.circular(22),
            ),
          ),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: TextStyle(
            color: Colors.purple.shade600,
            fontWeight: FontWeight.w800,
          ),
          weekendStyle: TextStyle(
            color: Colors.purple.shade700,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'exam':
        return Colors.red;
      case 'assignment':
        return Colors.orange;
      case 'reminder':
        return Colors.blue;
      case 'personal':
        return Colors.green;
      case 'meeting':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'exam':
        return Icons.quiz_outlined;
      case 'assignment':
        return Icons.assignment_outlined;
      case 'reminder':
        return Icons.notifications_outlined;
      case 'personal':
        return Icons.person_outline;
      case 'meeting':
        return Icons.groups_outlined;
      default:
        return Icons.event_outlined;
    }
  }
}
