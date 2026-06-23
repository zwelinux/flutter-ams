import 'package:flutter/material.dart';

import '../models/app_session.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onLogin});

  final ValueChanged<AppSession> onLogin;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  UserRole _role = UserRole.staff;

  @override
  void initState() {
    super.initState();
    _codeController.text = 'STF001';
    _nameController.text = 'Ling Fu';
    _emailController.text = 'lingfu@gmail.com';
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    widget.onLogin(
      AppSession(
        role: _role,
        code: _codeController.text.trim(),
        displayName: _nameController.text.trim(),
        email: _emailController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roleAccent = _role == UserRole.staff
        ? const Color(0xFF0E6B56)
        : const Color(0xFFAB5E1A);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Attendance Check-In',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'For mobile staff use, enter staff ID, full name, and email first. The next screen will guide you through today\'s QR scan and your own attendance history.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.black54,
                              ),
                        ),
                        const SizedBox(height: 24),
                        SegmentedButton<UserRole>(
                          segments: const [
                            ButtonSegment(
                              value: UserRole.staff,
                              label: Text('Staff'),
                              icon: Icon(Icons.badge_outlined),
                            ),
                            ButtonSegment(
                              value: UserRole.admin,
                              label: Text('Admin'),
                              icon: Icon(Icons.admin_panel_settings_outlined),
                            ),
                          ],
                          selected: {_role},
                          onSelectionChanged: (selection) {
                            setState(() {
                              _role = selection.first;
                              if (_role == UserRole.staff) {
                                _codeController.text = 'STF001';
                                _nameController.text = 'Ling Fu';
                                _emailController.text = 'lingfu@gmail.com';
                              } else {
                                _codeController.text = 'ADMIN001';
                                _nameController.text = 'System Admin';
                                _emailController.clear();
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 24),
                        _RoleHint(role: _role, accentColor: roleAccent),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _codeController,
                          decoration: InputDecoration(
                            labelText: _role == UserRole.staff ? 'Staff Code' : 'Admin Code',
                            border: const OutlineInputBorder(),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty ? 'Required' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty ? 'Required' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _emailController,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: roleAccent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 18),
                            ),
                            onPressed: _submit,
                            child: Text(_role == UserRole.staff
                                ? 'Continue As Staff'
                                : 'Continue As Admin'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleHint extends StatelessWidget {
  const _RoleHint({
    required this.role,
    required this.accentColor,
  });

  final UserRole role;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final title = role == UserRole.staff ? 'Staff Flow' : 'Admin Flow';
    final subtitle = role == UserRole.staff
        ? 'Enter personal details once, scan today\'s attendance QR, submit check-in, and review your own attendance history.'
        : 'Admin can inspect backend time, review staff records, and review today attendance history.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: accentColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(subtitle),
        ],
      ),
    );
  }
}
