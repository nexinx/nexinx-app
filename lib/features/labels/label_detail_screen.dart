import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/auth.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/repo.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/paged_list.dart';
import '../../widgets/template_picker.dart';
import '../products/products_screen.dart';
import '../../core/i18n.dart';

class LabelDetailScreen extends StatefulWidget {
  const LabelDetailScreen({super.key, required this.labelId});
  final String labelId;
  @override
  State<LabelDetailScreen> createState() => _LabelDetailScreenState();
}

class _LabelDetailScreenState extends State<LabelDetailScreen> {
  late Future<Label> _future = Repo.labels.get(widget.labelId);
  Timer? _poll;

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  void _reload() => setState(() => _future = Repo.labels.get(widget.labelId));

  /// While an update is on its way, check every 3 s until the station confirms it.
  void _watch(Label l) {
    _poll?.cancel();
    if (l.status == 'pending') _poll = Timer(const Duration(seconds: 3), _reload);
  }

  Future<void> _assign(Label l) async {
    final product = await Navigator.of(context).push<Product>(MaterialPageRoute(builder: (_) => const _ProductPicker()));
    if (product == null || !mounted) return;
    if (await runAction(context, () async {
      final r = await Repo.bind(l.id, product.id);
      if (mounted) showOk(context, r.message);
    })) {
      _reload();
    }
  }

  /// Show this label with another design (or Automatic); it is re-sent right away.
  Future<void> _changeTemplate(Label l) async {
    final choice = await pickTemplate(context, size: l.size, currentId: l.template?.id);
    if (choice == null || choice.id == l.template?.id || !mounted) return;
    if (await runAction(context, () => Repo.labels.update(l.id, {'template_id': choice.id}),
        success: tx('Label {tag} uses the new template', {'tag': l.tagId}))) {
      _reload();
    }
  }

  Future<void> _delete(Label l) async {
    if (!await confirm(context, title: tx('Delete label {tag}?', {'tag': l.tagId}), message: 'It is removed from the platform. Scan it again to re-register.')) {
      return;
    }
    if (!mounted) return;
    if (await runAction(context, () => Repo.labels.delete(l.id), success: 'Label deleted') && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final manage = AuthController.instance.user!.canManage;
    return FutureBuilder<Label>(
      future: _future,
      builder: (context, snap) {
        final l = snap.data;
        if (l != null) _watch(l);
        return Scaffold(
          appBar: AppBar(
            title: Text(l?.tagId ?? 'Label', style: const TextStyle(fontFamily: 'monospace')),
            actions: [
              if (l != null && manage) IconButton(tooltip: tx('Delete'), icon: const Icon(Icons.delete_outline), onPressed: () => _delete(l)),
            ],
          ),
          body: snap.hasError
              ? EmptyView(icon: Icons.cloud_off_outlined, title: 'Could not load', message: '${snap.error}')
              : l == null
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: () async {
                        _reload();
                        await _future;
                      },
                      child: ListView(padding: const EdgeInsets.all(16), children: [
                        // What the label shows, rendered by the server.
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: const Color(0xFF2B2B2E), borderRadius: BorderRadius.circular(14)),
                          child: AspectRatio(
                            aspectRatio: 296 / 128,
                            child: AuthImage('/labels/${l.id}/preview.png', cacheKey: '${l.id}-${l.updatedAt?.millisecondsSinceEpoch}'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(children: [
                          LabelStatusPill(l.status),
                          const Spacer(),
                          Text(l.lastSyncedAt == null ? 'Never delivered' : tx('Delivered {when}', {'when': timeAgo(l.lastSyncedAt)}),
                              style: TextStyle(color: AppColors.muted)),
                        ]),
                        if (l.lastError != null) ...[
                          const SizedBox(height: 8),
                          Text(l.lastError!, style: const TextStyle(color: AppColors.danger)),
                        ],
                        if (manage) ...[
                          const SizedBox(height: 14),
                          Row(children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _assign(l),
                                icon: const Icon(Icons.inventory_2_outlined),
                                label: Text(l.product == null ? 'Assign' : 'Change'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  if (await runAction(context, () => Repo.push(l.id), success: 'Update queued')) _reload();
                                },
                                icon: const Icon(Icons.send_outlined),
                                label: const Text('Send again'),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () => _changeTemplate(l),
                            icon: const Icon(Icons.grid_view_rounded),
                            label: Text(l.template == null ? 'Template: Automatic' : tx('Template: {name}', {'name': l.template!.name})),
                          ),
                          if (l.product != null)
                            TextButton.icon(
                              onPressed: () async {
                                if (await runAction(context, () => Repo.unbind(l.id), success: tx('{tag} unassigned', {'tag': l.tagId}))) _reload();
                              },
                              icon: const Icon(Icons.link_off),
                              label: const Text('Unassign product'),
                            ),
                        ],
                        const SizedBox(height: 8),
                        SectionCard(
                          child: DetailRows([
                            ('Product', l.product == null ? 'Not assigned' : '${l.product!.name} (${formatPrice(l.product!.price, l.product!.currency)})'),
                            ('Template', l.template?.name ?? 'Automatic'),
                            ('Location', l.location),
                            ('Base station', l.station?.name ?? 'Automatic'),
                            ('Display', '${l.size}" · ${colorModes[l.colorMode] ?? l.colorMode}'),
                            if (l.batteryVoltage != null)
                              ('Battery', '${l.batteryVoltage!.toStringAsFixed(1)} V${l.lowBattery ? ' (low: replace soon)' : ''}'),
                            if (l.temperature != null) ('Temperature', '${l.temperature} °C'),
                            if (l.rfPower != null)
                              ('Signal', '${l.rfPower} dBm (${l.rfPower! >= -70 ? 'good' : l.rfPower! >= -85 ? 'fair' : 'weak'})'),
                            ('Health reported', l.statusReportedAt == null ? 'With the next update' : timeAgo(l.statusReportedAt)),
                            ('Last sent', formatDateTime(l.lastPushedAt)),
                            ('Notes', l.notes),
                          ]),
                        ),
                      ]),
                    ),
        );
      },
    );
  }
}

/// Pick a product to show on a label.
class _ProductPicker extends StatelessWidget {
  const _ProductPicker();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose product')),
      body: PagedList<Product>(
        searchHint: 'Search name, SKU or barcode',
        emptyIcon: Icons.inventory_2_outlined,
        emptyTitle: 'No products',
        fetch: (page, search) => Repo.products.list(page: page, search: search),
        itemBuilder: (c, p) => ProductCard(product: p, onTap: () => Navigator.of(context).pop(p)),
      ),
    );
  }
}
