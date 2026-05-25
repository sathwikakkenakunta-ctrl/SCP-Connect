import 'package:flutter/material.dart';

import '../../../core/services/cloudinary_service.dart';
import '../../../core/services/file_picker_service.dart';
import '../../../providers/role_provider.dart';
import '../../auth/services/auth_service.dart';
import '../models/assignment.dart';
import '../services/assignment_service.dart';

class UploadAssignmentScreen extends StatefulWidget {
  const UploadAssignmentScreen({super.key, this.assignment});

  final Assignment? assignment;

  @override
  State<UploadAssignmentScreen> createState() => _UploadAssignmentScreenState();
}

class _UploadAssignmentScreenState extends State<UploadAssignmentScreen> {
  static const _branches = ['CSE', 'EEE', 'CE', 'ME', 'MN'];
  static const _years = ['1', '2', '3'];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _subjectController = TextEditingController();
  final _fileUrlController = TextEditingController();

  String _branch = _branches.first;
  String _year = _years.first;
  DateTime? _dueDate;
  bool _isSaving = false;
  FilePickerResult? _selectedFile;
  bool _isUploading = false;

  bool get _isEditing => widget.assignment != null;

  @override
  void initState() {
    super.initState();

    final assignment = widget.assignment;
    if (assignment != null) {
      _titleController.text = assignment.title;
      _descriptionController.text = assignment.description;
      _subjectController.text = assignment.subject;
      _fileUrlController.text = assignment.fileUrl ?? '';
      _branch = _branches.contains(assignment.branch)
          ? assignment.branch
          : _branches.first;
      _year = _years.contains(assignment.year) ? assignment.year : _years.first;
      _dueDate = assignment.dueDate;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _subjectController.dispose();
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
      _showSnack('Please login again before uploading.');
      return;
    }

    final profile = await RoleProvider(authService).getCurrentProfile();
    if (!mounted) return;
    if (!profile.role.canUploadAssignments) {
      _showSnack('You do not have permission to upload assignments.');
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

      if (_isEditing) {
        await AssignmentService().updateAssignment(
          id: widget.assignment!.id,
          title: _titleController.text,
          description: _descriptionController.text,
          branch: _branch,
          year: _year,
          subject: _subjectController.text,
          dueDate: _dueDate,
          fileUrl: fileUrl,
          fileType: fileType,
        );
      } else {
        await AssignmentService().uploadAssignment(
          title: _titleController.text,
          description: _descriptionController.text,
          uploadedBy: user.id,
          branch: _branch,
          year: _year,
          subject: _subjectController.text,
          dueDate: _dueDate,
          fileUrl: fileUrl,
          fileType: fileType,
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      _showSnack('${_isEditing ? 'Update' : 'Upload'} failed: $error');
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
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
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
    final result = await FilePickerService.pickAssignmentFile();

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

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );

    if (picked == null || !mounted) {
      return;
    }

    setState(() {
      _dueDate = picked;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Assignment' : 'Upload Assignment'),
      ),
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
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.shadow.withValues(alpha: 0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.title_outlined),
                        labelText: 'Title',
                      ),
                      validator: _required,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.notes_outlined),
                        labelText: 'Description',
                      ),
                      validator: _required,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _subjectController,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.subject_outlined),
                        labelText: 'Subject',
                      ),
                      validator: _required,
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _branch,
                      decoration: const InputDecoration(
                        labelText: 'Branch',
                        prefixIcon: Icon(Icons.account_balance_outlined),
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
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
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
                    const SizedBox(height: 14),
                    _buildFilePickerSection(),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: _pickDueDate,
                      icon: const Icon(Icons.event_outlined),
                      label: Text(
                        _dueDate == null
                            ? 'Choose due date'
                            : 'Due ${_dueDate!.day}/${_dueDate!.month}/${_dueDate!.year}',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _fileUrlController,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.attach_file_outlined),
                        labelText: 'Optional PDF/file URL',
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
                          : const Icon(Icons.cloud_upload_outlined),
                      label: Text(
                        _isSaving
                            ? (_isEditing ? 'Saving' : 'Uploading')
                            : (_isEditing ? 'Save' : 'Upload'),
                      ),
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

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }
}
