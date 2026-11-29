import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/auth.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/repo.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../labels/labels_screen.dart';
import 'product_form.dart';
import '../../core/i18n.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});
  final String productId;
  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late Future<Product> _future = Repo.products.get(widget.productId);

  void _reload() => setState(() => _future = Repo.products.get(widget.productId));

  Future<void> _edit(Product p) async {
    if (await openProductForm(context, product: p) && mounted) {
      showOk(context, p.labelCount > 0 ? 'Product updated. Its labels are being updated.' : 'Product updated');
      _reload();
    }
  }

  Future<void> _delete(Product p) async {
    if (!await confirm(context,
        title: tx('Delete "{name}"?', {'name': p.name}),
        message: p.labelCount > 0 ? tx('Its {n} label(s) will be unassigned.', {'n': p.labelCount}) : null)) {
      return;
    }
    if (!mounted) return;
    if (await runAction(context, () => Repo.products.delete(p.id), success: 'Product deleted') && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final manage = AuthController.instance.user!.canManage;
    return FutureBuilder<Product>(
      future: _future,
      builder: (context, snap) {
        final p = snap.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(p?.name ?? 'Product', overflow: TextOverflow.ellipsis),
            actions: [
              if (p != null && manage) ...[
                IconButton(tooltip: tx('Edit'), icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(p)),
                IconButton(tooltip: tx('Delete'), icon: const Icon(Icons.delete_outline), onPressed: () => _delete(p)),
              ],
            ],
          ),
          body: snap.hasError
              ? EmptyView(icon: Icons.cloud_off_outlined, title: 'Could not load', message: '${snap.error}')
              : p == null
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: () async {
                        _reload();
                        await _future;
                      },
                      child: ListView(padding: const EdgeInsets.all(16), children: [
                        if (p.images.isNotEmpty) ...[
                          SizedBox(
                            height: 200,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: p.images.length,
                              separatorBuilder: (_, _) => const SizedBox(width: 10),
                              itemBuilder: (c, i) => ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  color: Colors.white,
                                  width: 200,
                                  child: AuthImage('/media/${p.images[i]}', fit: BoxFit.contain),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        SectionCard(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                              Text(formatPrice(p.price, p.currency),
                                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.navy)),
                              const SizedBox(width: 10),
                              if (p.oldPrice != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(formatPrice(p.oldPrice, p.currency),
                                      style: TextStyle(
                                          color: AppColors.muted, decoration: TextDecoration.lineThrough, fontSize: 16)),
                                ),
                              const Spacer(),
                              if (p.promo != null) Pill(p.promo!, color: AppColors.danger),
                            ]),
                            if (p.unitPrice != null) Text(p.unitPrice!, style: TextStyle(color: AppColors.muted)),
                            if (p.barcode != null) ...[
                              const SizedBox(height: 14),
                              _Barcode(p.barcode!),
                            ],
                          ]),
                        ),
                        const SizedBox(height: 12),
                        SectionCard(
                          child: DetailRows([
                            ('SKU', p.sku),
                            ('Category', p.category),
                            ('Unit', p.unit),
                            ('Origin', p.origin),
                            ('Link', p.url),
                            ('Description', p.description),
                            ('Scheduled changes', p.pendingChanges > 0 ? '${p.pendingChanges}' : null),
                            ('Updated', formatDateTime(p.updatedAt)),
                          ]),
                        ),
                        const SizedBox(height: 12),
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.tablet_android_outlined, color: AppColors.primary),
                            title: Text(tx('{n} label(s) show this product', {'n': p.labelCount})),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context)
                                .push(MaterialPageRoute<void>(builder: (_) => LabelsScreen(product: p)))
                                .then((_) => _reload()),
                          ),
                        ),
                      ]),
                    ),
        );
      },
    );
  }
}

/// EAN-13 / EAN-8 / UPC-A when the digits fit, otherwise Code 128.
class _Barcode extends StatelessWidget {
  const _Barcode(this.value);
  final String value;

  @override
  Widget build(BuildContext context) {
    final digits = RegExp(r'^\d+$').hasMatch(value);
    final type = digits && value.length == 13
        ? Barcode.ean13()
        : digits && value.length == 8
            ? Barcode.ean8()
            : digits && value.length == 12
                ? Barcode.upcA()
                : Barcode.code128();
    return Container(
      color: Colors.white,
      height: 90,
      child: BarcodeWidget(
        barcode: type,
        data: value,
        drawText: true,
        style: const TextStyle(fontSize: 14, letterSpacing: 2),
        errorBuilder: (c, e) => Text(value, style: const TextStyle(fontFamily: 'monospace', fontSize: 16)),
      ),
    );
  }
}
