import 'dart:convert';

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

class StationsScreen extends StatefulWidget {
  const StationsScreen({super.key});
  @override
  State<StationsScreen> createState() => _StationsScreenState();
}

class _StationsScreenState extends State<StationsScreen> {
  final _list = PagedListController();
  String? _online;
  late Future<MqttStatus> _mqtt = Repo.mqtt();
  bool get _manage => AuthController.instance.user!.canManage;

  Future<void> _edit([Station? s]) async {
    List<Area> areas;
    try {
      areas = await Repo.areas.all();
    } catch (e) {
      if (mounted) showError(context, e);
      return;
    }
    if (!mounted) return;
    final code = TextEditingController(text: s?.code);
    final name = TextEditingController(text: s?.name);
    final notes = TextEditingController(text: s?.notes);
    String? areaId = s?.area?.id;
    var enabled = s?.isEnabled ?? true;
    final saved = await openForm(
      context,
      FormPage(
        title: s == null ? 'Add base station' : 'Edit base station',
        fields: [
          if (s == null)
            TextFieldX(code, 'Station ID', required: true, hint: 'The ID printed on the device', caps: TextCapitalization.characters,
                validator: (v) => v != null && RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(v.trim()) ? null : 'Letters, digits, - and _'),
          TextFieldX(name, 'Name', required: true),
          DropdownButtonFormField<String?>(
            initialValue: areaId,
            isExpanded: true,
            decoration: InputDecoration(labelText: tx('Area')),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('No area')),
              for (final a in areas) DropdownMenuItem<String?>(value: a.id, child: Text(a.name)),
            ],
            onChanged: (v) => areaId = v,
          ),
          StatefulBuilder(
            builder: (c, set) => Card(
              child: SwitchListTile(
                title: const Text('Enabled'),
                subtitle: const Text('Disabled stations get no label updates.'),
                value: enabled,
                onChanged: (v) => set(() => enabled = v),
              ),
            ),
          ),
          TextFieldX(notes, 'Notes', maxLines: 3),
        ],
        onSave: () async {
          final body = {'name': name.text.trim(), 'area_id': areaId, 'is_enabled': enabled, 'notes': nullIfEmpty(notes.text)};
          s == null ? await Repo.stations.create({...body, 'code': code.text.trim()}) : await Repo.stations.update(s.id, body);
        },
      ),
    );
    if (saved && mounted) {
      showOk(context, s == null ? 'Base station added' : 'Base station updated');
      _list.reload();
    }
  }

  Future<void> _delete(Station s) async {
    if (!await confirm(context,
        title: tx('Delete "{name}"?', {'name': s.name}),
        message: 'Its labels switch to automatic station selection. If it is still online it registers again on its next heartbeat.')) {
      return;
    }
    if (!mounted) return;
    if (await runAction(context, () => Repo.stations.delete(s.id), success: 'Base station deleted')) _list.reload();
  }

  void _details(Station s) {
    showDetailsSheet<void>(context, title: s.name, subtitle: s.code, children: [
      Align(alignment: Alignment.centerLeft, child: _OnlinePill(s)),
      const SizedBox(height: 8),
      DetailRows([
        ('Area', s.area?.name),
        ('Labels', '${s.labelCount}'),
        ('Last seen', s.lastSeenAt == null ? 'Never' : '${formatDateTime(s.lastSeenAt)} (${timeAgo(s.lastSeenAt)})'),
        ('Notes', s.notes),
        ('Last message', s.lastMessage),
      ]),
      if (s.lastHeartbeat != null) ...[
        const SizedBox(height: 8),
        const Text('Last heartbeat', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.divider, borderRadius: BorderRadius.circular(8)),
          child: Text(const JsonEncoder.withIndent('  ').convert(s.lastHeartbeat),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
        ),
      ],
      if (_manage) ...[
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _edit(s);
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
                _delete(s);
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
      appBar: AppBar(title: const Text('Base stations')),
      floatingActionButton: _manage
          ? FloatingActionButton.extended(onPressed: () => _edit(), icon: const Icon(Icons.add), label: const Text('Add'))
          : null,
      body: Column(children: [
        FutureBuilder<MqttStatus>(
          future: _mqtt,
          builder: (c, snap) {
            final m = snap.data;
            if (m == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Card(
                color: m.ok ? AppColors.success.withValues(alpha: 0.14) : AppColors.warning.withValues(alpha: 0.14),
                child: ListTile(
                  leading: Icon(m.ok ? Icons.check_circle : Icons.warning_amber_rounded, color: m.ok ? AppColors.success : AppColors.warning),
                  title: Text(m.ok ? 'Connected to the MQTT broker' : (m.workerRunning ? 'Broker not reachable' : 'ESL worker is not running')),
                  subtitle: m.ok ? const Text('Label updates are delivered.') : Text(m.lastError ?? 'Label updates wait until it is back.'),
                ),
              ),
            );
          },
        ),
        Expanded(
          child: PagedList<Station>(
            controller: _list,
            filterKey: _online,
            searchHint: 'Search stations',
            filters: FilterChips(
              options: const {null: 'All', 'true': 'Online', 'false': 'Offline'},
              value: _online,
              onChanged: (v) => setState(() => _online = v),
            ),
            emptyIcon: Icons.cell_tower_rounded,
            emptyTitle: 'No base stations yet',
            emptyMessage: 'Point a base station at the MQTT broker. It appears here with its first heartbeat.',
            fetch: (page, search) {
              if (page == 1) _mqtt = Repo.mqtt();
              return Repo.stations.list(page: page, search: search, filters: {'online': _online});
            },
            itemBuilder: (c, s) => ListCard(
              leading: CircleAvatar(
                backgroundColor: (s.online ? AppColors.success : AppColors.muted).withValues(alpha: 0.12),
                child: Icon(Icons.cell_tower_rounded, color: s.online ? AppColors.success : AppColors.muted),
              ),
              title: s.name,
              subtitle: tx('{code} · {n} labels · seen {when}', {'code': s.code, 'n': s.labelCount, 'when': timeAgo(s.lastSeenAt)}),
              trailing: _OnlinePill(s),
              onTap: () => _details(s),
            ),
          ),
        ),
      ]),
    );
  }
}

class _OnlinePill extends StatelessWidget {
  const _OnlinePill(this.s);
  final Station s;
  @override
  Widget build(BuildContext context) {
    if (!s.isEnabled) return const Pill('Disabled');
    return Pill(s.online ? 'Online' : 'Offline', color: s.online ? AppColors.success : AppColors.muted, dot: true);
  }
}
