import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../providers/role_provider.dart';
import '../../auth/services/auth_service.dart';
import '../models/notice.dart';
import '../services/notice_service.dart';
import 'notice_editor_screen.dart';

class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key});

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  late Future<_NoticesData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_NoticesData> _load() async {
    final access = await RoleProvider(AuthService()).getCurrentAccess();
    final notices = await NoticeService().fetchForProfile(access);
    return _NoticesData(access: access, notices: notices);
  }

  void _refresh() {
    setState(() {
      _future = _load();
    });
  }

  Future<void> _openEditor([Notice? notice]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NoticeEditorScreen(notice: notice)),
    );

    if (changed == true && mounted) {
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(notice == null ? 'Notice posted.' : 'Notice updated.'),
        ),
      );
    }
  }

  Future<void> _deleteNotice(Notice notice) async {
    await NoticeService().deleteNotice(notice.id);
    if (!mounted) return;
    _refresh();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Notice deleted.')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Updates')),
      floatingActionButton: FutureBuilder<_NoticesData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.data?.access.canManageNotices != true) {
            return const SizedBox.shrink();
          }

          return FloatingActionButton.extended(
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Notice'),
          );
        },
      ),
      body: SafeArea(
        child: FutureBuilder<_NoticesData>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return _MessageState(
                icon: Icons.error_outline,
                title: 'Unable to load notices',
                message: snapshot.error.toString(),
              );
            }

            final data = snapshot.data!;
            if (data.notices.isEmpty) {
              return const _MessageState(
                icon: Icons.campaign_outlined,
                title: 'No notices yet',
                message: 'Updates from the college will appear here.',
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                _refresh();
                await _future;
              },
              child: ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: data.notices.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final notice = data.notices[index];
                  return _NoticeCard(
                    notice: notice,
                    canEdit: data.access.canManageNotices,
                    onEdit: () => _openEditor(notice),
                    onDelete: () => _deleteNotice(notice),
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

class _NoticesData {
  final RoleAccess access;
  final List<Notice> notices;

  const _NoticesData({required this.access, required this.notices});
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.notice,
    required this.canEdit,
    required this.onEdit,
    required this.onDelete,
  });

  final Notice notice;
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
              Icon(Icons.campaign_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  notice.title,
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
          Text(notice.description, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Chip(label: notice.targetDisplay),
              _Chip(label: DateFormat('MMM d, yyyy').format(notice.createdAt)),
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
