import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/api.dart';
import '../../core/models.dart';
import '../../core/repo.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../labels/label_detail_screen.dart';
import '../labels/labels_screen.dart';
import '../products/product_detail_screen.dart';
import '../products/products_screen.dart';
import '../scan/scanner_page.dart';
import '../../core/i18n.dart';

/// One search box for products and labels (name, SKU, barcode, label ID).
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  String _query = '';
  List<Product> _products = const [];
  List<Label> _labels = const [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(v));
  }

  Future<void> _search(String v) async {
    final q = v.trim();
    setState(() {
      _query = q;
      _error = null;
    });
    if (q.isEmpty) {
      setState(() {
        _products = const [];
        _labels = const [];
      });
      return;
    }
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        Repo.products.list(search: q, pageSize: 10),
        Repo.labels.list(search: q, pageSize: 10),
      ]);
      if (!mounted || q != _query) return;
      setState(() {
        _products = (results[0] as PageResult<Product>).items;
        _labels = (results[1] as PageResult<Label>).items;
      });
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _scan() async {
    final code = await scanCode(context, title: 'Scan a product or label');
    if (code == null) return;
    _ctrl.text = code;
    _search(code);
  }

  void _open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen)).then((_) => _search(_query));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 110), children: [
        TextField(
          controller: _ctrl,
          onChanged: _onChanged,
          textInputAction: TextInputAction.search,
          onSubmitted: _search,
          decoration: InputDecoration(
            hintText: tx('Product, SKU, barcode or label ID'),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(tooltip: tx('Scan'), icon: const Icon(Icons.qr_code_scanner), onPressed: _scan),
          ),
        ),
        const SizedBox(height: 12),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) Text(_error!, style: const TextStyle(color: AppColors.danger)),
        if (_query.isEmpty)
          const EmptyView(icon: Icons.search, title: 'Find anything', message: 'Type or scan a product or label.')
        else if (!_loading && _products.isEmpty && _labels.isEmpty && _error == null)
          const EmptyView(icon: Icons.search_off, title: 'No matches', message: 'Try a different search.')
        else ...[
          if (_products.isNotEmpty) ...[
            _Header('Products', onMore: () => _open(const ProductsScreen())),
            for (final p in _products)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ProductCard(product: p, onTap: () => _open(ProductDetailScreen(productId: p.id))),
              ),
          ],
          if (_labels.isNotEmpty) ...[
            _Header('Labels', onMore: () => _open(const LabelsScreen())),
            for (final l in _labels)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: LabelCard(label: l, onTap: () => _open(LabelDetailScreen(labelId: l.id))),
              ),
          ],
        ],
      ]),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text, {required this.onMore});
  final String text;
  final VoidCallback onMore;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 8),
        child: Row(children: [
          Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const Spacer(),
          TextButton(onPressed: onMore, child: const Text('See all')),
        ]),
      );
}
