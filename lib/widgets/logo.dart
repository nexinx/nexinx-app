import 'package:flutter/material.dart';

import '../core/theme.dart';

/// The nexinx wordmark. [withDevice] adds the small ePaper label above the "x",
/// as on the login and register designs.
class NexinxLogo extends StatelessWidget {
  const NexinxLogo({super.key, this.height = 64, this.withDevice = false});
  final double height;
  final bool withDevice;

  @override
  Widget build(BuildContext context) {
    final light = ThemeController.instance.theme == AppTheme.light;
    final logo = Image.asset(light ? 'assets/images/logo-blue.png' : 'assets/images/logo.png',
        height: height, fit: BoxFit.contain);
    if (!withDevice) return logo;
    final w = height * 0.95;
    return Padding(
      padding: EdgeInsets.only(top: height * 0.75),
      child: Stack(clipBehavior: Clip.none, children: [
        logo,
        Positioned(right: -height * 0.15, top: -height * 0.8, child: _EpaperDevice(width: w)),
      ]),
    );
  }
}

// The label drawing is a white ePaper label: its print stays dark in every theme.
const _ink = Color(0xFF0F1B3D);

class _EpaperDevice extends StatelessWidget {
  const _EpaperDevice({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) {
    final h = width * 0.58;
    final line = BorderRadius.circular(1);
    return Container(
      width: width,
      height: h,
      padding: EdgeInsets.all(width * 0.07),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _ink, width: 2),
        borderRadius: BorderRadius.circular(width * 0.08),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            Container(width: width * 0.45, height: 2, decoration: BoxDecoration(color: _ink, borderRadius: line)),
            Container(width: width * 0.6, height: 2, decoration: BoxDecoration(color: _ink, borderRadius: line)),
            Row(children: [
              for (var i = 0; i < 9; i++)
                Container(width: i.isEven ? 2 : 1.2, height: h * 0.22, margin: EdgeInsets.only(right: 1.6), color: _ink),
            ]),
          ]),
        ),
        Container(width: 3, height: h * 0.45, decoration: BoxDecoration(color: _ink, borderRadius: line)),
      ]),
    );
  }
}
