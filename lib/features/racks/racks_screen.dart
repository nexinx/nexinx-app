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
import '../labels/label_detail_screen.dart';
import '../../core/i18n.dart';

final _statusColors = {'active': AppColors.success, 'maintenance': AppColors.warning, 'offline': AppColors.muted};

class RacksScreen extends StatefulWidget {
  const RacksScreen({super.key, this.area});
  final Area? area; // show only this area's racks
  @override
  State<RacksScreen> createState() => _RacksScreenState();
}

class _RacksScreenState extends State<RacksScreen> {
  final _list = PagedListController();
  String? _status;
  bool get _manage => AuthController.instance.user!.canManage;

  Future<void> _edit([Rack? rack]) async {
    List<Area> areas;
    List<Template> templates;
    try {
      areas = await Repo.areas.all();
      templates = await Repo.templates.all(filters: {'is_active': true});
    } catch (e) {
      if (mounted) showError(context, e);
      return;
    }
    if (!mounted) return;
    if (areas.isEmpty) return showError(context, 'Create an area first.');
    final name = TextEditingController(text: rack?.name);
    final code = TextEditingController(text: rack?.code);
    final levels = TextEditingController(text: '${rack?.levels ?? 4}');
    final slots = TextEditingController(text: '${rack?.slotsPerLevel ?? 10}');
    final description = TextEditingController(text: rack?.description);
    var areaId = rack?.areaId ?? widget.area?.id ?? areas.first.id;
    String? templateId = rack?.defaultTemplate?.id;
    var status = rack?.status ?? 'active';
    String? number(String? v, int max) {
      final n = int.tryParse(v ?? '');
      return n == null || n < 1 || n > max ? '1 – $max' : null;
    }

    final saved = await openForm(
      context,
      FormPage(
        title: rack == null ? 'New rack' : 'Edit rack',
        fields: [
          TextFieldX(name, 'Name', required: true),
          TextFieldX(code, 'Code', required: true, caps: TextCapitalization.characters, validator: validateCode),
          DropdownButtonFormField<String>(
            initialValue: areaId,
            isExpanded: true,
            decoration: InputDecoration(labelText: tx('Area *')),
            items: [for (final a in areas) DropdownMenuItem(value: a.id, child: Text(a.name))],
            onChanged: (v) => areaId = v ?? areaId,
          ),
          Row(children: [
            Expanded(child: TextFieldX(levels, 'Levels', keyboard: TextInputType.number, validator: (v) => number(v, 50))),
            const SizedBox(width: 10),
            Expanded(child: TextFieldX(slots, 'Slots per level', keyboard: TextInputType.number, validator: (v) => number(v, 200))),
          ]),
          DropdownButtonFormField<String?>(
            initialValue: templateId,
            isExpanded: true,
            decoration: InputDecoration(labelText: tx('Default template')),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('None')),
              for (final t in templates) DropdownMenuItem<String?>(value: t.id, child: Text('${t.name} (${t.size}")')),
            ],
            onChanged: (v) => templateId = v,
          ),
          DropdownButtonFormField<String>(
            initialValue: status,
            decoration: InputDecoration(labelText: tx('Status')),
            items: [for (final s in rackStatuses) DropdownMenuItem(value: s, child: Text(capitalize(s)))],
            onChanged: (v) => status = v ?? status,
          ),
          TextFieldX(description, 'Description', maxLines: 3),
        ],
        onSave: () async {
          final body = {
            'name': name.text.trim(),
            'code': code.text.trim(),
            'area_id': areaId,
            'default_template_id': templateId,
            'levels': int.parse(levels.text),
            'slots_per_level': int.parse(slots.text),
            'status': status,
            'description': nullIfEmpty(description.text),
          };
          rack == null ? await Repo.racks.create(body) : await Repo.racks.update(rack.id, body);
        },
      ),
    );
    if (saved && mounted) {
      showOk(context, rack == null ? 'Rack created' : 'Rack updated');
      _list.reload();
    }
  }

  Future<void> _delete(Rack r) async {
    if (!await confirm(context, title: tx('Delete "{name}"?', {'name': r.name}), message: 'Labels on this rack keep their products but lose their location.')) {
      return;
    }
    if (!mounted) return;
    if (await runAction(context, () => Repo.racks.delete(r.id), success: 'Rack deleted')) _list.reload();
  }

  void _details(Rack r) {
    showDetailsSheet<void>(context, title: r.name, subtitle: r.code, children: [
      Align(alignment: Alignment.centerLeft, child: Pill(capitalize(r.status), color: _statusColors[r.status] ?? AppColors.muted, dot: true)),
      const SizedBox(height: 8),
      DetailRows([
        ('Area', r.area?.name),
        ('Levels × slots', '${r.levels} × ${r.slotsPerLevel}'),
        ('Capacity', '${r.capacity}'),
        ('Default template', r.defaultTemplate?.name),
        ('Description', r.description),
      ]),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: () {
          Navigator.pop(context);
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RackSlotsScreen(rack: r)));
        },
        icon: const Icon(Icons.grid_on),
        label: const Text('View slots'),
      ),
      if (_manage) ...[
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _edit(r);
              },
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: () {
                Navigator.pop(context);
                _delete(r);
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete'),
            ),
          ),
        ]),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.area == null ? 'Racks' : tx('Racks · {name}', {'name': widget.area!.name}))),
      floatingActionButton: _manage
          ? FloatingActionButton.extended(onPressed: () => _edit(), icon: const Icon(Icons.add), label: const Text('New rack'))
          : null,
      body: PagedList<Rack>(
        controller: _list,
        filterKey: _status,
        searchHint: 'Search racks',
        filters: FilterChips(
          options: {null: 'All', for (final s in rackStatuses) s: capitalize(s)},
          value: _status,
          onChanged: (v) => setState(() => _status = v),
        ),
        emptyIcon: Icons.shelves,
        emptyTitle: 'No racks yet',
        fetch: (page, search) =>
            Repo.racks.list(page: page, search: search, filters: {'status': _status, 'area_id': widget.area?.id}),
        itemBuilder: (c, r) => ListCard(
          leading: const CircleAvatar(backgroundColor: Color(0x141E9E7A), child: Icon(Icons.shelves, color: AppColors.teal)),
          title: r.name,
          subtitle: '${r.code} · ${r.area?.name ?? ''} · ${r.levels}×${r.slotsPerLevel}',
          trailing: Pill(capitalize(r.status), color: _statusColors[r.status] ?? AppColors.muted, dot: true),
          onTap: () => _details(r),
        ),
      ),
    );
  }
}

/// Shelf grid: each cell is a slot, coloured by the status of the label in it.
class RackSlotsScreen extends StatefulWidget {
  const RackSlotsScreen({super.key, required this.rack});
  final Rack rack;
  @override
  State<RackSlotsScreen> createState() => _RackSlotsScreenState();
}

class _RackSlotsScreenState extends State<RackSlotsScreen> {
  late Future<List<SlotCell>> _cells = Repo.rackSlots(widget.rack.id);

  @override
  Widget build(BuildContext context) {
    final r = widget.rack;
    return Scaffold(
      appBar: AppBar(title: Text(r.name)),
      body: FutureBuilder<List<SlotCell>>(
        future: _cells,
        builder: (context, snap) {
          if (snap.hasError) return EmptyView(icon: Icons.cloud_off_outlined, title: 'Could not load', message: '${snap.error}');
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final byPos = {for (final c in snap.data!) '${c.level}-${c.slot}': c.label};
          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _cells = Repo.rackSlots(r.id));
              await _cells;
            },
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Wrap(spacing: 12, runSpacing: 6, children: [
                for (final e in labelStatusText.entries)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 10, height: 10, color: labelStatusColors[e.key]),
                    const SizedBox(width: 4),
                    Text(e.value, style: const TextStyle(fontSize: 12)),
                  ]),
              ]),
              const SizedBox(height: 12),
              for (var level = r.levels; level >= 1; level--) ...[
                Text(tx('Level {n}', {'n': level}), style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.muted)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (var slot = 1; slot <= r.slotsPerLevel; slot++) _cell(level, slot, byPos['$level-$slot']),
                ]),
                const SizedBox(height: 14),
              ],
            ]),
          );
        },
      ),
    );
  }

  Widget _cell(int level, int slot, Label? label) {
    final color = label == null ? AppColors.border : labelStatusColors[label.status] ?? AppColors.muted;
    return InkWell(
      onTap: label == null
          ? null
          : () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => LabelDetailScreen(labelId: label.id)))
              .then((_) => setState(() => _cells = Repo.rackSlots(widget.rack.id))),
      child: Tooltip(
        message: label == null ? tx('Slot {n}: empty', {'n': slot}) : '${label.tagId}: ${label.product?.name ?? tx('not assigned')}',
        child: Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: label == null ? AppColors.surface : color.withValues(alpha: 0.15),
            border: Border.all(color: color, width: 1.4),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text('$slot', style: TextStyle(fontWeight: FontWeight.w600, color: label == null ? AppColors.hint : color)),
        ),
      ),
    );
  }
}
