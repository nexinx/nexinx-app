import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/auth.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/repo.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/form_sheet.dart';
import '../../widgets/paged_list.dart';
import '../../core/i18n.dart';

/// Templates: browse, preview, rename, activate, duplicate, delete.
/// Designing a layout (placing text, price, barcode…) is done in the web app.
class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});
  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  final _list = PagedListController();
  String? _size;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Templates')),
      body: PagedList<Template>(
        controller: _list,
        filterKey: _size,
        searchHint: 'Search templates',
        filters: FilterChips(
          options: {null: 'All sizes', for (final s in labelSizes) s: '$s"'},
          value: _size,
          onChanged: (v) => setState(() => _size = v),
        ),
        emptyIcon: Icons.grid_view_rounded,
        emptyTitle: 'No templates yet',
        emptyMessage: 'Design templates in the web app. They appear here to preview and manage.',
        fetch: (page, search) => Repo.templates.list(page: page, search: search, filters: {'size': _size}),
        itemBuilder: (c, t) => _TemplateCard(
          template: t,
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => TemplateDetailScreen(templateId: t.id)))
              .then((_) => _list.reload()),
        ),
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({required this.template, required this.onTap});
  final Template template;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = template;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            color: AppColors.divider,
            padding: const EdgeInsets.all(14),
            height: 150,
            child: AuthImage('/templates/${t.id}/render.png', cacheKey: '${t.id}-${t.updatedAt?.millisecondsSinceEpoch}'),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  SizedBox(height: 2),
                  Text('${t.size}" · ${t.colorMode.toUpperCase()} · ${capitalize(t.orientation)} · ${t.width}×${t.height}',
                      style: TextStyle(color: AppColors.muted, fontSize: 13)),
                ]),
              ),
              if (t.isDefault) ...[
                const Pill('★ Default', color: AppColors.warning),
                const SizedBox(width: 6),
              ],
              Pill(t.isActive ? 'Active' : 'Inactive', color: t.isActive ? AppColors.success : AppColors.muted),
            ]),
          ),
        ]),
      ),
    );
  }
}

class TemplateDetailScreen extends StatefulWidget {
  const TemplateDetailScreen({super.key, required this.templateId});
  final String templateId;
  @override
  State<TemplateDetailScreen> createState() => _TemplateDetailScreenState();
}

class _TemplateDetailScreenState extends State<TemplateDetailScreen> {
  late Future<Template> _future = Repo.templates.get(widget.templateId);
  void _reload() => setState(() => _future = Repo.templates.get(widget.templateId));

  Future<void> _rename(Template t) async {
    final name = TextEditingController(text: t.name);
    final description = TextEditingController(text: t.description);
    final saved = await openForm(
      context,
      FormPage(
        title: 'Edit template',
        fields: [TextFieldX(name, 'Name', required: true), TextFieldX(description, 'Description', maxLines: 3)],
        onSave: () => Repo.templates.update(t.id, {'name': name.text.trim(), 'description': nullIfEmpty(description.text)}),
      ),
    );
    if (saved) _reload();
  }

  Future<void> _delete(Template t) async {
    if (!await confirm(context, title: tx('Delete "{name}"?', {'name': t.name}), message: 'Racks using it as default will have no default template.')) return;
    if (!mounted) return;
    if (await runAction(context, () => Repo.templates.delete(t.id), success: 'Template deleted') && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final manage = AuthController.instance.user!.canManage;
    return FutureBuilder<Template>(
      future: _future,
      builder: (context, snap) {
        final t = snap.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(t?.name ?? 'Template', overflow: TextOverflow.ellipsis),
            actions: [
              if (t != null && manage)
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'rename') _rename(t);
                    if (v == 'delete') _delete(t);
                    if (v == 'duplicate') {
                      await runAction(context, () => Repo.duplicateTemplate(t.id), success: tx('Copy of "{name}" created', {'name': t.name}));
                    }
                  },
                  itemBuilder: (c) => const [
                    PopupMenuItem(value: 'rename', child: Text('Rename')),
                    PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
            ],
          ),
          body: snap.hasError
              ? EmptyView(icon: Icons.cloud_off_outlined, title: 'Could not load', message: '${snap.error}')
              : t == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(padding: const EdgeInsets.all(16), children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: const Color(0xFF2B2B2E), borderRadius: BorderRadius.circular(14)),
                        child: AspectRatio(
                          aspectRatio: t.width / t.height,
                          child: AuthImage('/templates/${t.id}/render.png', cacheKey: '${t.id}-${t.updatedAt?.millisecondsSinceEpoch}'),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('Preview with sample product data', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 12),
                      if (manage)
                        Card(
                          child: SwitchListTile(
                            title: const Text('Active'),
                            subtitle: const Text('Only active templates are chosen for labels automatically.'),
                            value: t.isActive,
                            onChanged: (v) async {
                              if (await runAction(context, () => Repo.templates.update(t.id, {'is_active': v}))) _reload();
                            },
                          ),
                        ),
                      if (manage)
                        Card(
                          child: SwitchListTile(
                            title: Text(tx('Default for {size}" labels', {'size': t.size})),
                            subtitle: const Text('Used for new labels of this size and labels set to Automatic.'),
                            value: t.isDefault,
                            onChanged: t.isActive || t.isDefault
                                ? (v) async {
                                    if (await runAction(context, () => Repo.setDefaultTemplate(t.id, v),
                                        success: v ? tx('"{name}" is now the default for {size}"', {'name': t.name, 'size': t.size}) : 'No longer the default')) {
                                      _reload();
                                    }
                                  }
                                : null,
                          ),
                        )
                      else if (t.isDefault)
                        Center(child: Pill('★ Default for this size', color: AppColors.warning)),
                      const SizedBox(height: 12),
                      SectionCard(
                        child: DetailRows([
                          ('Display', '${t.size}" · ${t.width}×${t.height} px'),
                          ('Colours', colorModes[t.colorMode] ?? t.colorMode),
                          ('Orientation', capitalize(t.orientation)),
                          ('Elements', '${t.elementCount}'),
                          ('Used by racks', '${t.rackCount}'),
                          ('Description', t.description),
                          ('Updated', formatDateTime(t.updatedAt)),
                        ]),
                      ),
                      const SizedBox(height: 12),
                      Text('To change the layout, open this template in the web app.',
                          textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                    ]),
        );
      },
    );
  }
}
