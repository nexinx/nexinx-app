import 'package:flutter/material.dart' hide Text;

import 'text.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/repo.dart';
import '../core/theme.dart';
import '../core/i18n.dart';

/// Result of [pickTemplate]: [id] is null for "Automatic".
class TemplateChoice {
  const TemplateChoice(this.id, this.name);
  final String? id;
  final String name;
}

/// Bottom sheet with "Automatic" and the active templates of [size] (the ★ default marked).
/// Returns null when dismissed.
Future<TemplateChoice?> pickTemplate(BuildContext context, {required String size, String? currentId}) {
  return showModalBottomSheet<TemplateChoice>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => _TemplateSheet(size: size, currentId: currentId),
  );
}

class _TemplateSheet extends StatefulWidget {
  const _TemplateSheet({required this.size, this.currentId});
  final String size;
  final String? currentId;
  @override
  State<_TemplateSheet> createState() => _TemplateSheetState();
}

class _TemplateSheetState extends State<_TemplateSheet> {
  late final Future<List<Template>> _templates =
      Repo.templates.all(filters: {'size': widget.size, 'is_active': true});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
        child: FutureBuilder<List<Template>>(
          future: _templates,
          builder: (context, snap) {
            if (snap.hasError) {
              return Padding(padding: const EdgeInsets.all(24), child: Text(errorMessage(snap.error!)));
            }
            if (!snap.hasData) return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
            final list = snap.data!;
            final fallback = list.where((t) => t.isDefault).firstOrNull ?? list.firstOrNull;
            return ListView(shrinkWrap: true, padding: const EdgeInsets.only(bottom: 16), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text('Template', style: Theme.of(context).textTheme.titleLarge),
              ),
              _option(
                context,
                const TemplateChoice(null, 'Automatic'),
                subtitle: fallback == null ? null : tx('Automatic ({name})', {'name': fallback.name}),
                selected: widget.currentId == null,
              ),
              for (final t in list)
                _option(
                  context,
                  TemplateChoice(t.id, t.name),
                  subtitle: '${t.size}" · ${t.colorMode.toUpperCase()}${t.isDefault ? ' · ★' : ''}',
                  selected: widget.currentId == t.id,
                ),
              if (list.isEmpty)
                Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No active template for this size yet.', style: TextStyle(color: AppColors.muted)),
                ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _option(BuildContext context, TemplateChoice choice, {String? subtitle, required bool selected}) {
    return ListTile(
      leading: Icon(choice.id == null ? Icons.auto_awesome_outlined : Icons.grid_view_rounded,
          color: selected ? AppColors.primary : AppColors.muted),
      title: Text(choice.name, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: selected ? const Icon(Icons.check, color: AppColors.primary) : null,
      onTap: () => Navigator.of(context).pop(choice),
    );
  }
}
