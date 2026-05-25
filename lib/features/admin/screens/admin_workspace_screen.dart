import 'package:flutter/material.dart';

import '../../../models/profile.dart';
import '../../../models/user_role.dart';
import '../../../providers/role_provider.dart';
import '../../assignments/screens/student_assignments_screen.dart';
import '../../auth/services/auth_service.dart';
import '../../notices/screens/notices_screen.dart';
import '../../timetable/screens/timetable_screen.dart';
import '../services/user_management_service.dart';

class AdminWorkspaceScreen extends StatefulWidget {
  const AdminWorkspaceScreen({super.key});

  @override
  State<AdminWorkspaceScreen> createState() => _AdminWorkspaceScreenState();
}

class _AdminWorkspaceScreenState extends State<AdminWorkspaceScreen> {
  late Future<RoleAccess> _accessFuture;
  late Future<List<Profile>> _profilesFuture;

  @override
  void initState() {
    super.initState();
    _accessFuture = RoleProvider(AuthService()).getCurrentAccess();
    _profilesFuture = UserManagementService().fetchProfiles();
  }

  void _refreshProfiles() {
    setState(() {
      _profilesFuture = UserManagementService().fetchProfiles();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Admin Workspace')),
      body: SafeArea(
        child: FutureBuilder<RoleAccess>(
          future: _accessFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }

            final access = snapshot.data;
            if (access?.canUseAdminWorkspace != true) {
              return const Center(child: Text('Admin access required.'));
            }

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _WorkspaceCard(
                  title: 'Manage Notices',
                  subtitle: 'Create, edit and remove audience-based notices.',
                  icon: Icons.campaign_outlined,
                  onTap: () => _open(const NoticesScreen()),
                ),
                const SizedBox(height: 12),
                _WorkspaceCard(
                  title: 'Manage Assignments',
                  subtitle: 'Review and manage branch/year assignments.',
                  icon: Icons.assignment_outlined,
                  onTap: () => _open(const StudentAssignmentsScreen()),
                ),
                const SizedBox(height: 12),
                _WorkspaceCard(
                  title: 'Manage Timetables',
                  subtitle: 'Upload or update branch/year timetables.',
                  icon: Icons.calendar_month_outlined,
                  onTap: () => _open(const TimetableScreen()),
                ),
                const SizedBox(height: 18),
                Text(
                  'Manage Users & Roles',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                FutureBuilder<List<Profile>>(
                  future: _profilesFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Text('Unable to load users: ${snapshot.error}');
                    }

                    final profiles = snapshot.data ?? const [];
                    if (profiles.isEmpty) {
                      return const Text('No profiles found.');
                    }

                    return Column(
                      children: [
                        for (final profile in profiles)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _UserRoleTile(
                              profile: profile,
                              onChanged: (role) async {
                                await UserManagementService().updateRole(
                                  profileId: profile.id,
                                  role: role,
                                );
                                _refreshProfiles();
                              },
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }
}

class _WorkspaceCard extends StatelessWidget {
  const _WorkspaceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      onTap: onTap,
      tileColor: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}

class _UserRoleTile extends StatelessWidget {
  const _UserRoleTile({required this.profile, required this.onChanged});

  final Profile profile;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = profile.name.trim().isNotEmpty ? profile.name : profile.email;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (profile.branch?.isNotEmpty == true) profile.branch,
                    if (profile.year?.isNotEmpty == true) 'Year ${profile.year}',
                  ].whereType<String>().join('  |  '),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          DropdownButton<UserRole>(
            value: profile.role,
            items: UserRole.values
                .map(
                  (role) => DropdownMenuItem(
                    value: role,
                    child: Text(role.displayName),
                  ),
                )
                .toList(),
            onChanged: (role) {
              if (role != null) {
                onChanged(role);
              }
            },
          ),
        ],
      ),
    );
  }
}
