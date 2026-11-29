import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/auth.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/repo.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/paged_list.dart';
import '../scan/scan_screen.dart';
import 'label_detail_screen.dart';
import '../../core/i18n.dart';

class LabelsScreen extends StatefulWidget {
  const LabelsScreen({super.key, this.initialStatus, this.product});
  final String? initialStatus;
  final Product? product; // only labels showing this product
  @override
  State<LabelsScreen> createState() => _LabelsScreenState();
}

class _LabelsScreenState extends State<LabelsScreen> {
  final _list = PagedListController();
  late String? _status = widget.initialStatus;

  @override
  Widget build(BuildContext context) {
    final manage = AuthController.instance.user!.canManage;
    return Scaffold(
      appBar: AppBar(title: Text(widget.product == null ? 'Labels' : tx('Labels · {name}', {'name': widget.product!.name}))),
      floatingActionButton: manage
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const ScanScreen()))
                  .then((_) => _list.reload()),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Scan & assign'),
            )
          : null,
      body: PagedList<Label>(
        controller: _list,
        filterKey: _status,
        searchHint: 'Search label ID or product',
        filters: FilterChips(
          options: {null: 'All', for (final e in labelStatusText.entries) e.key: e.value, 'low_battery': 'Low battery'},
          value: _status,
          onChanged: (v) => setState(() => _status = v),
        ),
        emptyIcon: Icons.tablet_android_outlined,
        emptyTitle: 'No labels',
        emptyMessage: 'Scan a label and a product to register and assign it.',
        fetch: (page, search) =>
            Repo.labels.list(page: page, search: search, filters: {
              if (_status == 'low_battery') 'low_battery': true else 'status': _status,
              'product_id': widget.product?.id,
            }),
        itemBuilder: (c, l) => LabelCard(
          label: l,
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => LabelDetailScreen(labelId: l.id)))
              .then((_) => _list.reload()),
        ),
      ),
    );
  }
}

class LabelCard extends StatelessWidget {
  const LabelCard({super.key, required this.label, this.onTap});
  final Label label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = label;
    return ListCard(
      onTap: onTap,
      leading: const CircleAvatar(
        backgroundColor: Color(0x141473E6),
        child: RotatedBox(quarterTurns: 1, child: Icon(Icons.tablet_android_outlined, color: AppColors.primary)),
      ),
      title: l.product?.name ?? 'Not assigned',
      subtitle: [
        l.tagId,
        '${l.size}"',
        if (l.product != null) formatPrice(l.product!.price, l.product!.currency),
        if (l.rackName != null) l.location,
      ].join(' · '),
      trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        LabelStatusPill(l.status),
        if (l.batteryVoltage != null) ...[
          const SizedBox(height: 4),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(l.lowBattery ? Icons.battery_alert : Icons.battery_full,
                size: 16, color: l.lowBattery ? AppColors.danger : AppColors.success),
            Text(' ${l.batteryVoltage!.toStringAsFixed(1)} V', style: TextStyle(fontSize: 12, color: AppColors.muted)),
          ]),
        ],
      ]),
    );
  }
}
