import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/models.dart';
import '../../core/repo.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/form_sheet.dart';
import '../scan/scanner_page.dart';
import '../../core/i18n.dart';

/// Create or edit a product. Returns true when saved.
Future<bool> openProductForm(BuildContext context, {Product? product}) {
  final p = product;
  final sku = TextEditingController(text: p?.sku);
  final name = TextEditingController(text: p?.name);
  final price = TextEditingController(text: p?.price);
  final oldPrice = TextEditingController(text: p?.oldPrice);
  final currency = TextEditingController(text: p?.currency ?? 'EUR');
  final barcode = TextEditingController(text: p?.barcode);
  final category = TextEditingController(text: p?.category);
  final unit = TextEditingController(text: p?.unit);
  final unitPrice = TextEditingController(text: p?.unitPrice);
  final origin = TextEditingController(text: p?.origin);
  final promo = TextEditingController(text: p?.promo);
  final url = TextEditingController(text: p?.url);
  final description = TextEditingController(text: p?.description);
  final images = ValueNotifier<List<String>>([...?p?.images]);

  String? money(String? v, {bool required = false}) {
    final s = (v ?? '').trim().replaceAll(',', '.');
    if (s.isEmpty) return required ? 'Required' : null;
    return RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(s) ? null : 'e.g. 2.49';
  }

  String? clean(String s) => nullIfEmpty(s.replaceAll(',', '.'));

  return openForm(
    context,
    FormPage(
      title: p == null ? 'New product' : 'Edit product',
      fields: [
        _ImagesField(images),
        TextFieldX(name, 'Name', required: true, caps: TextCapitalization.sentences),
        TextFieldX(sku, 'SKU', required: true, caps: TextCapitalization.characters),
        Builder(
          builder: (c) => TextFieldX(
            barcode,
            'Barcode (EAN)',
            keyboard: TextInputType.number,
            suffix: IconButton(
              tooltip: tx('Scan'),
              icon: const Icon(Icons.qr_code_scanner),
              onPressed: () async {
                final code = await scanCode(c, title: 'Scan the product barcode');
                if (code != null) barcode.text = code;
              },
            ),
          ),
        ),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            flex: 3,
            child: TextFieldX(price, 'Price', required: true, keyboard: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => money(v, required: true)),
          ),
          const SizedBox(width: 10),
          Expanded(flex: 2, child: TextFieldX(currency, 'Currency', caps: TextCapitalization.characters)),
        ]),
        TextFieldX(oldPrice, 'Old price (shown crossed out)', keyboard: const TextInputType.numberWithOptions(decimal: true),
            validator: money),
        TextFieldX(promo, 'Promotion', hint: 'e.g. SALE'),
        Row(children: [
          Expanded(child: TextFieldX(unit, 'Unit', hint: '1 kg')),
          const SizedBox(width: 10),
          Expanded(child: TextFieldX(unitPrice, 'Unit price', hint: '2.49 / kg')),
        ]),
        TextFieldX(category, 'Category'),
        TextFieldX(origin, 'Origin'),
        TextFieldX(url, 'Link (QR codes)', keyboard: TextInputType.url),
        TextFieldX(description, 'Description', maxLines: 3),
      ],
      onSave: () async {
        final body = {
          'sku': sku.text.trim(),
          'name': name.text.trim(),
          'price': clean(price.text),
          'old_price': clean(oldPrice.text),
          'currency': currency.text.trim().isEmpty ? 'EUR' : currency.text.trim().toUpperCase(),
          'barcode': nullIfEmpty(barcode.text),
          'category': nullIfEmpty(category.text),
          'unit': nullIfEmpty(unit.text),
          'unit_price': nullIfEmpty(unitPrice.text),
          'origin': nullIfEmpty(origin.text),
          'promo': nullIfEmpty(promo.text),
          'url': nullIfEmpty(url.text),
          'description': nullIfEmpty(description.text),
          'images': images.value,
        };
        p == null ? await Repo.products.create(body) : await Repo.products.update(p.id, body);
      },
    ),
  );
}

/// Product photos: take or pick, uploaded right away, first one is the main image.
class _ImagesField extends StatefulWidget {
  const _ImagesField(this.images);
  final ValueNotifier<List<String>> images;
  @override
  State<_ImagesField> createState() => _ImagesFieldState();
}

class _ImagesFieldState extends State<_ImagesField> {
  bool _uploading = false;

  Future<void> _add(ImageSource source) async {
    final picker = ImagePicker();
    final files = source == ImageSource.camera
        ? [?await picker.pickImage(source: source, maxWidth: 2000, imageQuality: 85)]
        : await picker.pickMultiImage(maxWidth: 2000, imageQuality: 85, limit: 10);
    if (files.isEmpty) return;
    setState(() => _uploading = true);
    try {
      final paths = await Repo.uploadProductImages([for (final f in files) f.path]);
      widget.images.value = [...widget.images.value, ...paths].take(10).toList();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<String>>(
      valueListenable: widget.images,
      builder: (context, images, _) => SizedBox(
        height: 96,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final path in images)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Stack(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(color: Colors.white, width: 96, height: 96, child: AuthImage('/media/$path', fit: BoxFit.cover)),
                ),
                Positioned(
                  right: 2,
                  top: 2,
                  child: InkWell(
                    onTap: () => widget.images.value = [...images]..remove(path),
                    child: const CircleAvatar(radius: 12, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 14, color: Colors.white)),
                  ),
                ),
              ]),
            ),
          if (images.length < 10)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: _uploading
                  ? null
                  : () => showModalBottomSheet<void>(
                        context: context,
                        builder: (c) => SafeArea(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            ListTile(
                              leading: const Icon(Icons.photo_camera_outlined),
                              title: const Text('Take a photo'),
                              onTap: () {
                                Navigator.pop(c);
                                _add(ImageSource.camera);
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.photo_library_outlined),
                              title: const Text('Choose from gallery'),
                              onTap: () {
                                Navigator.pop(c);
                                _add(ImageSource.gallery);
                              },
                            ),
                          ]),
                        ),
                      ),
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border, width: 1.4),
                  borderRadius: BorderRadius.circular(10),
                  color: AppColors.surface,
                ),
                child: Center(
                  child: _uploading
                      ? const CircularProgressIndicator(strokeWidth: 2)
                      : Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.add_a_photo_outlined, color: AppColors.muted),
                          SizedBox(height: 4),
                          Text('Add photo', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                        ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}
