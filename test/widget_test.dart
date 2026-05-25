import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_erp_superapp/features/dashboard/screens/dashboard_screen.dart';

void main() {
  testWidgets('Dashboard builds the main feature grid', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));

    expect(find.textContaining('Good'), findsOneWidget);
    expect(find.text('Attendance'), findsOneWidget);
    expect(find.text('Timetable'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Curriculum'),
      220,
      scrollable: find.byType(Scrollable),
    );

    expect(find.text('Curriculum'), findsOneWidget);
  });
}
