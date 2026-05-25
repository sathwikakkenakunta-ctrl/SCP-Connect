import 'package:flutter/material.dart';

import '../../../providers/role_provider.dart';
import '../../auth/services/auth_service.dart';
import '../models/notice.dart';
import '../services/notice_service.dart';

class NoticeEditorScreen extends StatefulWidget {
  const NoticeEditorScreen({super.key, this.notice});

  final Notice? notice;

  @override
  State<NoticeEditorScreen> createState() => _NoticeEditorScreenState();
}

class _NoticeEditorScreenState extends State<NoticeEditorScreen> {
  static const _branches = ['CSE', 'EEE', 'CE', 'ME', 'MN'];
  static const _years = ['1', '2', '3'];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _targetBranch;
  String? _targetYear;
  bool _isSaving = false;

  bool get _isEditing => widget.notice != null;

  @override
  void initState() {
    super.initState();

    final notice = widget.notice;
    if (notice != null) {
      _titleController.text = notice.title;
      _descriptionController.text = notice.description;
      _targetBranch = notice.targetBranch;
      _targetYear = notice.targetYear;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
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
    if (!access.canManageNotices) {
      _showSnack('You do not have permission to manage notices.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      if (_isEditing) {
        await NoticeService().updateNotice(
          id: widget.notice!.id,
          title: _titleController.text,
          description: _descriptionController.text,
          targetBranch: _targetBranch,
          targetYear: _targetYear,
        );
      } else {
        await NoticeService().createNotice(
          title: _titleController.text,
          description: _descriptionController.text,
          postedBy: user.id,
          targetBranch: _targetBranch,
          targetYear: _targetYear,
        );
      }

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: Text(_isEditing ? 'Edit Notice' : 'Post Notice')),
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
                    const Text(
                      'Target Audience (Optional)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Leave blank to target all students',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _targetBranch,
                      decoration: const InputDecoration(
                        labelText: 'Target Branch (Optional)',
                        prefixIcon: Icon(Icons.account_balance_outlined),
                      ),
                      items: [null, ..._branches]
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item ?? 'All Branches'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() => _targetBranch = value);
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _targetYear,
                      decoration: const InputDecoration(
                        labelText: 'Target Year (Optional)',
                        prefixIcon: Icon(Icons.school_outlined),
                      ),
                      items: [null, ..._years]
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item ?? 'All Years'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() => _targetYear = value);
                      },
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _isSaving ? null : _submit,
                      icon: const Icon(Icons.campaign_outlined),
                      label: Text(
                        _isSaving
                            ? 'Saving'
                            : (_isEditing ? 'Save Notice' : 'Post Notice'),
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
