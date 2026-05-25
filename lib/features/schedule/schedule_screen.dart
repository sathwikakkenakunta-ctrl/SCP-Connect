import 'package:flutter/material.dart';

class TimetableScreen extends StatelessWidget {
  const TimetableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        title: const Text("Timetable"),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              "Today's Schedule",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),

            SizedBox(height: 20),

            Card(
              child: ListTile(
                leading: Icon(Icons.book),
                title: Text("Math"),
                subtitle: Text("10:00 AM - 11:00 AM"),
              ),
            ),

            Card(
              child: ListTile(
                leading: Icon(Icons.science),
                title: Text("Science"),
                subtitle: Text("11:00 AM - 12:00 PM"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
