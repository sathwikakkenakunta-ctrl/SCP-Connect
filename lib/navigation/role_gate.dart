import 'package:flutter/material.dart';

import '../features/auth/services/auth_service.dart';
import '../models/profile.dart';
import '../providers/role_provider.dart';
import 'main_navigation.dart';

class RoleGate extends StatefulWidget {
  const RoleGate({super.key});

  @override
  State<RoleGate> createState() => _RoleGateState();
}

class _RoleGateState extends State<RoleGate> {
  late final Future<Profile> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = RoleProvider(AuthService()).getCurrentProfile();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Profile>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _RoleLoadingScreen();
        }

        return const MainNavigation();
      },
    );
  }
}

class _RoleLoadingScreen extends StatelessWidget {
  const _RoleLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
