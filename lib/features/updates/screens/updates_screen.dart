import 'package:flutter/material.dart';
import '../widgets/college_updates_card.dart';
import '../widgets/quick_actions_card.dart';

class UpdatesScreen extends StatelessWidget {
  const UpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Updates'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: const SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(height: 16),
              CollegeUpdatesCard(),
              QuickActionsCard(),
              SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
