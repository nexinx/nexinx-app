import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/auth.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/repo.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/paged_list.dart';
import 'product_detail_screen.dart';
import 'product_form.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _list = PagedListController();
  String? _bound; // null | 'true' | 'false'

  Future<void> _create() async {
    if (await openProductForm(context) && mounted) {
      showOk(context, 'Product created');
      _list.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final manage = AuthController.instance.user!.canManage;
    return Scaffold(
      appBar: AppBar(title: const Text('Products')),
      floatingActionButton:
          manage ? FloatingActionButton.extended(onPressed: _create, icon: const Icon(Icons.add), label: const Text('New product')) : null,
      body: PagedList<Product>(
        controller: _list,
        filterKey: _bound,
        searchHint: 'Search name, SKU or barcode',
        filters: FilterChips(
          options: const {null: 'All', 'true': 'On labels', 'false': 'Not on labels'},
          value: _bound,
          onChanged: (v) => setState(() => _bound = v),
        ),
        emptyIcon: Icons.inventory_2_outlined,
        emptyTitle: 'No products yet',
        fetch: (page, search) => Repo.products.list(page: page, search: search, filters: {'bound': _bound}),
        itemBuilder: (c, p) => ProductCard(
          product: p,
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => ProductDetailScreen(productId: p.id)))
              .then((_) => _list.reload()),
        ),
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, this.onTap});
  final Product product;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = product;
    return ListCard(
      onTap: onTap,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 52,
          height: 52,
          color: AppColors.divider,
          child: p.images.isEmpty
              ? Icon(Icons.inventory_2_outlined, color: AppColors.hint)
              : AuthImage('/media/${p.images.first}', fit: BoxFit.cover, width: 52, height: 52),
        ),
      ),
      title: p.name,
      subtitle: [p.sku, p.category].whereType<String>().join(' · '),
      trailing: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(formatPrice(p.price, p.currency), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        if (p.oldPrice != null)
          Text(formatPrice(p.oldPrice, p.currency),
              style: TextStyle(color: AppColors.muted, decoration: TextDecoration.lineThrough, fontSize: 12)),
        const SizedBox(height: 4),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.tablet_android_outlined, size: 14, color: AppColors.muted),
          Text(' ${p.labelCount}', style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ]),
      ]),
    );
  }
}
