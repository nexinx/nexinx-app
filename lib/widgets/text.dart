import 'package:flutter/material.dart' as m;

import '../core/i18n.dart';

/// Drop-in for Flutter's [m.Text] that shows [data] in the app language.
/// Screens import this instead of material's Text, so `const Text('Save')` stays as it is;
/// texts that are data (product names, IDs) are not in the dictionary and stay unchanged.
class Text extends m.StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
  });

  final String data;
  final m.TextStyle? style;
  final m.TextAlign? textAlign;
  final int? maxLines;
  final m.TextOverflow? overflow;
  final bool? softWrap;

  @override
  m.Widget build(m.BuildContext context) => m.Text(
        t(data),
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        softWrap: softWrap,
      );
}
