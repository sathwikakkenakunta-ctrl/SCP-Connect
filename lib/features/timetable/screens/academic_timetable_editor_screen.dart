import 'package:flutter/material.dart';

import '../../../core/services/cloudinary_service.dart';
import '../../../core/services/file_picker_service.dart';
import '../../../providers/role_provider.dart';
import '../../auth/services/auth_service.dart';
import '../services/timetable_service.dart';

class AcademicTimetableEditorScreen extends StatefulWidget {
  const AcademicTimetableEditorScreen({super.key});

  @override
  State<AcademicTimetableEditorScreen> createState() =>
      _AcademicTimetableEditorScreenState();
}

class _AcademicTimetableEditorScreenState
    extends State<AcademicTimetableEditorScreen>
    with TickerProviderStateMixin {
  static const _branches = ['CSE', 'EEE', 'CE', 'ME', 'MN'];
  static const _years = ['1', '2', '3'];
  static const List<String> _weekDays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _scrollController = ScrollController();
  late final TabController _tabController;
  late final AnimationController _fadeController;

  String _branch = _branches.first;
  String _year = _years.first;
  bool _isSaving = false;
  FilePickerResult? _selectedFile;
  bool _isUploading = false;

  final Map<String, List<TextEditingController>> _subjectControllers = {};
  final Map<String, List<TextEditingController>> _facultyControllers = {};
  final Map<String, List<TextEditingController>> _startTimeControllers = {};
  final Map<String, List<TextEditingController>> _endTimeControllers = {};
  final Map<String, List<TextEditingController>> _roomControllers = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _weekDays.length, vsync: this);
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _initializeControllers();
    _fadeController.forward();
  }

  void _initializeControllers() {
    for (final day in _weekDays) {
      _subjectControllers[day] = [];
      _facultyControllers[day] = [];
      _startTimeControllers[day] = [];
      _endTimeControllers[day] = [];
      _roomControllers[day] = [];

      // Initialize with 6 periods per day
      for (int i = 0; i < 6; i++) {
        _subjectControllers[day]!.add(TextEditingController());
        _facultyControllers[day]!.add(TextEditingController());
        _startTimeControllers[day]!.add(
          TextEditingController(text: _getDefaultStartTime(i)),
        );
        _endTimeControllers[day]!.add(
          TextEditingController(text: _getDefaultEndTime(i)),
        );
        _roomControllers[day]!.add(TextEditingController());
      }
    }
  }

  String _getDefaultStartTime(int period) {
    const startTimes = ['09:00', '10:00', '11:00', '12:00', '14:00', '15:00'];
    return startTimes[period.clamp(0, startTimes.length - 1)];
  }

  String _getDefaultEndTime(int period) {
    const endTimes = ['09:50', '10:50', '11:50', '12:50', '14:50', '15:50'];
    return endTimes[period.clamp(0, endTimes.length - 1)];
  }

  @override
  void dispose() {
    _titleController.dispose();
    _scrollController.dispose();
    _tabController.dispose();
    _fadeController.dispose();

    for (final controllers in _subjectControllers.values) {
      for (final controller in controllers) {
        controller.dispose();
      }
    }
    for (final controllers in _facultyControllers.values) {
      for (final controller in controllers) {
        controller.dispose();
      }
    }
    for (final controllers in _startTimeControllers.values) {
      for (final controller in controllers) {
        controller.dispose();
      }
    }
    for (final controllers in _endTimeControllers.values) {
      for (final controller in controllers) {
        controller.dispose();
      }
    }
    for (final controllers in _roomControllers.values) {
      for (final controller in controllers) {
        controller.dispose();
      }
    }

    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final authService = AuthService();
    final user = authService.currentUser;
    if (user == null) {
      _showSnack('Please login again before saving.');
      return;
    }

    final access = await RoleProvider(authService).getCurrentAccess();
    if (!mounted) return;
    if (!access.canEditTimetable) {
      _showSnack('You do not have permission to update timetable.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      String? fileUrl;
      String? fileType;

      if (_selectedFile != null) {
        setState(() {
          _isUploading = true;
        });

        final uploadResult = await CloudinaryService().uploadFile(
          _selectedFile!.path,
        );

        setState(() {
          _isUploading = false;
        });

        if (uploadResult != null) {
          fileUrl = uploadResult;
          fileType = _selectedFile!.type;
        }
      }

      final timetableData = _buildTimetableJson();

      await TimetableService().upsertTimetable(
        branch: _branch,
        year: _year,
        title: _titleController.text,
        timetableData: timetableData,
        fileUrl: fileUrl,
        fileType: fileType,
        createdBy: user.id,
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      _showSnack('Save failed: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String _buildTimetableJson() {
    final weekData = <String, dynamic>{};

    for (final day in _weekDays) {
      final periods = <dynamic>[];

      for (int i = 0; i < _subjectControllers[day]!.length; i++) {
        final subject = _subjectControllers[day]![i].text.trim();
        if (subject.isEmpty) continue;

        periods.add({
          'subject': subject,
          'faculty': _facultyControllers[day]![i].text.trim(),
          'startTime': _startTimeControllers[day]![i].text.trim(),
          'endTime': _endTimeControllers[day]![i].text.trim(),
          'room': _roomControllers[day]![i].text.trim(),
        });
      }

      weekData[day] = periods;
    }

    // Simple JSON string construction
    final buffer = StringBuffer();
    buffer.write('{');

    bool first = true;
    for (final entry in weekData.entries) {
      if (!first) buffer.write(',');
      buffer.write('"${entry.key}":[');

      final periods = entry.value as List;
      for (int i = 0; i < periods.length; i++) {
        if (i > 0) buffer.write(',');
        buffer.write('{');

        final period = periods[i] as Map<String, dynamic>;
        bool firstField = true;
        for (final field in period.entries) {
          if (!firstField) buffer.write(',');
          buffer.write('"${field.key}":"${field.value}"');
          firstField = false;
        }

        buffer.write('}');
      }

      buffer.write(']');
      first = false;
    }

    buffer.write('}');
    return buffer.toString();
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildFilePickerSection() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.15 : 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.attach_file_outlined,
                color: isDark ? Colors.white : const Color(0xFF172033),
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedFile?.name ?? 'No file selected',
                      style: TextStyle(
                        color: isDark ? Colors.white : const Color(0xFF172033),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (_selectedFile != null)
                      Text(
                        '${_selectedFile!.displayType} • ${_selectedFile!.formattedSize}',
                        style: TextStyle(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.7)
                              : const Color(0xFF172033).withValues(alpha: 0.7),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _selectedFile != null ? _clearFile : null,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.close_outlined,
                    color: Colors.red,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _pickFile,
              icon: _isUploading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.white,
                        ),
                      ),
                    )
                  : const Icon(Icons.upload_file_outlined),
              label: Text(
                _isUploading ? 'Uploading...' : 'Choose File',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark
                    ? Colors.white
                    : const Color(0xFF172033),
                foregroundColor: isDark
                    ? const Color(0xFF172033)
                    : Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickFile() async {
    final result = await FilePickerService.pickTimetableFile();

    if (result != null) {
      setState(() {
        _selectedFile = result;
      });
    }
  }

  void _clearFile() {
    setState(() {
      _selectedFile = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Create Academic Timetable'),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.blue.withValues(alpha: isDark ? 0.8 : 0.9),
                Colors.blue.shade700.withValues(alpha: isDark ? 0.9 : 1.0),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: FadeTransition(
        opacity: _fadeController,
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(22),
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
                    children: [
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.title_rounded),
                          labelText: 'Timetable Title',
                        ),
                        validator: _required,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _branch,
                              decoration: const InputDecoration(
                                labelText: 'Branch',
                                prefixIcon: Icon(
                                  Icons.account_balance_outlined,
                                ),
                              ),
                              items: _branches
                                  .map(
                                    (item) => DropdownMenuItem(
                                      value: item,
                                      child: Text(item),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                setState(() => _branch = value!);
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _year,
                              decoration: const InputDecoration(
                                labelText: 'Year',
                                prefixIcon: Icon(Icons.school_outlined),
                              ),
                              items: _years
                                  .map(
                                    (item) => DropdownMenuItem(
                                      value: item,
                                      child: Text(item),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                setState(() => _year = value!);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildFilePickerSection(),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(22),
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
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.1),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(22),
                            topRight: Radius.circular(22),
                          ),
                        ),
                        child: TabBar(
                          controller: _tabController,
                          isScrollable: true,
                          indicator: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.blue, Colors.blue.shade700],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          labelColor: Colors.white,
                          unselectedLabelColor: isDark
                              ? Colors.white70
                              : Colors.black54,
                          tabs: _weekDays
                              .map((day) => Tab(text: day.substring(0, 3)))
                              .toList(),
                        ),
                      ),
                      SizedBox(
                        height: 600,
                        child: TabBarView(
                          controller: _tabController,
                          children: _weekDays
                              .map((day) => _buildDayEditor(day))
                              .toList(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _isSaving ? null : _submit,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_isSaving ? 'Saving...' : 'Publish Timetable'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDayEditor(String day) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Period ${index + 1}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _subjectControllers[day]![index],
                      decoration: const InputDecoration(
                        labelText: 'Subject',
                        prefixIcon: Icon(Icons.book_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _facultyControllers[day]![index],
                      decoration: const InputDecoration(
                        labelText: 'Faculty',
                        prefixIcon: Icon(Icons.person_outlined),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _startTimeControllers[day]![index],
                      decoration: const InputDecoration(
                        labelText: 'Start Time',
                        prefixIcon: Icon(Icons.access_time_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _endTimeControllers[day]![index],
                      decoration: const InputDecoration(
                        labelText: 'End Time',
                        prefixIcon: Icon(Icons.access_time_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _roomControllers[day]![index],
                      decoration: const InputDecoration(
                        labelText: 'Room',
                        prefixIcon: Icon(Icons.room_outlined),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }
}
