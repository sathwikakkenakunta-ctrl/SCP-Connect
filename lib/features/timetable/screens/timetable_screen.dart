import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../providers/role_provider.dart';
import '../../../theme/app_theme.dart';
import '../../auth/services/auth_service.dart';
import '../models/published_timetable.dart';
import '../models/student_calendar_event.dart';
import '../services/student_event_storage.dart';
import '../services/timetable_service.dart';
import 'timetable_editor_screen.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen>
    with SingleTickerProviderStateMixin {
  final StudentEventStorage _storage = StudentEventStorage();
  final TimetableService _timetableService = TimetableService();
  final ValueNotifier<DateTime> _nowNotifier = ValueNotifier(DateTime.now());
  late final AnimationController _entryController;
  late final Future<RoleAccess> _accessFuture;
  late Timer _clockTimer;

  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  List<StudentCalendarEvent> _events = const [];
  List<PublishedTimetable> _publishedTimetables = const [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _nowNotifier.value = DateTime.now();
    });
    _accessFuture = RoleProvider(AuthService()).getCurrentAccess();
    _loadEvents();
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _nowNotifier.dispose();
    _entryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Calendar'),
        backgroundColor: const Color(0xFF314653),
        foregroundColor: Colors.white,
        actions: [
          FutureBuilder<RoleAccess>(
            future: _accessFuture,
            builder: (context, snapshot) {
              if (snapshot.data?.canEditTimetable != true) {
                return const SizedBox.shrink();
              }

              return IconButton(
                tooltip: 'Upload timetable',
                onPressed: _openTimetableEditor,
                icon: const Icon(Icons.upload_file_rounded),
              );
            },
          ),
          IconButton(
            tooltip: 'Add event',
            onPressed: () => _showEventSheet(),
            icon: const Icon(Icons.add_task_rounded),
          ),
        ],
      ),
      floatingActionButton: FutureBuilder<RoleAccess>(
        future: _accessFuture,
        builder: (context, snapshot) {
          final canEditTimetable = snapshot.data?.canEditTimetable == true;

          return FloatingActionButton.extended(
            onPressed: canEditTimetable
                ? _openTimetableEditor
                : () => _showEventSheet(),
            backgroundColor: AppTheme.powderBlueDark,
            foregroundColor: Colors.white,
            icon: Icon(
              canEditTimetable
                  ? Icons.cloud_upload_outlined
                  : Icons.add_rounded,
            ),
            label: Text(canEditTimetable ? 'Timetable' : 'Event'),
          );
        },
      ),
      body: SafeArea(
        child: _isLoading
            ? const _PlannerLoadingState()
            : FadeTransition(
                opacity: CurvedAnimation(
                  parent: _entryController,
                  curve: Curves.easeOutCubic,
                ),
                child: RefreshIndicator(
                  color: AppTheme.powderBlueDark,
                  onRefresh: _loadEvents,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            ValueListenableBuilder<DateTime>(
                              valueListenable: _nowNotifier,
                              builder: (context, now, child) {
                                return RepaintBoundary(
                                  child: _LiveCalendarHeader(now: now),
                                );
                              },
                            ),
                            const SizedBox(height: 14),
                            _CalendarPanel(
                              focusedDay: _focusedDay,
                              selectedDay: _selectedDay,
                              events: _events,
                              onDaySelected: (selectedDay, focusedDay) {
                                setState(() {
                                  _selectedDay = selectedDay;
                                  _focusedDay = focusedDay;
                                });
                              },
                              onPageChanged: (focusedDay) {
                                setState(() => _focusedDay = focusedDay);
                              },
                            ),
                            const SizedBox(height: 16),
                            FutureBuilder<RoleAccess>(
                              future: _accessFuture,
                              builder: (context, snapshot) {
                                return _PublishedTimetableSection(
                                  timetables: _publishedTimetables,
                                  canEdit:
                                      snapshot.data?.canEditTimetable == true,
                                  onDelete: _deletePublishedTimetable,
                                );
                              },
                            ),
                            const SizedBox(height: 16),
                            _EventSection(
                              title: 'Today Events',
                              icon: Icons.today_rounded,
                              emptyText: 'No events planned for today.',
                              events: _todayEvents,
                              onEdit: _showEventSheet,
                              onDelete: _deleteEvent,
                            ),
                            const SizedBox(height: 14),
                            _EventSection(
                              title: 'Upcoming Events',
                              icon: Icons.upcoming_rounded,
                              emptyText: 'Upcoming reminders will appear here.',
                              events: _upcomingEvents,
                              onEdit: _showEventSheet,
                              onDelete: _deleteEvent,
                            ),
                            const SizedBox(height: 14),
                            _EventSection(
                              title: 'Your Events',
                              icon: Icons.event_note_rounded,
                              emptyText:
                                  'Select a date and add your first planner event.',
                              events: _eventsForDay(_selectedDay),
                              onEdit: _showEventSheet,
                              onDelete: _deleteEvent,
                            ),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  List<StudentCalendarEvent> get _todayEvents {
    final today = DateUtils.dateOnly(DateTime.now());
    return _eventsForDay(today);
  }

  List<StudentCalendarEvent> get _upcomingEvents {
    final now = DateTime.now();
    return _events
        .where((event) => event.dateTime.isAfter(now))
        .take(5)
        .toList();
  }

  List<StudentCalendarEvent> _eventsForDay(DateTime day) {
    final date = DateUtils.dateOnly(day);
    return _events
        .where((event) => DateUtils.isSameDay(event.dateTime, date))
        .toList()
      ..sort((first, second) => first.dateTime.compareTo(second.dateTime));
  }

  Future<void> _loadEvents() async {
    final access = await _accessFuture;
    final results = await Future.wait([
      _storage.loadEvents(),
      _timetableService.fetchForProfile(access),
    ]);
    final events = results[0] as List<StudentCalendarEvent>;
    final timetables = results[1] as List<PublishedTimetable>;
    if (!mounted) {
      return;
    }
    setState(() {
      _events = events;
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
      await _loadEvents();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Timetable updated.')));
    }
  }

  Future<void> _deletePublishedTimetable(PublishedTimetable timetable) async {
    await _timetableService.deleteTimetable(timetable.id);
    if (!mounted) return;
    await _loadEvents();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Timetable deleted.')));
  }

  Future<void> _saveEvents(List<StudentCalendarEvent> events) async {
    await _storage.saveEvents(events);
    if (!mounted) {
      return;
    }
    setState(() {
      _events = [...events]
        ..sort((first, second) => first.dateTime.compareTo(second.dateTime));
    });
  }

  Future<void> _deleteEvent(StudentCalendarEvent event) async {
    final updatedEvents = _events.where((item) => item.id != event.id).toList();
    await _saveEvents(updatedEvents);
  }

  Future<void> _showEventSheet([StudentCalendarEvent? existingEvent]) async {
    final result = await showModalBottomSheet<StudentCalendarEvent>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _EventEditorSheet(
          selectedDay: _selectedDay,
          existingEvent: existingEvent,
        );
      },
    );

    if (result == null) {
      return;
    }

    final updatedEvents = [..._events];
    final index = updatedEvents.indexWhere((event) => event.id == result.id);
    if (index >= 0) {
      updatedEvents[index] = result;
    } else {
      updatedEvents.add(result);
    }

    _selectedDay = DateUtils.dateOnly(result.dateTime);
    _focusedDay = result.dateTime;
    await _saveEvents(updatedEvents);
  }
}

class _LiveCalendarHeader extends StatelessWidget {
  const _LiveCalendarHeader({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final day = DateFormat('EEEE').format(now);
    final month = DateFormat('MMMM').format(now);
    final date = DateFormat('dd').format(now);
    final year = DateFormat('yyyy').format(now);
    final time = DateFormat('hh:mm:ss a').format(now);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF28799D), Color(0xFF6CB4EE), Color(0xFF32C7A6)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppTheme.powderBlueDark.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.calendar_month_rounded,
                  color: Colors.white,
                  size: 27,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      day,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$month $year',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                date,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.access_time_filled_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    time,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  DateFormat('MMM d').format(now),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarPanel extends StatelessWidget {
  const _CalendarPanel({
    required this.focusedDay,
    required this.selectedDay,
    required this.events,
    required this.onDaySelected,
    required this.onPageChanged,
  });

  final DateTime focusedDay;
  final DateTime selectedDay;
  final List<StudentCalendarEvent> events;
  final OnDaySelected onDaySelected;
  final ValueChanged<DateTime> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.powderBlue.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: TableCalendar<StudentCalendarEvent>(
        firstDay: DateTime.utc(2020),
        lastDay: DateTime.utc(2035, 12, 31),
        focusedDay: focusedDay,
        selectedDayPredicate: (day) => DateUtils.isSameDay(day, selectedDay),
        calendarFormat: CalendarFormat.month,
        availableCalendarFormats: const {CalendarFormat.month: 'Month'},
        startingDayOfWeek: StartingDayOfWeek.monday,
        rowHeight: 43,
        daysOfWeekHeight: 28,
        eventLoader: _eventsForDay,
        onDaySelected: onDaySelected,
        onPageChanged: onPageChanged,
        headerStyle: HeaderStyle(
          titleCentered: true,
          formatButtonVisible: false,
          leftChevronIcon: Icon(
            Icons.chevron_left_rounded,
            color: theme.colorScheme.onSurface,
          ),
          rightChevronIcon: Icon(
            Icons.chevron_right_rounded,
            color: theme.colorScheme.onSurface,
          ),
          titleTextStyle: TextStyle(
            color: theme.colorScheme.onSurface,
            fontSize: 17,
            fontWeight: FontWeight.w900,
          ),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: TextStyle(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
          weekendStyle: const TextStyle(
            color: Color(0xFFE06D7A),
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
        calendarStyle: CalendarStyle(
          outsideDaysVisible: false,
          markersMaxCount: 0,
          cellMargin: const EdgeInsets.all(4),
          todayDecoration: BoxDecoration(
            color: AppTheme.powderBlue.withValues(alpha: 0.30),
            borderRadius: BorderRadius.circular(12),
          ),
          selectedDecoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF28799D), Color(0xFF32C7A6)],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          defaultDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
          ),
          weekendDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
          ),
          selectedTextStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
          todayTextStyle: TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w900,
          ),
          defaultTextStyle: TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
          weekendTextStyle: const TextStyle(
            color: Color(0xFFE06D7A),
            fontWeight: FontWeight.w800,
          ),
        ),
        calendarBuilders: CalendarBuilders<StudentCalendarEvent>(
          markerBuilder: (context, day, dayEvents) {
            if (dayEvents.isEmpty) {
              return const SizedBox.shrink();
            }
            return Positioned(
              bottom: 5,
              child: Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFC857),
                  shape: BoxShape.circle,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<StudentCalendarEvent> _eventsForDay(DateTime day) {
    return events
        .where((event) => DateUtils.isSameDay(event.dateTime, day))
        .toList();
  }
}

class _PublishedTimetableSection extends StatelessWidget {
  const _PublishedTimetableSection({
    required this.timetables,
    required this.canEdit,
    required this.onDelete,
  });

  final List<PublishedTimetable> timetables;
  final bool canEdit;
  final ValueChanged<PublishedTimetable> onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.table_chart_outlined,
              color: AppTheme.powderBlueDark,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Published Timetable',
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Text(
              timetables.length.toString(),
              style: TextStyle(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (timetables.isEmpty)
          const _EmptyEventCard(text: 'No published timetable found.')
        else
          Column(
            children: [
              for (final timetable in timetables)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: theme.colorScheme.shadow.withValues(
                            alpha: 0.06,
                          ),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppTheme.powderBlueDark.withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.calendar_month_rounded,
                            color: AppTheme.powderBlueDark,
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                timetable.title,
                                style: TextStyle(
                                  color: theme.colorScheme.onSurface,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${timetable.branch} Year ${timetable.year}',
                                style: TextStyle(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (timetable.timetableData?.isNotEmpty == true)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    timetable.timetableData!,
                                    style: TextStyle(
                                      color: theme.colorScheme.onSurfaceVariant,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              if (timetable.fileUrl?.isNotEmpty == true)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: _TimetableFileChip(
                                    fileUrl: timetable.fileUrl!,
                                    fileType: timetable.fileType,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (canEdit)
                          IconButton(
                            tooltip: 'Delete timetable',
                            onPressed: () => onDelete(timetable),
                            icon: const Icon(Icons.delete_outline),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _EventSection extends StatelessWidget {
  const _EventSection({
    required this.title,
    required this.icon,
    required this.emptyText,
    required this.events,
    required this.onEdit,
    required this.onDelete,
  });

  final String title;
  final IconData icon;
  final String emptyText;
  final List<StudentCalendarEvent> events;
  final ValueChanged<StudentCalendarEvent> onEdit;
  final ValueChanged<StudentCalendarEvent> onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: AppTheme.powderBlueDark, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Text(
              events.length.toString(),
              style: TextStyle(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (events.isEmpty)
          _EmptyEventCard(text: emptyText)
        else
          Column(
            children: [
              for (final event in events)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _EventCard(
                    event: event,
                    onEdit: () => onEdit(event),
                    onDelete: () => onDelete(event),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.onEdit,
    required this.onDelete,
  });

  final StudentCalendarEvent event;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final meta = _EventCategoryMeta.fromCategory(event.category);
    final theme = Theme.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            meta.color.withValues(alpha: 0.96),
            meta.secondaryColor.withValues(alpha: 0.92),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: meta.color.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(meta.icon, color: Colors.white, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${DateFormat('EEE, MMM d').format(event.dateTime)}  ${DateFormat('hh:mm a').format(event.dateTime)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (event.notes.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    event.notes,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 12,
                      height: 1.25,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      event.reminderEnabled
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_off_rounded,
                      color: Colors.white.withValues(alpha: 0.82),
                      size: 14,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        event.reminderEnabled
                            ? 'Reminder ready'
                            : 'Reminder off',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Event options',
            icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
            color: theme.colorScheme.surface,
            onSelected: (value) {
              if (value == 'edit') {
                onEdit();
              } else if (value == 'delete') {
                onDelete();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyEventCard extends StatelessWidget {
  const _EmptyEventCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.powderBlue.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.event_available_rounded,
            color: AppTheme.powderBlueDark,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EventEditorSheet extends StatefulWidget {
  const _EventEditorSheet({required this.selectedDay, this.existingEvent});

  final DateTime selectedDay;
  final StudentCalendarEvent? existingEvent;

  @override
  State<_EventEditorSheet> createState() => _EventEditorSheetState();
}

class _EventEditorSheetState extends State<_EventEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  late String _category;
  late bool _reminderEnabled;

  @override
  void initState() {
    super.initState();
    final event = widget.existingEvent;
    final initialDate = event?.dateTime ?? widget.selectedDay;
    _titleController = TextEditingController(text: event?.title ?? '');
    _notesController = TextEditingController(text: event?.notes ?? '');
    _selectedDate = DateUtils.dateOnly(initialDate);
    _selectedTime = TimeOfDay.fromDateTime(event?.dateTime ?? DateTime.now());
    _category = event?.category ?? 'Exam';
    _reminderEnabled = event?.reminderEnabled ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurfaceVariant.withValues(
                      alpha: 0.28,
                    ),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                widget.existingEvent == null ? 'Add Event' : 'Edit Event',
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Event title',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notesController,
                maxLines: 3,
                minLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Short notes',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _EventCategoryMeta.categories.map((category) {
                  final meta = _EventCategoryMeta.fromCategory(category);
                  final isSelected = _category == category;
                  return ChoiceChip(
                    selected: isSelected,
                    label: Text(category),
                    avatar: Icon(meta.icon, size: 17),
                    selectedColor: meta.color.withValues(alpha: 0.22),
                    onSelected: (_) => setState(() => _category = category),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _PickerTile(
                      icon: Icons.calendar_today_rounded,
                      label: DateFormat('MMM d, yyyy').format(_selectedDate),
                      onTap: _pickDate,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PickerTile(
                      icon: Icons.access_time_rounded,
                      label: _selectedTime.format(context),
                      onTap: _pickTime,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _reminderEnabled,
                activeThumbColor: AppTheme.powderBlueDark,
                activeTrackColor: AppTheme.powderBlue.withValues(alpha: 0.36),
                title: const Text('Reminder support'),
                subtitle: const Text('Stored now, notification hook ready'),
                onChanged: (value) {
                  setState(() => _reminderEnabled = value);
                },
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    widget.existingEvent == null ? 'Add Event' : 'Save Event',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035, 12, 31),
    );

    if (pickedDate != null) {
      setState(() => _selectedDate = DateUtils.dateOnly(pickedDate));
    }
  }

  Future<void> _pickTime() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );

    if (pickedTime != null) {
      setState(() => _selectedTime = pickedTime);
    }
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a title for this event.')),
      );
      return;
    }

    final dateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    final event = StudentCalendarEvent(
      id:
          widget.existingEvent?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      category: _category,
      dateTime: dateTime,
      notes: _notesController.text.trim(),
      reminderEnabled: _reminderEnabled,
    );

    Navigator.of(context).pop(event);
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.powderBlue.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppTheme.powderBlue.withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.powderBlueDark, size: 19),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlannerLoadingState extends StatelessWidget {
  const _PlannerLoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: AppTheme.powderBlueDark),
    );
  }
}

class _EventCategoryMeta {
  const _EventCategoryMeta({
    required this.icon,
    required this.color,
    required this.secondaryColor,
  });

  final IconData icon;
  final Color color;
  final Color secondaryColor;

  static const categories = [
    'Exam',
    'Assignment',
    'Lab Internal',
    'Fee Payment',
    'Holiday',
    'Reminder',
  ];

  static _EventCategoryMeta fromCategory(String category) {
    switch (category) {
      case 'Exam':
        return const _EventCategoryMeta(
          icon: Icons.school_rounded,
          color: Color(0xFF5B7CFA),
          secondaryColor: Color(0xFF7A5CFF),
        );
      case 'Assignment':
        return const _EventCategoryMeta(
          icon: Icons.assignment_turned_in_rounded,
          color: Color(0xFF1F9D7A),
          secondaryColor: Color(0xFF32C7A6),
        );
      case 'Lab Internal':
        return const _EventCategoryMeta(
          icon: Icons.science_rounded,
          color: Color(0xFF28799D),
          secondaryColor: Color(0xFF40B7D8),
        );
      case 'Fee Payment':
        return const _EventCategoryMeta(
          icon: Icons.account_balance_wallet_rounded,
          color: Color(0xFFE08A28),
          secondaryColor: Color(0xFFFFB347),
        );
      case 'Holiday':
        return const _EventCategoryMeta(
          icon: Icons.beach_access_rounded,
          color: Color(0xFFE06D7A),
          secondaryColor: Color(0xFFFF8FA3),
        );
      default:
        return const _EventCategoryMeta(
          icon: Icons.notifications_active_rounded,
          color: Color(0xFF6C7A89),
          secondaryColor: Color(0xFF8EA1B2),
        );
    }
  }
}

class _TimetableFileChip extends StatelessWidget {
  const _TimetableFileChip({required this.fileUrl, required this.fileType});

  final String fileUrl;
  final String? fileType;

  @override
  Widget build(BuildContext context) {
    final fileExt = fileType?.toUpperCase() ?? 'FILE';

    return GestureDetector(
      onTap: () => _launchFile(fileUrl),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.powderBlue.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.powderBlue.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.attach_file_outlined,
              size: 14,
              color: AppTheme.powderBlueDark,
            ),
            const SizedBox(width: 4),
            Text(
              fileExt,
              style: const TextStyle(
                color: AppTheme.powderBlueDark,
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
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
