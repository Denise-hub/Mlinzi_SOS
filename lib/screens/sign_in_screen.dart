import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import '../widgets/components.dart';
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
  String? _emailError;
  String? _passwordError;
  String? _formError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final t = context.read<MockSession>().t;
    setState(() {
      _emailError = _email.text.trim().isEmpty
          ? t.requiredField
          : (!_email.text.contains('@') ? t.invalidEmail : null);
      _passwordError =
          _password.text.length < 6 ? t.shortPassword : null;
      _formError = null;
    });
    if (_emailError != null || _passwordError != null) {
      setState(() => _formError = t.mockError);
      return;
    }
    final ok = context.read<MockSession>().signIn(
          email: _email.text,
          password: _password.text,
        );
    if (!ok) setState(() => _formError = t.mockError);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<MockSession>().t;
    return Scaffold(
      appBar: AppBar(title: Text(t.signIn)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
        children: [
          const Center(child: MlinziLogo(width: 220)),
          const SizedBox(height: AppSpace.lg),
          if (_formError != null) ...[
            ErrorBanner(message: _formError!),
            const SizedBox(height: AppSpace.md),
          ],
          AppField(
            controller: _email,
            hint: t.email,
            keyboardType: TextInputType.emailAddress,
            errorText: _emailError,
          ),
          const SizedBox(height: AppSpace.sm),
          AppField(
            controller: _password,
            hint: t.password,
            obscure: _hide,
            onToggleObscure: () => setState(() => _hide = !_hide),
            errorText: _passwordError,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(t.forgotMock)),
                );
              },
              child: Text(t.forgot, style: const TextStyle(color: AppColors.mutedBlue)),
            ),
          ),
          PrimaryButton(label: t.signIn, urgent: true, onPressed: _submit),
          const SizedBox(height: AppSpace.sm),
          TextButton(
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
            ),
            child: Text(t.noAccount, style: const TextStyle(color: AppColors.mutedBlue)),
          ),
          Text(
            t.mockAuth,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.mutedBlue, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
