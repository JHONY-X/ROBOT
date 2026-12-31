import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../auth/auth_api_service.dart';

class EmployerRegistrationScreen extends StatefulWidget {
  const EmployerRegistrationScreen({
    super.key,
    required this.onBack,
    required this.onRegistered,
  });
  final VoidCallback onBack;
  final ValueChanged<String> onRegistered;

  @override
  State<EmployerRegistrationScreen> createState() =>
      _EmployerRegistrationScreenState();
}

class _EmployerRegistrationScreenState
    extends State<EmployerRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _middle = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _auth = AuthApiService();
  bool _loading = false;
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    _first.dispose();
    _middle.dispose();
    _last.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required.' : null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final email = _email.text.trim().toLowerCase();
    try {
      await _auth.register(
        firstName: _first.text.trim(),
        middleName: _middle.text.trim(),
        lastName: _last.text.trim(),
        emailAddress: email,
        phoneNumber: _phone.text.trim(),
        password: _password.text,
        password2: _confirm.text,
      );
      if (mounted) widget.onRegistered(email);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _error = 'Could not register the organization. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      leading: IconButton(
        onPressed: widget.onBack,
        icon: const Icon(Icons.arrow_back),
      ),
      title: const Row(
        children: [
          Icon(Icons.favorite_rounded, color: AppColors.primary700),
          SizedBox(width: 8),
          Text(
            'Rohobot',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.primary900,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: widget.onBack, child: const Text('Sign in')),
      ],
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primary100,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.business_outlined,
                    color: AppColors.primary700,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Register your organization',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF17211A),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'First verify the organization email. After signing in, complete and update your organization profile.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Color(0xFF69766C),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: const Color(0xFFE0E5E1)),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Verify organization email',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Divider(height: 25),
                        _field(
                          'HR First name',
                          _first,
                          validator: _required,
                          maxLength: 20,
                        ),
                        _field(
                          'HR Middle name',
                          _middle,
                          validator: _required,
                          maxLength: 20,
                        ),
                        _field(
                          'HR Last name',
                          _last,
                          validator: _required,
                          maxLength: 20,
                        ),
                        const Padding(
                          padding: EdgeInsets.only(top: 8, bottom: 14),
                          child: Text(
                            'Organization account',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _field(
                          'Organization email (used to sign in and verify the account)',
                          _email,
                          validator: (value) {
                            final input = value?.trim() ?? '';
                            if (input.isEmpty) return 'This field is required.';
                            if (!input.contains('@') || !input.contains('.')) {
                              return 'Enter a valid email address.';
                            }
                            return null;
                          },
                          keyboardType: TextInputType.emailAddress,
                        ),
                        _field(
                          'Organization phone',
                          _phone,
                          validator: _required,
                          maxLength: 10,
                          keyboardType: TextInputType.phone,
                        ),
                        _field(
                          'Password',
                          _password,
                          validator: (value) {
                            if ((value ?? '').length < 12) {
                              return 'Use at least 12 characters.';
                            }
                            return null;
                          },
                          obscureText: !_showPassword,
                          suffixIcon: IconButton(
                            tooltip: _showPassword
                                ? 'Hide password'
                                : 'Show password',
                            onPressed: () =>
                                setState(() => _showPassword = !_showPassword),
                            icon: Icon(
                              _showPassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),
                        ),
                        _field(
                          'Confirm password',
                          _confirm,
                          validator: (value) => value != _password.text
                              ? 'The passwords do not match.'
                              : null,
                          obscureText: true,
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: AppColors.error,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        FilledButton(
                          onPressed: _loading ? null : _submit,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          child: _loading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Create account and verify organization email',
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _field(
    String label,
    TextEditingController controller, {
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
    int? maxLength,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLength: maxLength,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: suffixIcon,
        counterText: '',
      ),
    ),
  );
}
