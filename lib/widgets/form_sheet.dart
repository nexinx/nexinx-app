import 'package:flutter/material.dart' hide Text;

import 'text.dart';
import '../core/i18n.dart';

import '../core/api.dart';
import '../features/auth/auth_widgets.dart';

/// Full-screen form with Save, used for every create/edit.
/// [onSave] returns normally on success; its error is shown above the fields.
class FormPage extends StatefulWidget {
  const FormPage({super.key, required this.title, required this.fields, required this.onSave, this.saveLabel = 'Save'});
  final String title;
  final List<Widget> fields;
  final Future<void> Function() onSave;
  final String saveLabel;

  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
          if (_error != null) ErrorBox(_error!),
          for (final f in widget.fields) Padding(padding: const EdgeInsets.only(bottom: 14), child: f),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: _busy
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                : Text(widget.saveLabel),
          ),
        ]),
      ),
    );
  }
}

Future<bool> openForm(BuildContext context, FormPage page) async =>
    await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => page, fullscreenDialog: true)) == true;

/// Text field with a floating label.
class TextFieldX extends StatelessWidget {
  const TextFieldX(
    this.controller,
    this.label, {
    super.key,
    this.required = false,
    this.hint,
    this.keyboard,
    this.maxLines = 1,
    this.validator,
    this.caps = TextCapitalization.none,
    this.suffix,
  });
  final TextEditingController controller;
  final String label;
  final bool required;
  final String? hint;
  final TextInputType? keyboard;
  final int maxLines;
  final FormFieldValidator<String>? validator;
  final TextCapitalization caps;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: maxLines,
      textCapitalization: caps,
      decoration: InputDecoration(labelText: required ? '${tx(label)} *' : tx(label), hintText: hint == null ? null : tx(hint!), suffixIcon: suffix),
      validator: validator ?? (required ? (v) => v == null || v.trim().isEmpty ? 'Required' : null : null),
    );
  }
}

String? nullIfEmpty(String s) => s.trim().isEmpty ? null : s.trim();

/// Same rule as the API for codes: letters, digits, "-" and "_".
String? validateCode(String? v) {
  if (v == null || v.trim().isEmpty) return 'Required';
  if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]*$').hasMatch(v.trim())) return 'Letters, digits, - and _ only';
  return null;
}
