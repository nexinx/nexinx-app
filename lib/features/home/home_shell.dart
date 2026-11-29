import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/theme.dart';
import '../account/account_screen.dart';
import '../alerts/alerts_screen.dart';
import '../scan/scan_screen.dart';
import '../search/search_screen.dart';
import 'home_screen.dart';
import '../../core/i18n.dart';

/// Signed-in frame: Home · Search · (Quick Scan) · Alerts · Profile.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  static const _pages = [HomeScreen(), SearchScreen(), AlertsScreen(), AccountScreen()];

  void _quickScan() => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ScanScreen()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _tab, children: _pages),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(top: 18),
        child: SizedBox(
          width: 72,
          height: 72,
          child: FloatingActionButton(
            heroTag: 'quick-scan',
            onPressed: _quickScan,
            backgroundColor: const Color(0xFF1F63C6),
            foregroundColor: Colors.white,
            shape: const CircleBorder(),
            elevation: 6,
            tooltip: tx('Quick Scan'),
            child: const Icon(Icons.qr_code_scanner_rounded, size: 34),
          ),
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        color: AppColors.surface,
        elevation: 8,
        height: 76,
        padding: EdgeInsets.zero,
        child: Row(children: [
          _NavItem(icon: Icons.home_rounded, label: 'Home', selected: _tab == 0, onTap: () => setState(() => _tab = 0)),
          _NavItem(icon: Icons.search, label: 'Search', selected: _tab == 1, onTap: () => setState(() => _tab = 1)),
          Expanded(
            child: GestureDetector(
              onTap: _quickScan,
              behavior: HitTestBehavior.opaque,
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text('Quick Scan', style: TextStyle(fontSize: 13, color: AppColors.muted)),
                SizedBox(height: 12),
              ]),
            ),
          ),
          _NavItem(icon: Icons.notifications_none_rounded, label: 'Alerts', selected: _tab == 2, onTap: () => setState(() => _tab = 2)),
          _NavItem(icon: Icons.person_outline_rounded, label: 'Profile', selected: _tab == 3, onTap: () => setState(() => _tab = 3)),
        ]),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.muted;
    return Expanded(
      child: InkResponse(
        onTap: onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 13, color: color, fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
        ]),
      ),
    );
  }
}
