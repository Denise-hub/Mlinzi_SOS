import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_layout.dart';
import '../widgets/components.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final TextEditingController _email;
  bool _busy = false;
  String? _emailError;
  String? _formError;
  String? _sent;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final session = context.read<MockSession>();
    final t = session.t;
    final emailError = _email.text.trim().isEmpty
        ? t.requiredField
        : (!_email.text.contains('@') ? t.invalidEmail : null);
    setState(() {
      _emailError = emailError;
      _formError = null;
      _sent = null;
    });
    if (emailError != null) return;
    setState(() => _busy = true);
    final error = await session.resetPassword(_email.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (error == null) {
        _sent = t.resetSent;
      } else {
        _formError = error;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.watch<MockSession>().t;
    return AuthLayout(
      title: t.forgotTitle,
      subtitle: t.forgotBody,
      footer: AuthFooterLink(
        lead: t.haveAccountLead,
        action: t.signIn,
        onPressed: _busy
            ? null
            : () {
                if (Navigator.of(context).canPop()) Navigator.of(context).pop();
              },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_formError != null) ...[
            ErrorBanner(message: _formError!),
            const SizedBox(height: 14),
          ],
          if (_sent != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.mark_email_read_outlined, color: p.success, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _sent!,
                      style: TextStyle(
                        fontFamily: AppTheme.font,
                        color: p.ink,
                        fontSize: 13.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          AuthLineField(
            controller: _email,
            label: t.email,
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            errorText: _emailError,
          ),
          const SizedBox(height: 28),
          AuthPillButton(label: _busy ? t.loading : t.sendReset, onPressed: _busy ? null : _submit),
        ],
      ),
    );
  }
}
