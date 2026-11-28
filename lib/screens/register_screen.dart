import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/mock_session.dart';
import '../widgets/auth_layout.dart';
import '../widgets/components.dart';
import 'sign_in_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.fromSignIn = false});

  /// True when opened from the sign-in page, so the footer link goes back.
  final bool fromSignIn;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _formError;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final t = context.read<MockSession>().t;
    final nameError = _name.text.trim().isEmpty ? t.requiredField : null;
    final emailError = _email.text.trim().isEmpty
        ? t.requiredField
        : (!_email.text.contains('@') ? t.invalidEmail : null);
    final passwordError = _password.text.length < 6 ? t.shortPassword : null;
    final confirmError = _password.text != _confirm.text ? t.passwordMismatch : null;
    setState(() {
      _nameError = nameError;
      _emailError = emailError;
      _passwordError = passwordError;
      _confirmError = confirmError;
      _formError = null;
    });
    if (nameError != null || emailError != null || passwordError != null || confirmError != null) {
      return;
    }
    setState(() => _busy = true);
    final error = await context.read<MockSession>().register(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          confirm: _confirm.text,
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
    final t = context.watch<MockSession>().t;
    return AuthLayout(
      eyebrow: t.createYour,
      title: t.accountWord,
      footer: AuthFooterLink(
        lead: t.haveAccountLead,
        action: t.signIn,
        onPressed: _busy
            ? null
            : () {
                final nav = Navigator.of(context);
                if (widget.fromSignIn && nav.canPop()) {
                  nav.pop();
                } else {
                  nav.pushReplacement(
                    MaterialPageRoute<void>(builder: (_) => const SignInScreen()),
                  );
                }
              },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_formError != null) ...[
            ErrorBanner(message: _formError!),
            const SizedBox(height: 12),
          ],
          AuthLineField(
            controller: _name,
            label: t.fullName,
            icon: Icons.person_outline_rounded,
            errorText: _nameError,
          ),
          const SizedBox(height: 20),
          AuthLineField(
            controller: _email,
            label: t.email,
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            errorText: _emailError,
          ),
          const SizedBox(height: 20),
          AuthLineField(
            controller: _password,
            label: t.password,
            icon: Icons.lock_outline_rounded,
            obscure: _hide,
            onToggleObscure: () => setState(() => _hide = !_hide),
            errorText: _passwordError,
          ),
          const SizedBox(height: 20),
          AuthLineField(
            controller: _confirm,
            label: t.confirmPassword,
            icon: Icons.lock_outline_rounded,
            obscure: _hide,
            onToggleObscure: () => setState(() => _hide = !_hide),
            errorText: _confirmError,
          ),
          const SizedBox(height: 28),
          AuthPillButton(label: _busy ? t.loading : t.register, onPressed: _busy ? null : _submit),
        ],
      ),
    );
  }
}
