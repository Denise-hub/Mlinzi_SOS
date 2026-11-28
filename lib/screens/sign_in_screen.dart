import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_layout.dart';
import '../widgets/components.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _emailError;
  String? _passwordError;
  String? _formError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final t = context.read<MockSession>().t;
    final emailError = _email.text.trim().isEmpty
        ? t.requiredField
        : (!_email.text.contains('@') ? t.invalidEmail : null);
    final passwordError = _password.text.length < 6 ? t.shortPassword : null;
    setState(() {
      _emailError = emailError;
      _passwordError = passwordError;
      _formError = null;
    });
    if (emailError != null || passwordError != null) return;
    setState(() => _busy = true);
    final error = await context.read<MockSession>().signIn(
          email: _email.text,
          password: _password.text,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      setState(() => _formError = error);
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.watch<MockSession>().t;
    return AuthLayout(
      eyebrow: t.greeting,
      title: t.signInTitle,
      footer: AuthFooterLink(
        lead: t.firstTimeHere,
        action: t.signUp,
        onPressed: _busy
            ? null
            : () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const RegisterScreen(fromSignIn: true)),
                ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_formError != null) ...[
            ErrorBanner(message: _formError!),
            const SizedBox(height: 14),
          ],
          AuthLineField(
            controller: _email,
            label: t.email,
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            errorText: _emailError,
          ),
          const SizedBox(height: 22),
          AuthLineField(
            controller: _password,
            label: t.password,
            icon: Icons.lock_outline_rounded,
            obscure: _hide,
            onToggleObscure: () => setState(() => _hide = !_hide),
            errorText: _passwordError,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: p.ink,
                padding: const EdgeInsets.only(top: 14, bottom: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: const TextStyle(
                  fontFamily: AppTheme.font,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: _busy
                  ? null
                  : () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => ForgotPasswordScreen(initialEmail: _email.text),
                        ),
                      ),
              child: Text(t.forgot),
            ),
          ),
          const SizedBox(height: 28),
          AuthPillButton(label: _busy ? t.loading : t.signIn, onPressed: _busy ? null : _submit),
        ],
      ),
    );
  }
}
