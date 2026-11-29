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
import '../racks/racks_screen.dart';
import '../../core/i18n.dart';

class AreasScreen extends StatefulWidget {
  const AreasScreen({super.key});
  @override
  State<AreasScreen> createState() => _AreasScreenState();
}

class _AreasScreenState extends State<AreasScreen> {
  final _list = PagedListController();
  bool get _manage => AuthController.instance.user!.canManage;

  Future<void> _edit([Area? area]) async {
    final name = TextEditingController(text: area?.name);
    final code = TextEditingController(text: area?.code);
    final location = TextEditingController(text: area?.location);
    final description = TextEditingController(text: area?.description);
    final saved = await openForm(
      context,
      FormPage(
        title: area == null ? 'New area' : 'Edit area',
        fields: [
          TextFieldX(name, 'Name', required: true, caps: TextCapitalization.words),
          TextFieldX(code, 'Code', required: true, hint: 'e.g. FRS', caps: TextCapitalization.characters, validator: validateCode),
          TextFieldX(location, 'Location', hint: 'e.g. Ground floor, north'),
          TextFieldX(description, 'Description', maxLines: 3),
        ],
        onSave: () async {
          final body = {
            'name': name.text.trim(),
            'code': code.text.trim(),
            'location': nullIfEmpty(location.text),
            'description': nullIfEmpty(description.text),
          };
          area == null ? await Repo.areas.create(body) : await Repo.areas.update(area.id, body);
        },
      ),
    );
    if (saved && mounted) {
      showOk(context, area == null ? 'Area created' : 'Area updated');
      _list.reload();
    }
  }

  Future<void> _delete(Area area) async {
    if (!await confirm(context, title: tx('Delete "{name}"?', {'name': area.name}), message: 'Areas that still have racks cannot be deleted.')) return;
    if (!mounted) return;
    if (await runAction(context, () => Repo.areas.delete(area.id), success: 'Area deleted')) _list.reload();
  }

  void _details(Area a) {
    showDetailsSheet<void>(context, title: a.name, subtitle: a.code, children: [
      DetailRows([
        ('Location', a.location),
        ('Racks', '${a.rackCount}'),
        ('Description', a.description),
        ('Created', formatDateTime(a.createdAt)),
      ]),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: () {
          Navigator.pop(context);
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RacksScreen(area: a)));
        },
        icon: const Icon(Icons.shelves),
        label: const Text('Show racks'),
      ),
      if (_manage) ...[
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _edit(a);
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
                _delete(a);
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
      appBar: AppBar(title: const Text('Areas')),
      floatingActionButton: _manage
          ? FloatingActionButton.extended(onPressed: () => _edit(), icon: const Icon(Icons.add), label: const Text('New area'))
          : null,
      body: PagedList<Area>(
        controller: _list,
        searchHint: 'Search areas',
        emptyIcon: Icons.share_location_rounded,
        emptyTitle: 'No areas yet',
        emptyMessage: 'Areas group racks, e.g. "Fresh produce".',
        fetch: (page, search) => Repo.areas.list(page: page, search: search),
        itemBuilder: (c, a) => ListCard(
          leading: const CircleAvatar(backgroundColor: Color(0x141473E6), child: Icon(Icons.place_outlined, color: AppColors.primary)),
          title: a.name,
          subtitle: [a.code, a.location].whereType<String>().join(' · '),
          trailing: Pill(tx('{n} racks', {'n': a.rackCount}), color: AppColors.teal),
          onTap: () => _details(a),
        ),
      ),
    );
  }
}
