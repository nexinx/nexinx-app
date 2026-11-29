import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/api.dart';
import '../../core/auth.dart';
import '../../core/theme.dart';
import 'auth_widgets.dart';
import 'register_screen.dart';
import '../../core/i18n.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _remember = Api.instance.remember;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // e.g. "Your session has expired" — shown once.
    _error = AuthController.instance.sessionMessage;
    AuthController.instance.sessionMessage = null;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AuthController.instance.login(_email.text, _password.text, remember: _remember);
    } catch (e) {
      // Includes "N attempts left", "blocked" and "waiting for approval" from the API.
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _forgot() {
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Forgot password?'),
        content: const Text('Ask your administrator to set a new password for you. You can change it afterwards in your profile.'),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Sign in to your account',
      subtitle: 'Manage your store labels & devices',
      card: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_error != null) ErrorBox(_error!),
            const FieldLabel('Email'),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(hintText: tx('Enter your email'), prefixIcon: Icon(Icons.mail_outline)),
              validator: (v) => v != null && v.contains('@') ? null : 'Enter a valid email address',
            ),
            const SizedBox(height: 20),
            const FieldLabel('Password'),
            PasswordField(
              controller: _password,
              autofill: const [AutofillHints.password],
              onSubmitted: (_) => _submit(),
              validator: (v) => v == null || v.isEmpty ? 'Password is required' : null,
            ),
            const SizedBox(height: 14),
            Row(children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: _remember,
                  onChanged: (v) => setState(() => _remember = v ?? false),
                  side: BorderSide(color: AppColors.border, width: 1.6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _remember = !_remember),
                  child: const Text('Remember me', style: TextStyle(fontSize: 16), overflow: TextOverflow.ellipsis),
                ),
              ),
              Flexible(
                child: GestureDetector(
                  onTap: _forgot,
                  child: const Text('Forgot password?',
                      textAlign: TextAlign.right, style: TextStyle(fontSize: 16, color: AppColors.primary)),
                ),
              ),
            ]),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  : const Text('Log In'),
            ),
          ]),
        ),
      ),
      footer: Wrap(alignment: WrapAlignment.center, children: [
        Text('Don’t have an account? ', style: TextStyle(fontSize: 17, color: AppColors.navy)),
        GestureDetector(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const RegisterScreen())),
          child: const Text('Register', style: TextStyle(fontSize: 17, color: AppColors.primary, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}
