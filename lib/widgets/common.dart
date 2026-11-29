import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;

import 'text.dart';

import '../core/api.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/i18n.dart';

void showOk(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(tx(message), style: const TextStyle(fontWeight: FontWeight.w600)),
      backgroundColor: AppColors.toast,
    ));
}

void showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(tx(error is String ? error : errorMessage(error))), backgroundColor: AppColors.danger));
}

/// Runs [action], shows its result or error. Returns true on success.
Future<bool> runAction(BuildContext context, Future<void> Function() action, {String? success}) async {
  try {
    await action();
    if (context.mounted && success != null) showOk(context, success);
    return true;
  } catch (e) {
    if (context.mounted) showError(context, e);
    return false;
  }
}

Future<bool> confirm(BuildContext context, {required String title, String? message, String confirmLabel = 'Delete'}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger, minimumSize: const Size(0, 40)),
          onPressed: () => Navigator.pop(c, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Small coloured pill: status, role, area…
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color, this.dot = false});
  final String text;
  final Color? color; // default: muted text colour of the theme
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? AppColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (dot) ...[
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 5),
        ],
        Text(text, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

final labelStatusColors = {
  'synced': AppColors.success,
  'pending': AppColors.primary,
  'failed': AppColors.danger,
  'unbound': AppColors.muted,
};
const labelStatusText = {'synced': 'Up to date', 'pending': 'Pending', 'failed': 'Failed', 'unbound': 'Not assigned'};

class LabelStatusPill extends StatelessWidget {
  const LabelStatusPill(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) =>
      Pill(labelStatusText[status] ?? status, color: labelStatusColors[status] ?? AppColors.muted, dot: true);
}

/// "Term   value" rows for detail views.
class DetailRows extends StatelessWidget {
  const DetailRows(this.rows, {super.key});
  final List<(String, String?)> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (term, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 120, child: Text(term, style: TextStyle(color: AppColors.muted))),
              Expanded(child: Text(value == null || value.isEmpty ? '—' : value, style: const TextStyle(fontWeight: FontWeight.w500))),
            ]),
          ),
      ],
    );
  }
}

/// White rounded section with an optional title.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, this.title, required this.child, this.padding = const EdgeInsets.all(16)});
  final String? title;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: padding,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (title != null) ...[
            Text(title!, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
          ],
          child,
        ]),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.icon, required this.title, this.message});
  final IconData icon;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 48, color: AppColors.hint),
          const SizedBox(height: 12),
          Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(message!, style: TextStyle(color: AppColors.muted), textAlign: TextAlign.center),
          ],
        ]),
      ),
    );
  }
}

/// An image from the API that needs the access token (product photos, label previews).
class AuthImage extends StatefulWidget {
  const AuthImage(this.path, {super.key, this.cacheKey, this.fit = BoxFit.contain, this.width, this.height});
  final String path;
  final String? cacheKey;
  final BoxFit fit;
  final double? width;
  final double? height;

  @override
  State<AuthImage> createState() => _AuthImageState();
}

class _AuthImageState extends State<AuthImage> {
  late Future<Uint8List> _future;

  @override
  void initState() {
    super.initState();
    _future = Repo.bytes(widget.path, cacheKey: widget.cacheKey);
  }

  @override
  void didUpdateWidget(AuthImage old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path || old.cacheKey != widget.cacheKey) {
      _future = Repo.bytes(widget.path, cacheKey: widget.cacheKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasData) {
          return Image.memory(snap.data!, fit: widget.fit, width: widget.width, height: widget.height, gaplessPlayback: true);
        }
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: Center(
            child: snap.hasError
                ? Icon(Icons.image_not_supported_outlined, color: AppColors.hint)
                : const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
          ),
        );
      },
    );
  }
}

/// Bottom sheet with a title, content and actions, used for record details.
Future<T?> showDetailsSheet<T>(BuildContext context, {required String title, String? subtitle, required List<Widget> children}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (c) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.95,
      builder: (c, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text(title, style: Theme.of(c).textTheme.titleLarge),
          if (subtitle != null) Text(subtitle, style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );
}
