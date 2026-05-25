import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../providers/role_provider.dart';
import '../../auth/services/auth_service.dart';
import '../models/assignment.dart';
import '../services/assignment_service.dart';
import 'upload_assignment_screen.dart';

class StudentAssignmentsScreen extends StatefulWidget {
  const StudentAssignmentsScreen({super.key});

  @override
  State<StudentAssignmentsScreen> createState() =>
      _StudentAssignmentsScreenState();
}

class _StudentAssignmentsScreenState extends State<StudentAssignmentsScreen> {
  late Future<_StudentAssignmentsData> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadAssignments();
  }

  Future<_StudentAssignmentsData> _loadAssignments() async {
    final access = await RoleProvider(AuthService()).getCurrentAccess();
    final assignments = await AssignmentService().fetchForProfile(access);

    return _StudentAssignmentsData(access: access, assignments: assignments);
  }

  void _refresh() {
    setState(() {
      _future = _loadAssignments();
    });
  }

  Future<void> _openEditor([Assignment? assignment]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => UploadAssignmentScreen(assignment: assignment),
      ),
    );

    if (changed == true && mounted) {
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            assignment == null ? 'Assignment uploaded.' : 'Assignment updated.',
          ),
        ),
      );
    }
  }

  Future<void> _deleteAssignment(Assignment assignment) async {
    await AssignmentService().deleteAssignment(assignment.id);
    if (!mounted) return;
    _refresh();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Assignment deleted.')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Assignments')),
      floatingActionButton: FutureBuilder<_StudentAssignmentsData>(
        future: _future,
        builder: (context, snapshot) {
          final canEdit = snapshot.data?.access.canEditAssignments ?? false;
          if (!canEdit) {
            return const SizedBox.shrink();
          }

          return FloatingActionButton.extended(
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Upload'),
          );
        },
      ),
      body: SafeArea(
        child: FutureBuilder<_StudentAssignmentsData>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return _MessageState(
                icon: Icons.error_outline,
                title: 'Unable to load assignments',
                message: snapshot.error.toString(),
              );
            }

            final data = snapshot.data!;
            final profile = data.access.profile;
            final branch = profile.branch?.trim() ?? '';
            final year = profile.year?.trim() ?? '';

            if (data.access.isStudent && (branch.isEmpty || year.isEmpty)) {
              return const _MessageState(
                icon: Icons.badge_outlined,
                title: 'Profile needs branch and year',
                message:
                    'Assignments are filtered from your Supabase profile. Add branch and year to see matching work.',
              );
            }

            if (data.assignments.isEmpty) {
              return _MessageState(
                icon: Icons.assignment_turned_in_outlined,
                title: 'No assignments yet',
                message: 'Nothing posted for $branch year $year right now.',
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                setState(() {
                  _future = _loadAssignments();
                });
                await _future;
              },
              child: ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: data.assignments.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  return _AssignmentCard(
                    assignment: data.assignments[index],
                    canEdit: data.access.canEditAssignments,
                    onEdit: () => _openEditor(data.assignments[index]),
                    onDelete: () => _deleteAssignment(data.assignments[index]),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StudentAssignmentsData {
  final RoleAccess access;
  final List<Assignment> assignments;

  const _StudentAssignmentsData({
    required this.access,
    required this.assignments,
  });
}

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({
    required this.assignment,
    required this.canEdit,
    required this.onEdit,
    required this.onDelete,
  });

  final Assignment assignment;
  final bool canEdit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.assignment_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  assignment.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (canEdit)
                PopupMenuButton<String>(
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
          const SizedBox(height: 12),
          Text(assignment.description, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Chip(label: assignment.subject),
              _Chip(label: assignment.branch),
              _Chip(label: 'Year ${assignment.year}'),
              if (assignment.dueDate != null)
                _Chip(
                  label:
                      'Due ${DateFormat('MMM d, yyyy').format(assignment.dueDate!)}',
                ),
              _Chip(
                label: DateFormat('MMM d, yyyy').format(assignment.createdAt),
              ),
              if (assignment.fileUrl?.isNotEmpty == true)
                _FileChip(
                  fileUrl: assignment.fileUrl!,
                  fileType: assignment.fileType,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: theme.colorScheme.primary,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _FileChip extends StatelessWidget {
  const _FileChip({required this.fileUrl, required this.fileType});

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
          color: Colors.green.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.attach_file_outlined, size: 14, color: Colors.green),
            const SizedBox(width: 4),
            Text(
              fileExt,
              style: TextStyle(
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
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 54, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
