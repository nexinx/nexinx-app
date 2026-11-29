import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../core/i18n.dart';

/// Full-screen camera scanner. Returns the first code read, or the code typed in.
Future<String?> scanCode(BuildContext context, {required String title}) {
  return Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => ScannerPage(title: title), fullscreenDialog: true));
}

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key, required this.title});
  final String title;
  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  final _controller = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates);
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish(String code) {
    final value = code.trim();
    if (_done || value.isEmpty) return;
    _done = true;
    Navigator.of(context).pop(value);
  }

  Future<void> _typeIn() async {
    final ctrl = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Enter code'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          autocorrect: false,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(hintText: tx('Barcode or ID')),
          onSubmitted: (v) => Navigator.pop(c, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, ctrl.text), child: const Text('Use')),
        ],
      ),
    );
    if (code != null) _finish(code);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.title, style: const TextStyle(color: Colors.white, fontSize: 18)),
        actions: [
          IconButton(
            tooltip: tx('Torch'),
            icon: const Icon(Icons.flashlight_on_outlined),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(fit: StackFit.expand, children: [
        MobileScanner(
          controller: _controller,
          onDetect: (capture) {
            for (final b in capture.barcodes) {
              final v = b.rawValue;
              if (v != null && v.trim().isNotEmpty) return _finish(v);
            }
          },
          errorBuilder: (context, error) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                error.errorCode == MobileScannerErrorCode.permissionDenied
                    ? 'Camera access is off. Allow it in Settings, or type the code in.'
                    : 'The camera could not start. Type the code in instead.',
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
        // Aiming frame.
        Center(
          child: Container(
            width: 280,
            height: 180,
            decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 3), borderRadius: BorderRadius.circular(16)),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 40,
          child: SafeArea(
            child: FilledButton.icon(
              onPressed: _typeIn,
              icon: const Icon(Icons.keyboard),
              label: const Text('Type the code instead'),
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black87),
            ),
          ),
        ),
      ]),
    );
  }
}
