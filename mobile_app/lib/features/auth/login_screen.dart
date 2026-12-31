import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import 'auth_api_service.dart';

class LoginScreen extends StatefulWidget {
  final Function(String role) onLoginSuccess;
  final VoidCallback onRegisterEmployer;
  final VoidCallback onBackToHome;
  final VoidCallback onForgotPassword;

  const LoginScreen({
    super.key,
    required this.onLoginSuccess,
    required this.onRegisterEmployer,
    required this.onBackToHome,
    required this.onForgotPassword,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final AuthApiService _authApi = AuthApiService();

  bool _isLoading = false;
  bool _showPassword = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      setState(
        () => _errorMessage = 'Please enter your email address and password.',
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final session = await _authApi.login(email: email, password: password);
      if (mounted) widget.onLoginSuccess(session.role);
    } on ApiException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'Unable to sign in right now.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F4),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 760;
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(isCompact ? 20 : 42),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 950),
                  child: isCompact ? _buildCompactLayout() : _buildWideLayout(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildWideLayout() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        constraints: const BoxConstraints(minHeight: 545),
        color: Colors.white,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 5, child: _buildWelcomePanel()),
            Expanded(flex: 5, child: _buildFormPanel()),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactLayout() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Column(
        children: [_buildWelcomePanel(compact: true), _buildFormPanel()],
      ),
    );
  }

  Widget _buildWelcomePanel({bool compact = false}) {
    return Container(
      constraints: BoxConstraints(minHeight: compact ? 230 : 545),
      padding: EdgeInsets.fromLTRB(40, compact ? 30 : 48, 40, 34),
      color: const Color(0xFF263F30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white24),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 15,
                  color: Color(0xFFD8E5DB),
                ),
                SizedBox(width: 8),
                Text(
                  'A trusted healthcare network',
                  style: TextStyle(color: Color(0xFFD8E5DB), fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 34),
          const Text(
            'Where compassionate\ncare meets\nopportunity.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 34,
              height: 1.1,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Access healthcare career opportunities,\nprofessional development, and verified employer\nconnections.',
            style: TextStyle(
              color: Color(0xFFC9D6CC),
              fontSize: 15,
              height: 1.55,
            ),
          ),
          if (!compact) ...[
            const Spacer(),
            const Text(
              '@2026 Rohobot Job Creation Initiative',
              style: TextStyle(
                color: Color(0xFF9FB3A5),
                fontSize: 12,
                letterSpacing: .2,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFormPanel() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(42, 54, 42, 42),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'WELCOME',
            style: TextStyle(
              color: Color(0xFFE91E4D),
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Sign in to Rohobot',
            style: TextStyle(
              color: Color(0xFF202635),
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -.8,
            ),
          ),
          const SizedBox(height: 30),
          _buildFieldLabel('Email address'),
          const SizedBox(height: 8),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              hintText: 'Enter your email address',
            ),
          ),
          const SizedBox(height: 20),
          _buildFieldLabel('Password'),
          const SizedBox(height: 8),
          TextField(
            controller: _passwordController,
            obscureText: !_showPassword,
            decoration: InputDecoration(
              hintText: 'Your password',
              suffixIcon: IconButton(
                tooltip: _showPassword ? 'Hide password' : 'Show password',
                icon: Icon(
                  _showPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
                onPressed: () => setState(() => _showPassword = !_showPassword),
              ),
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 14),
            Text(
              _errorMessage!,
              style: const TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ],
          const SizedBox(height: 22),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _handleSignIn,
              icon: _isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.key_outlined, size: 17),
              label: const Text('Sign in'),
            ),
          ),
          const SizedBox(height: 20),
          _buildLink('Forgot password?', widget.onForgotPassword),
          const SizedBox(height: 16),
          _buildLink('Register your organization', widget.onRegisterEmployer),
          const SizedBox(height: 26),
          _buildLink('Return to Rohobot home', widget.onBackToHome),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        color: Color(0xFF354052),
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _buildLink(String label, VoidCallback onTap) {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        onTap: onTap,
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF356B4A),
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
