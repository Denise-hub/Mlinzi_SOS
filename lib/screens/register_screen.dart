import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import '../widgets/components.dart';
import 'sign_in_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hide = true;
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

  void _submit() {
    final t = context.read<MockSession>().t;
    setState(() {
      _nameError = _name.text.trim().isEmpty ? t.requiredField : null;
      _emailError = _email.text.trim().isEmpty
          ? t.requiredField
          : (!_email.text.contains('@') ? t.invalidEmail : null);
      _passwordError = _password.text.length < 6 ? t.shortPassword : null;
      _confirmError =
          _password.text != _confirm.text ? t.passwordMismatch : null;
      _formError = null;
    });
    if (_nameError != null ||
        _emailError != null ||
        _passwordError != null ||
        _confirmError != null) {
      setState(() => _formError = t.mockError);
      return;
    }
    context.read<MockSession>().register(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          confirm: _confirm.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<MockSession>().t;
    return Scaffold(
      appBar: AppBar(title: Text(t.register)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
        children: [
          const Center(child: MlinziLogo(width: 220)),
          const SizedBox(height: AppSpace.lg),
          if (_formError != null) ...[
            ErrorBanner(message: _formError!),
            const SizedBox(height: AppSpace.md),
          ],
          AppField(controller: _name, hint: t.fullName, errorText: _nameError),
          const SizedBox(height: AppSpace.sm),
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
          const SizedBox(height: AppSpace.sm),
          AppField(
            controller: _confirm,
            hint: t.confirmPassword,
            obscure: _hide,
            errorText: _confirmError,
          ),
          const SizedBox(height: AppSpace.lg),
          PrimaryButton(label: t.register, urgent: true, onPressed: _submit),
          TextButton(
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute<void>(builder: (_) => const SignInScreen()),
            ),
            child: Text(t.haveAccount, style: const TextStyle(color: AppColors.mutedBlue)),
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
