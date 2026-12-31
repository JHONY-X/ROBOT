import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/network/rohobot_api_service.dart';
import '../../shared/widgets/portal_page.dart';
import 'auth_api_service.dart';

class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  final _profileApi = RohobotApiService();
  final _authApi = AuthApiService();
  final _first = TextEditingController();
  final _middle = TextEditingController();
  final _last = TextEditingController();
  final _phone = TextEditingController();
  final _emailController = TextEditingController();
  final _currentPassword = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _passwordMode = false;
  bool _busy = false;
  bool _loaded = false;
  String? _email;
  String? _message;
  bool _success = false;
  Map<String, String> _savedProfile = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final value = await _profileApi.getUserProfile();
      final data = value is Map
          ? Map<String, dynamic>.from(value)
          : <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        _first.text = data['first_name']?.toString() ?? '';
        _middle.text = data['middle_name']?.toString() ?? '';
        _last.text = data['last_name']?.toString() ?? '';
        _phone.text = data['phone_number']?.toString() ?? '';
        _savedProfile = {
          'first_name': _first.text,
          'middle_name': _middle.text,
          'last_name': _last.text,
          'phone_number': _phone.text,
        };
        _email = data['email_address']?.toString() ?? data['email']?.toString();
        _emailController.text = _email ?? '';
        _loaded = true;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _loaded = true;
          _message = error.toString();
        });
      }
    }
  }

  Future<void> _refresh() async {
    if (_busy) return;
    final hasPasswordEdits =
        _currentPassword.text.isNotEmpty ||
        _password.text.isNotEmpty ||
        _confirmPassword.text.isNotEmpty;
    final hasProfileEdits =
        _loaded &&
        (_first.text != _savedProfile['first_name'] ||
            _middle.text != _savedProfile['middle_name'] ||
            _last.text != _savedProfile['last_name'] ||
            _phone.text != _savedProfile['phone_number']);
    if (hasPasswordEdits || hasProfileEdits) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Save or clear your edits before refreshing.'),
        ),
      );
      return;
    }
    await _load();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (_passwordMode) {
        await _authApi.changePassword(
          currentPassword: _currentPassword.text,
          password: _password.text,
          password2: _confirmPassword.text,
        );
        _currentPassword.clear();
        _password.clear();
        _confirmPassword.clear();
        _message = 'Password updated.';
      } else {
        await _authApi.changeProfile(
          firstName: _first.text.trim(),
          middleName: _middle.text.trim(),
          lastName: _last.text.trim(),
          phoneNumber: _phone.text.trim(),
        );
        _savedProfile = {
          'first_name': _first.text.trim(),
          'middle_name': _middle.text.trim(),
          'last_name': _last.text.trim(),
          'phone_number': _phone.text.trim(),
        };
        _message = 'Profile updated.';
      }
      _success = true;
    } on ApiException catch (error) {
      _message = error.message;
      _success = false;
    } catch (_) {
      _message = 'Could not save your changes. Please try again.';
      _success = false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _first,
      _middle,
      _last,
      _phone,
      _emailController,
      _currentPassword,
      _password,
      _confirmPassword,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PortalPage(
    title: 'Account settings',
    description: 'Manage your personal information and password.',
    icon: Icons.manage_accounts_outlined,
    onRefresh: _refresh,
    children: [
      if (!_loaded)
        const PortalCard(child: Center(child: CircularProgressIndicator()))
      else
        PortalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Profile'),
                    icon: Icon(Icons.person_outline),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Password'),
                    icon: Icon(Icons.lock_outline),
                  ),
                ],
                selected: {_passwordMode},
                onSelectionChanged: (value) => setState(() {
                  _passwordMode = value.first;
                  _message = null;
                }),
              ),
              const SizedBox(height: 16),
              if (_passwordMode) ...[
                TextField(
                  controller: _currentPassword,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current password',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New password'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _confirmPassword,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm new password',
                  ),
                ),
              ] else ...[
                TextField(
                  controller: _first,
                  decoration: const InputDecoration(labelText: 'First name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _middle,
                  decoration: const InputDecoration(labelText: 'Middle name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _last,
                  decoration: const InputDecoration(labelText: 'Last name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _emailController,
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Email address'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone number'),
                ),
              ],
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _message!,
                    style: TextStyle(
                      color: _success
                          ? Colors.green.shade700
                          : Colors.red.shade700,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save changes'),
              ),
            ],
          ),
        ),
    ],
  );
}
