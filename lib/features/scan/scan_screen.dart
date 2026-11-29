import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/api.dart';
import '../../core/auth.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/repo.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/template_picker.dart';
import 'scanner_page.dart';
import '../../core/i18n.dart';

/// Scan a label, scan a product, optionally pick its rack slot, and assign.
/// The API registers new labels on the fly and sends the image right away.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  String? _tag;
  Label? _label; // null with a _tag means a new label
  bool _lookingUpLabel = false;
  String _size = '2.9';
  String _colorMode = 'bwr';

  Product? _product;
  TemplateChoice? _template; // null = Automatic (the label keeps its template, else the default)
  bool _lookingUpProduct = false;

  List<Rack>? _racks;
  Rack? _rack;
  int? _level;
  int? _slot;

  bool _busy = false;
  String? _result;
  String? _error;

  bool get _canManage => AuthController.instance.user?.canManage ?? false;

  @override
  void initState() {
    super.initState();
    Repo.racks.all().then((r) {
      if (mounted) setState(() => _racks = r);
    }).catchError((_) {
      if (mounted) setState(() => _racks = const []);
    });
    // Start straight with the label.
    WidgetsBinding.instance.addPostFrameCallback((_) => _scanLabel());
  }

  Future<void> _scanLabel() async {
    final code = await scanCode(context, title: 'Scan the label');
    if (code == null || !mounted) return;
    setState(() {
      _tag = code.toUpperCase().replaceAll(RegExp('[:\\-\\s]'), '');
      _label = null;
      _template = null; // the choice depends on the label's size
      _lookingUpLabel = true;
      _result = null;
      _error = null;
    });
    try {
      final label = await Repo.lookupLabel(_tag!);
      if (!mounted) return;
      setState(() {
        _label = label;
        if (label != null) {
          _size = label.size;
          _colorMode = label.colorMode;
        }
      });
      if (_product == null) _scanProduct();
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _lookingUpLabel = false);
    }
  }

  Future<void> _scanProduct() async {
    final code = await scanCode(context, title: 'Scan the product barcode');
    if (code == null || !mounted) return;
    setState(() {
      _lookingUpProduct = true;
      _error = null;
    });
    try {
      final p = await Repo.lookupProduct(code);
      if (!mounted) return;
      setState(() {
        _product = p;
        if (p == null) _error = tx('No product with barcode or SKU "{code}". Add it under Products first.', {'code': code});
      });
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _lookingUpProduct = false);
    }
  }

  Future<void> _assign() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await Repo.scanBind({
        'tag_id': _tag,
        'product_id': _product!.id,
        if (_label == null) 'size': _size,
        if (_label == null) 'color_mode': _colorMode,
        if (_template?.id != null) 'template_id': _template!.id,
        if (_rack != null) 'rack_id': _rack!.id,
        if (_rack != null && _level != null) 'level': _level,
        if (_rack != null && _level != null && _slot != null) 'slot': _slot,
      });
      if (mounted) setState(() => _result = r.message);
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _next() {
    setState(() {
      _tag = null;
      _label = null;
      _product = null;
      _result = null;
      _error = null;
      if (_rack != null && _slot != null && _slot! < _rack!.slotsPerLevel) _slot = _slot! + 1; // next slot on the shelf
    });
    _scanLabel();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan & assign')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (!_canManage)
          const SectionCard(
            child: Text('You can look labels up, but assigning products needs the Manager or Admin role.',
                style: TextStyle(color: AppColors.warning)),
          ),
        if (_result != null) ...[
          Card(
            color: AppColors.success.withValues(alpha: 0.14),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                const Icon(Icons.check_circle, color: AppColors.success, size: 32),
                const SizedBox(width: 12),
                Expanded(child: Text(_result!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: _next, icon: const Icon(Icons.qr_code_scanner), label: const Text('Scan next label')),
          const SizedBox(height: 16),
        ],
        if (_error != null) ...[
          Card(
            color: AppColors.danger.withValues(alpha: 0.12),
            child: Padding(padding: const EdgeInsets.all(14), child: Text(_error!, style: const TextStyle(color: AppColors.danger))),
          ),
          const SizedBox(height: 12),
        ],
        _Step(
          number: 1,
          title: 'Label',
          done: _tag != null,
          action: OutlinedButton.icon(
            onPressed: _scanLabel,
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(_tag == null ? 'Scan label' : 'Rescan'),
          ),
          child: _tag == null
              ? Text('Scan the barcode on the back of the label.', style: TextStyle(color: AppColors.muted))
              : _lookingUpLabel
                  ? const LinearProgressIndicator()
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_tag!, style: const TextStyle(fontFamily: 'monospace', fontSize: 18, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      if (_label != null) ...[
                        Row(children: [
                          LabelStatusPill(_label!.status),
                          const SizedBox(width: 8),
                          Text('${_label!.size}" · ${_label!.colorMode.toUpperCase()}', style: TextStyle(color: AppColors.muted)),
                        ]),
                        if (_label!.product != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(tx('Now shows: {name}', {'name': _label!.product!.name}), style: TextStyle(color: AppColors.muted)),
                          ),
                      ] else ...[
                        const Text('New label: it is registered when you assign it.', style: TextStyle(color: AppColors.primary)),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _size,
                              decoration: InputDecoration(labelText: tx('Display size')),
                              items: [for (final s in labelSizes) DropdownMenuItem(value: s, child: Text('$s"'))],
                              onChanged: (v) => setState(() => _size = v ?? _size),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _colorMode,
                              decoration: InputDecoration(labelText: tx('Colours')),
                              items: [for (final e in colorModes.entries) DropdownMenuItem(value: e.key, child: Text(e.key.toUpperCase()))],
                              onChanged: (v) => setState(() => _colorMode = v ?? _colorMode),
                            ),
                          ),
                        ]),
                      ],
                    ]),
        ),
        const SizedBox(height: 12),
        _Step(
          number: 2,
          title: 'Product',
          done: _product != null,
          action: OutlinedButton.icon(
            onPressed: _scanProduct,
            icon: const Icon(Icons.barcode_reader),
            label: Text(_product == null ? 'Scan product' : 'Rescan'),
          ),
          child: _lookingUpProduct
              ? const LinearProgressIndicator()
              : _product == null
                  ? Text('Scan the product barcode (EAN) or type its SKU.', style: TextStyle(color: AppColors.muted))
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_product!.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('${_product!.sku} · ${formatPrice(_product!.price, _product!.currency)}',
                          style: TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 10),
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: _tag == null
                            ? null
                            : () async {
                                final c = await pickTemplate(context, size: _label?.size ?? _size, currentId: _template?.id);
                                if (c != null && mounted) setState(() => _template = c.id == null ? null : c);
                              },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(children: [
                            Icon(Icons.grid_view_rounded, size: 18, color: AppColors.muted),
                            const SizedBox(width: 8),
                            Text('Template', style: TextStyle(color: AppColors.muted)),
                            const Spacer(),
                            Text(_template?.name ?? 'Automatic', style: const TextStyle(fontWeight: FontWeight.w600)),
                            Icon(Icons.chevron_right, color: AppColors.muted),
                          ]),
                        ),
                      ),
                    ]),
        ),
        const SizedBox(height: 12),
        _Step(
          number: 3,
          title: 'Location (optional)',
          done: _rack != null,
          child: Column(children: [
            DropdownButtonFormField<String?>(
              initialValue: _rack?.id,
              isExpanded: true,
              decoration: InputDecoration(labelText: tx('Rack')),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('No rack')),
                for (final r in _racks ?? const <Rack>[])
                  DropdownMenuItem<String?>(value: r.id, child: Text('${r.name} (${r.code})', overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (id) => setState(() {
                _rack = _racks?.where((r) => r.id == id).firstOrNull;
                _level = null;
                _slot = null;
              }),
            ),
            if (_rack != null) ...[
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    initialValue: _level,
                    decoration: InputDecoration(labelText: tx('Level')),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('—')),
                      for (var i = 1; i <= _rack!.levels; i++) DropdownMenuItem<int?>(value: i, child: Text('$i')),
                    ],
                    onChanged: (v) => setState(() {
                      _level = v;
                      if (v == null) _slot = null;
                    }),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    key: ValueKey('slot-$_level-$_slot'),
                    initialValue: _slot,
                    decoration: InputDecoration(labelText: tx('Slot')),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('—')),
                      if (_level != null)
                        for (var i = 1; i <= _rack!.slotsPerLevel; i++) DropdownMenuItem<int?>(value: i, child: Text('$i')),
                    ],
                    onChanged: _level == null ? null : (v) => setState(() => _slot = v),
                  ),
                ),
              ]),
            ],
          ]),
        ),
        const SizedBox(height: 20),
        if (_result == null)
          FilledButton(
            onPressed: _canManage && _tag != null && _product != null && !_busy && !_lookingUpLabel ? _assign : null,
            child: _busy
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                : const Text('Assign & send to label'),
          ),
      ]),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.title, required this.done, required this.child, this.action});
  final int number;
  final String title;
  final bool done;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(
              radius: 13,
              backgroundColor: done ? AppColors.success : AppColors.primary.withValues(alpha: 0.12),
              child: done
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : Text('$number', style: const TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
            ?action,
          ]),
          const SizedBox(height: 12),
          child,
        ]),
      ),
    );
  }
}
