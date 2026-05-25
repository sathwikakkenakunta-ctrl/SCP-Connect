import 'package:flutter/material.dart';

import '../services/update_checker.dart';

/// Wrapper widget that integrates the update system with the main app
class AppWrapper extends StatefulWidget {
  final Widget child;

  const AppWrapper({super.key, required this.child});

  @override
  State<AppWrapper> createState() => _AppWrapperState();
}

class _AppWrapperState extends State<AppWrapper> with UpdateCheckerMixin {
  @override
  void initState() {
    super.initState();
    debugPrint('=== AppWrapper initState ===');
    debugPrint('Widget mounted: $mounted');
    debugPrint('Context available: ${context.mounted}');

    // Initialize the update checker
    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('Initializing UpdateChecker from AppWrapper...');
      UpdateChecker.instance.initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
