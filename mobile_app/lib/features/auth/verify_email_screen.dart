import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import 'auth_api_service.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.email,
    required this.onBackToLogin,
  });
  final String email;
  final VoidCallback onBackToLogin;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _code = TextEditingController();
  final _phone = TextEditingController();
  final _auth = AuthApiService();
  bool _busy = false;
  String? _message;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      await action();
      if (mounted) setState(() => _message = success);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not complete this request. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      leading: IconButton(
        onPressed: widget.onBackToLogin,
        icon: const Icon(Icons.arrow_back),
      ),
      title: const Text('Verify email'),
    ),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE0E5E1)),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.mark_email_read_outlined,
                  color: AppColors.primary700,
                  size: 38,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Verify your organization email',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'Enter the code sent to ${widget.email}.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF69766C), height: 1.5),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone number used during registration',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Verification code',
                  ),
                ),
                const SizedBox(height: 16),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _message!,
                      style: const TextStyle(
                        color: AppColors.primary700,
                        height: 1.45,
                      ),
                    ),
                  ),
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () {
                          if (_code.text.trim().isEmpty ||
                              _phone.text.trim().isEmpty) {
                            setState(
                              () => _error = 'Enter your phone number and verification code.',
                            );
                            return;
                          }
                          _run(() async {
                            await _auth.verifyEmail(
                              code: _code.text.trim(),
                              phone: _phone.text.trim(),
                            );
                          }, 'Email verified. You can now sign in.');
                        },
                  child: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Verify email'),
                ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => _run(
                          () async {
                            await _auth.resendOtp(widget.email);
                          },
                          'The server accepted the resend request. If a code arrives, enter it above.',
                        ),
                  child: const Text('Resend code'),
                ),
                TextButton(
                  onPressed: widget.onBackToLogin,
                  child: const Text('Return to sign in'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
