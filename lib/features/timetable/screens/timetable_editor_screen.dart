import 'package:flutter/material.dart';

import '../../../core/services/cloudinary_service.dart';
import '../../../core/services/file_picker_service.dart';
import '../../../providers/role_provider.dart';
import '../../auth/services/auth_service.dart';
import '../services/timetable_service.dart';

class TimetableEditorScreen extends StatefulWidget {
  const TimetableEditorScreen({super.key});

  @override
  State<TimetableEditorScreen> createState() => _TimetableEditorScreenState();
}

class _TimetableEditorScreenState extends State<TimetableEditorScreen> {
  static const _branches = ['CSE', 'EEE', 'CE', 'ME', 'MN'];
  static const _years = ['1', '2', '3'];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _fileUrlController = TextEditingController();

  String _branch = _branches.first;
  String _year = _years.first;
  bool _isSaving = false;
  FilePickerResult? _selectedFile;
  bool _isUploading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _fileUrlController.dispose();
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

      await TimetableService().upsertTimetable(
        branch: _branch,
        year: _year,
        title: _titleController.text,
        timetableData: _descriptionController.text,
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

  void _showSnack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }

  Widget _buildFilePickerSection() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(isDark ? 25 : 100),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withAlpha(isDark ? 38 : 128)),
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
                              ? Colors.white.withAlpha(178)
                              : const Color(0xFF172033).withAlpha(178),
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
                    color: Colors.red.withAlpha(25),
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

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Upload Timetable')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.title_rounded),
                        labelText: 'Title',
                      ),
                      validator: _required,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _Dropdown(
                            label: 'Branch',
                            value: _branch,
                            items: _branches,
                            onChanged: (value) {
                              setState(() => _branch = value!);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _Dropdown(
                            label: 'Year',
                            value: _year,
                            items: _years,
                            onChanged: (value) {
                              setState(() => _year = value!);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.notes_outlined),
                        labelText: 'Schedule details',
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildFilePickerSection(),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _isSaving ? null : _submit,
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label: Text(_isSaving ? 'Saving' : 'Publish Timetable'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dropdown extends StatelessWidget {
  const _Dropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: items
          .map((item) => DropdownMenuItem(value: item, child: Text(item)))
          .toList(),
      onChanged: onChanged,
    );
  }
}
