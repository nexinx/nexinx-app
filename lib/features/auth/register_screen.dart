import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/api.dart';
import '../../core/auth.dart';
import '../../core/theme.dart';
import 'auth_widgets.dart';
import '../../core/i18n.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _pending; // "Thanks for registering…" once submitted

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Same rule as the API: 8-72 characters with a letter and a number.
  String? _validatePassword(String? v) {
    if (v == null || v.length < 8) return 'At least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) return 'Use at least one letter and one number';
    return null;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final pending = await AuthController.instance.register(
        fullName: _name.text,
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) return;
      if (pending != null) {
        setState(() => _pending = pending);
      } else {
        Navigator.of(context).popUntil((r) => r.isFirst); // first account: signed in as super admin
      }
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_pending != null) {
      return AuthScaffold(
        title: 'Thanks for registering!',
        subtitle: 'Please wait for an administrator to approve your account.',
        card: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Icon(Icons.mark_email_read_outlined, size: 56, color: AppColors.success),
          const SizedBox(height: 16),
          Text('You can sign in as soon as your account is approved.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: AppColors.slate)),
          const SizedBox(height: 22),
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Back to Log In')),
        ]),
        footer: const SizedBox.shrink(),
      );
    }

    return AuthScaffold(
      title: 'Create an account',
      subtitle: 'Set up your ESL store access',
      card: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_error != null) ErrorBox(_error!),
            const FieldLabel('Full Name'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(hintText: tx('Enter your full name'), prefixIcon: Icon(Icons.person_outline)),
              validator: (v) => v != null && v.trim().length >= 2 ? null : 'Enter your full name',
            ),
            const SizedBox(height: 18),
            const FieldLabel('Work Email'),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(hintText: tx('Enter your work email'), prefixIcon: Icon(Icons.mail_outline)),
              validator: (v) => v != null && v.contains('@') ? null : 'Enter a valid email address',
            ),
            const SizedBox(height: 18),
            const FieldLabel('Password'),
            PasswordField(
              controller: _password,
              autofill: const [AutofillHints.newPassword],
              validator: _validatePassword,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  : const Text('Create Account'),
            ),
          ]),
        ),
      ),
      footer: Wrap(alignment: WrapAlignment.center, children: [
        Text('Already have an account? ', style: TextStyle(fontSize: 17, color: AppColors.navy)),
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: const Text('Log In', style: TextStyle(fontSize: 17, color: AppColors.primary, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}
