import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/api.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/logo.dart';
import '../../core/i18n.dart';

/// Page frame shared by Login and Register: logo, title, subtitle, white card, footer link.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.title, required this.subtitle, required this.card, required this.footer});
  final String title;
  final String subtitle;
  final Widget card;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(children: [
                const _LogoHeader(),
                const SizedBox(height: 28),
                Text(title,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.navy, letterSpacing: -0.3)),
                const SizedBox(height: 6),
                Text(subtitle, textAlign: TextAlign.center, style: TextStyle(fontSize: 18, color: AppColors.slate)),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [BoxShadow(color: Color(0x1A0F1B3D), blurRadius: 18, offset: Offset(0, 6))],
                  ),
                  child: card,
                ),
                const SizedBox(height: 28),
                footer,
                const SizedBox(height: 12),
                Wrap(alignment: WrapAlignment.center, children: [
                  const ServerButton(),
                  PopupMenuButton<AppLang>(
                    tooltip: tx('Language'),
                    onSelected: I18n.instance.setLang,
                    itemBuilder: (c) => [
                      for (final l in AppLang.values)
                        CheckedPopupMenuItem(value: l, checked: l == I18n.instance.lang, child: Text(l.label)),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.translate, size: 16, color: AppColors.muted),
                        const SizedBox(width: 6),
                        Text(I18n.instance.lang.label, style: TextStyle(fontSize: 13, color: AppColors.muted)),
                      ]),
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoHeader extends StatelessWidget {
  const _LogoHeader();
  @override
  Widget build(BuildContext context) => const NexinxLogo(height: 62, withDevice: true);
}

/// Bold field label above an input, as in the designs.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.navy)),
      );
}

/// Password input with the "show password 👁" toggle from the designs.
class PasswordField extends StatefulWidget {
  const PasswordField({super.key, required this.controller, this.validator, this.autofill, this.onSubmitted, this.hint = '••••••••'});
  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final Iterable<String>? autofill;
  final ValueChanged<String>? onSubmitted;
  final String hint;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _show = false;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: !_show,
      autofillHints: widget.autofill,
      validator: widget.validator,
      onFieldSubmitted: widget.onSubmitted,
      style: const TextStyle(fontSize: 16),
      decoration: InputDecoration(
        hintText: tx(widget.hint),
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => setState(() => _show = !_show),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(_show ? 'hide password' : 'show password', style: TextStyle(color: AppColors.muted, fontSize: 15)),
              const SizedBox(width: 8),
              Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Red box with the server's error message.
class ErrorBox extends StatelessWidget {
  const ErrorBox(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.07),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: const TextStyle(color: AppColors.danger))),
        ]),
      );
}

/// "Server: host · Change" — each customer runs their own nexinx server.
class ServerButton extends StatefulWidget {
  const ServerButton({super.key});
  @override
  State<ServerButton> createState() => _ServerButtonState();
}

class _ServerButtonState extends State<ServerButton> {
  Future<void> _edit() async {
    final ctrl = TextEditingController(text: Api.instance.serverUrl);
    final url = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Server address'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: InputDecoration(hintText: tx('https://app.example.com')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, ctrl.text), child: const Text('Save')),
        ],
      ),
    );
    if (url == null || url.trim().isEmpty) return;
    await Api.instance.setServer(url);
    if (mounted) {
      setState(() {});
      showOk(context, tx('Server set to {url}', {'url': Api.instance.serverUrl}));
    }
  }

  @override
  Widget build(BuildContext context) {
    final host = Uri.tryParse(Api.instance.serverUrl)?.authority ?? Api.instance.serverUrl;
    return TextButton.icon(
      onPressed: _edit,
      icon: const Icon(Icons.dns_outlined, size: 16),
      label: Text(tx('Server: {host}', {'host': host}), style: const TextStyle(fontSize: 13)),
      style: TextButton.styleFrom(foregroundColor: AppColors.muted),
    );
  }
}
