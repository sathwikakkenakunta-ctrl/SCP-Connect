import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

enum CollegeDetailSection { menu, info, branches, faculty, intake }

class FeatureDetailScreen extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool showCollegeDetails;
  final CollegeDetailSection collegeSection;

  const FeatureDetailScreen({
    super.key,
    required this.title,
    required this.icon,
    this.showCollegeDetails = false,
    this.collegeSection = CollegeDetailSection.menu,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: Text(title)),
      body: Stack(
        children: [
          Positioned(
            top: -70,
            left: -60,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.powderBlue.withValues(alpha: 0.14),
              ),
            ),
          ),
          SafeArea(
            child: showCollegeDetails
                ? _CollegeDetailsContent(icon: icon, section: collegeSection)
                : _PlaceholderContent(title: title, icon: icon),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderContent extends StatelessWidget {
  final String title;
  final IconData icon;

  const _PlaceholderContent({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _InfoCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SectionIcon(icon: icon),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ).copyWith(color: theme.colorScheme.onSurface),
              ),
              const SizedBox(height: 8),
              Text(
                "Details will appear here.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CollegeDetailsContent extends StatelessWidget {
  final IconData icon;
  final CollegeDetailSection section;

  const _CollegeDetailsContent({required this.icon, required this.section});

  @override
  Widget build(BuildContext context) {
    if (section == CollegeDetailSection.menu) {
      return _CollegeDetailsMenu(icon: icon);
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (section == CollegeDetailSection.info) ...[
          _CollegeInfoSection(icon: icon),
        ],
        if (section == CollegeDetailSection.branches) ...[
          const _SectionCard(
            title: "Branch Details",
            icon: Icons.account_tree_outlined,
            children: [
              _DetailRow(label: "Total Branches", value: "5"),
              _BranchCard(
                title: "Diploma in Civil Engineering",
                labs: [
                  "Civil Engineering Workshop Lab",
                  "Surveying Lab",
                  "Strength of Materials Lab",
                  "Concrete Technology Lab",
                  "CAD Lab",
                  "Environmental Engineering Lab",
                ],
              ),
              _BranchCard(
                title: "Diploma in Computer Science Engineering",
                labs: [
                  "Programming Lab",
                  "Computer Hardware & Networking Lab",
                  "Database Management Systems Lab",
                  "Operating Systems Lab",
                  "Web Technologies Lab",
                  "Computer Center / Internet Lab",
                ],
              ),
              _BranchCard(
                title: "Diploma in Mechanical Engineering",
                labs: [
                  "Mechanical Workshop",
                  "Thermal Engineering Lab",
                  "Fluid Mechanics & Hydraulic Machines Lab",
                  "CAD/CAM Lab",
                  "Metrology & Measurements Lab",
                  "Manufacturing Process Lab",
                ],
              ),
              _BranchCard(
                title: "Diploma in Electrical & Electronics Engineering (EEE)",
                labs: [
                  "Electrical Machines Lab",
                  "Power Electronics Lab",
                  "Basic Electrical Engineering Lab",
                  "Electrical Circuits Lab",
                  "Control Systems Lab",
                  "Microcontroller Lab",
                ],
              ),
              _BranchCard(
                title: "Diploma in Mining Engineering",
                labs: [
                  "Mining Geology Lab",
                  "Mine Surveying Lab",
                  "Mining Machinery Lab",
                  "Mine Ventilation Lab",
                  "Rock Mechanics Lab",
                  "Safety Engineering Lab",
                ],
              ),
            ],
          ),
        ],
        if (section == CollegeDetailSection.faculty) ...[
          const _SectionCard(
            title: "Faculty Details",
            icon: Icons.groups_outlined,
            children: [
              _FacultyDepartmentCard(
                department: "Civil Engineering",
                hod: "Currently No Separate HOD Post",
                faculty: [
                  _FacultyRow(
                    "Swathi Cheerla",
                    "Lecturer",
                    "Engineering Graduate",
                    "9 Years",
                  ),
                  _FacultyRow(
                    "SK. Quadheer Pasha",
                    "Lecturer",
                    "Engineering Graduate",
                    "8 Years",
                  ),
                  _FacultyRow(
                    "Bheemaraj Gorla",
                    "Lecturer",
                    "Engineering Graduate",
                    "7 Years",
                  ),
                  _FacultyRow(
                    "Nirakshan Manchinella",
                    "Lecturer",
                    "Engineering Graduate",
                    "5 Years",
                  ),
                ],
              ),
              _FacultyDepartmentCard(
                department: "Computer Science Engineering",
                hod: "Ravinder",
                faculty: [
                  _FacultyRow(
                    "Parvathi Jarapala",
                    "Lecturer",
                    "Engineering Graduate",
                    "11 Years",
                  ),
                  _FacultyRow(
                    "Uday Kumar Jakki",
                    "Lecturer",
                    "Engineering Graduate",
                    "9 Years",
                  ),
                  _FacultyRow(
                    "Lavanya Bandari",
                    "Lecturer",
                    "Engineering Graduate",
                    "9 Years",
                  ),
                  _FacultyRow(
                    "Sucharita Gowdiperu",
                    "Lecturer",
                    "Engineering Graduate",
                    "6 Years",
                  ),
                  _FacultyRow(
                    "Uma Gadamalla",
                    "Jr. Lab Instructor",
                    "Technical Qualification",
                    "11 Years",
                  ),
                  _FacultyRow(
                    "Devadas Erugurala",
                    "Jr. Lab Instructor",
                    "Technical Qualification",
                    "10 Years",
                  ),
                ],
              ),
              _FacultyDepartmentCard(
                department: "Electrical & Electronics Engineering (EEE)",
                hod: "P. Srinivas Reddy",
                faculty: [
                  _FacultyRow("P. Srinivas Reddy", "HOD", "M.Tech", "23 Years"),
                  _FacultyRow(
                    "Venu Madhav Boya",
                    "Lecturer",
                    "Engineering Graduate",
                    "11 Years",
                  ),
                  _FacultyRow(
                    "Krishnaveni Rajavarapu",
                    "Lecturer",
                    "Engineering Graduate",
                    "8 Years",
                  ),
                  _FacultyRow(
                    "Shameena Begum Shaik",
                    "Lecturer",
                    "Engineering Graduate",
                    "8 Years",
                  ),
                  _FacultyRow(
                    "Sravanthi Sanda",
                    "Lecturer",
                    "Engineering Graduate",
                    "6 Years",
                  ),
                  _FacultyRow(
                    "Nadima Aasreen",
                    "Lecturer",
                    "Engineering Graduate",
                    "6 Years",
                  ),
                  _FacultyRow(
                    "Prasad Lakkaraju",
                    "Jr. Lab Instructor",
                    "Technical Qualification",
                    "11 Years",
                  ),
                  _FacultyRow(
                    "Sai Balaji Bollam",
                    "Jr. Lab Instructor",
                    "Technical Qualification",
                    "10 Years",
                  ),
                  _FacultyRow(
                    "Rajamouli Gumpula",
                    "Jr. Lab Instructor",
                    "Technical Qualification",
                    "7 Years",
                  ),
                  _FacultyRow(
                    "Raj Kumar Banoth",
                    "Jr. Lab Assistant",
                    "Technical Qualification",
                    "4 Years",
                  ),
                ],
              ),
              _FacultyDepartmentCard(
                department: "Mechanical Engineering",
                hod: "P. Srinivas Reddy (Incharge HOD)",
                faculty: [
                  _FacultyRow(
                    "Sampath Kumar Pendekatla",
                    "Lecturer",
                    "Engineering Graduate",
                    "9 Years",
                  ),
                  _FacultyRow(
                    "Eswar Yadav Mogili",
                    "Lecturer",
                    "Engineering Graduate",
                    "7 Years",
                  ),
                  _FacultyRow(
                    "Srinivas Arrojula",
                    "Jr. Lab Instructor",
                    "Technical Qualification",
                    "11 Years",
                  ),
                  _FacultyRow(
                    "Mahender Pole",
                    "Jr. Lab Assistant",
                    "Technical Qualification",
                    "9 Years",
                  ),
                  _FacultyRow(
                    "Ashok Nayak Banavath",
                    "Jr. Lab Welder",
                    "Technical Qualification",
                    "4 Years",
                  ),
                ],
              ),
              _FacultyDepartmentCard(
                department: "Mining Engineering",
                hod: "Swamy Sir",
                faculty: [
                  _FacultyRow(
                    "Rambabu Vankudothu",
                    "Lecturer",
                    "Engineering Graduate",
                    "8 Years",
                  ),
                  _FacultyRow(
                    "Naveen Kumar Jetti",
                    "Lecturer",
                    "Engineering Graduate",
                    "7 Years",
                  ),
                  _FacultyRow(
                    "Surya Prakash Gadicharla",
                    "Lecturer",
                    "Engineering Graduate",
                    "6 Years",
                  ),
                ],
              ),
              _FacultyDepartmentCard(
                department: "Humanities & Sciences",
                hod: "Swamy Sir (Incharge HOD)",
                faculty: [
                  _FacultyRow(
                    "Ramesh Katukuri",
                    "Lecturer in English",
                    "M.A English",
                    "10 Years",
                  ),
                  _FacultyRow(
                    "Mahender Mamidala",
                    "Lecturer in Mathematics",
                    "M.Sc Mathematics",
                    "11 Years",
                  ),
                  _FacultyRow(
                    "Laxman Valija",
                    "Lecturer in Physics",
                    "M.Sc Physics",
                    "11 Years",
                  ),
                  _FacultyRow(
                    "S.K. Saidulu",
                    "Lecturer in Chemistry",
                    "M.Sc Chemistry",
                    "7 Years",
                  ),
                  _FacultyRow(
                    "K. Hymavathi",
                    "Lecturer",
                    "Technical Qualification",
                    "8 Years",
                  ),
                  _FacultyRow(
                    "Madhubabu Boddupally",
                    "Physical Director",
                    "M.P.Ed",
                    "8 Years",
                  ),
                  _FacultyRow(
                    "Saritha Boruvancha",
                    "Librarian",
                    "M.Li.Sc",
                    "8 Years",
                  ),
                  _FacultyRow(
                    "Thirupathi Vaida",
                    "Jr. Lab Instructor (Physics)",
                    "Technical Qualification",
                    "10 Years",
                  ),
                  _FacultyRow(
                    "Himabindhu Adicherla",
                    "Jr. Lab Instructor (Chemistry)",
                    "Technical Qualification",
                    "4 Years",
                  ),
                ],
              ),
            ],
          ),
        ],
        if (section == CollegeDetailSection.intake) ...[
          const _SectionCard(
            title: "College Intake Details",
            icon: Icons.event_seat_outlined,
            children: [
              _IntakeRow(branch: "Civil Engineering", intake: "60"),
              _IntakeRow(branch: "Computer Science Engineering", intake: "60"),
              _IntakeRow(
                branch: "Electrical & Electronics Engineering",
                intake: "60",
              ),
              _IntakeRow(branch: "Mechanical Engineering", intake: "60"),
              _IntakeRow(branch: "Mining Engineering", intake: "60"),
            ],
          ),
        ],
      ],
    );
  }
}

class _CollegeDetailsMenu extends StatelessWidget {
  final IconData icon;

  const _CollegeDetailsMenu({required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _InfoCard(
          child: Row(
            children: [
              _SectionIcon(icon: icon),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  "College Details",
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _CollegeMenuButton(
          title: "College Info",
          subtitle: "Name, address, approval and affiliation",
          icon: Icons.account_balance_outlined,
          color: const Color(0xFF28799D),
          section: CollegeDetailSection.info,
        ),
        _CollegeMenuButton(
          title: "Branch Details",
          subtitle: "5 branches with department-wise labs",
          icon: Icons.account_tree_outlined,
          color: const Color(0xFF2F7D46),
          section: CollegeDetailSection.branches,
        ),
        _CollegeMenuButton(
          title: "Faculty Details",
          subtitle: "Tap departments to view faculty details",
          icon: Icons.groups_outlined,
          color: const Color(0xFF8A3FFC),
          section: CollegeDetailSection.faculty,
        ),
        _CollegeMenuButton(
          title: "College Intake",
          subtitle: "Branch-wise sanctioned intake",
          icon: Icons.event_seat_outlined,
          color: const Color(0xFFE2552D),
          section: CollegeDetailSection.intake,
        ),
      ],
    );
  }
}

class _CollegeMenuButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final CollegeDetailSection section;

  const _CollegeMenuButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.section,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FeatureDetailScreen(
                title: title,
                icon: icon,
                showCollegeDetails: true,
                collegeSection: section,
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppTheme.powderBlue.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CollegeInfoSection extends StatelessWidget {
  final IconData icon;

  const _CollegeInfoSection({required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return _InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _SectionIcon(icon: icon),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  "College Info",
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const _DetailRow(
            label: "College Name",
            value: "Singareni Collieries Polytechnic",
          ),
          const _DetailRow(label: "Short Name", value: "SCP"),
          const _DetailRow(
            label: "Location",
            value: "CCC Naspur, Mancherial District, Telangana - 504302, India",
          ),
          const _DetailRow(label: "Established Year", value: "2007"),
          const _DetailRow(label: "College Type", value: "Private Polytechnic"),
          const _DetailRow(
            label: "Approved By",
            value:
                "AICTE (All India Council for Technical Education), New Delhi",
          ),
          const _DetailRow(
            label: "Affiliated To",
            value:
                "SBTET Telangana (State Board of Technical Education and Training, Telangana)",
          ),
        ],
      ),
    );
  }
}

class _BranchCard extends StatelessWidget {
  final String title;
  final List<String> labs;

  const _BranchCard({required this.title, required this.labs});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.powderBlue.withValues(
          alpha: theme.brightness == Brightness.dark ? 0.12 : 0.07,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.powderBlue.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ).copyWith(color: theme.colorScheme.onSurface),
          ),
          const SizedBox(height: 10),
          ...labs.map(
            (lab) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "- ",
                    style: TextStyle(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      lab,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ).copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FacultyDepartmentCard extends StatelessWidget {
  final String department;
  final String? hod;
  final List<_FacultyRow> faculty;

  const _FacultyDepartmentCard({
    required this.department,
    this.hod,
    required this.faculty,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppTheme.powderBlue.withValues(
          alpha: theme.brightness == Brightness.dark ? 0.12 : 0.07,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.powderBlue.withValues(alpha: 0.14)),
      ),
      child: ExpansionTile(
        title: Text(
          department,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ).copyWith(color: theme.colorScheme.onSurface),
        ),
        subtitle: hod != null
            ? Text(
                "HOD: $hod",
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ).copyWith(color: theme.colorScheme.onSurfaceVariant),
              )
            : null,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              children: faculty,
            ),
          ),
        ],
      ),
    );
  }
}

class _FacultyRow extends StatelessWidget {
  final String name;
  final String designation;
  final String qualification;
  final String experience;

  const _FacultyRow(
    this.name,
    this.designation,
    this.qualification,
    this.experience,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ).copyWith(color: theme.colorScheme.onSurface),
          ),
          const SizedBox(height: 6),
          Text(
            designation,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ).copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Text(
            "$qualification | $experience",
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ).copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _IntakeRow extends StatelessWidget {
  final String branch;
  final String intake;

  const _IntakeRow({required this.branch, required this.intake});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              branch,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ).copyWith(color: theme.colorScheme.onSurface),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.powderBlue.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              intake,
              style: const TextStyle(
                color: AppTheme.powderBlueDark,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.powderBlueDark, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ).copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ).copyWith(color: theme.colorScheme.onSurface),
          ),
        ],
      ),
    );
  }
}

class _SectionIcon extends StatelessWidget {
  final IconData icon;

  const _SectionIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.powderBlue.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Icon(icon, color: AppTheme.powderBlueDark, size: 42),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final Widget child;

  const _InfoCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.powderBlue.withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}
