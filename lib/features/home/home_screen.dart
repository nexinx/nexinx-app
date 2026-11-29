import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/auth.dart';
import '../../core/home_order.dart';
import '../../core/models.dart';
import '../../core/repo.dart';
import '../../core/theme.dart';
import '../../widgets/logo.dart';
import '../account/account_screen.dart';
import '../areas/areas_screen.dart';
import '../labels/labels_screen.dart';
import '../products/products_screen.dart';
import '../racks/racks_screen.dart';
import '../scan/scan_screen.dart';
import '../stations/stations_screen.dart';
import '../templates/templates_screen.dart';
import '../users/users_screen.dart';
import '../../core/i18n.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<DashboardStats> _stats = Repo.stats();

  void _open(Widget screen) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => screen))
      .then((_) => setState(() => _stats = Repo.stats())); // counts may have changed

  @override
  Widget build(BuildContext context) {
    final user = AuthController.instance.user!;
    final tiles = <_Tile>[
      _Tile('Scan', const _ScanIcon(), () => _open(const ScanScreen())),
      _Tile('Templates', const Icon(Icons.grid_view_rounded, size: 58, color: AppColors.teal), () => _open(const TemplatesScreen())),
      _Tile('Products', const Icon(Icons.inventory_2_outlined, size: 56, color: AppColors.primary), () => _open(const ProductsScreen())),
      _Tile('Labels', const RotatedBox(quarterTurns: 1, child: Icon(Icons.tablet_android_outlined, size: 58, color: AppColors.primary)),
          () => _open(const LabelsScreen())),
      _Tile('Areas', const Icon(Icons.pin_drop_rounded, size: 58, color: AppColors.primary), () => _open(const AreasScreen())),
      _Tile('Racks', const Icon(Icons.shelves, size: 58, color: AppColors.teal), () => _open(const RacksScreen())),
      _Tile('Base\nStations', const Icon(Icons.cell_tower_rounded, size: 56, color: AppColors.primary), () => _open(const StationsScreen())),
      if (user.isAdmin)
        _Tile('Users', const Icon(Icons.groups_rounded, size: 58, color: AppColors.primary), () => _open(const UsersScreen())),
      _Tile('Settings', const Icon(Icons.settings, size: 56, color: Color(0xFF7C8494)), () => _open(const AccountScreen(standalone: true))),
    ];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: 20,
        title: const NexinxLogo(height: 34),
        shape: Border(bottom: BorderSide(color: AppColors.divider)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Stack(children: [
              Icon(Icons.account_circle_outlined, size: 40, color: AppColors.navy),
              Positioned(
                right: 2,
                top: 2,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surface, width: 1.5),
                  ),
                ),
              ),
            ]),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() => _stats = Repo.stats());
          await _stats;
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 110),
          children: [
            Text(tx('Welcome back, {name}', {'name': user.firstName}),
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.navy, letterSpacing: -0.3)),
            const SizedBox(height: 18),
            // Touch and hold a tile, then drop it on another to change the order (reset in Settings).
            ListenableBuilder(
              listenable: HomeOrder.instance,
              builder: (context, _) {
                final byId = {for (final t in tiles) t.label: t};
                final shown = HomeOrder.instance.sort(tiles.map((t) => t.label).toList());
                return GridView.count(
                  crossAxisCount: 3,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.69,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [for (final id in shown) _DraggableTile(tile: byId[id]!, shown: shown)],
                );
              },
            ),
            const SizedBox(height: 24),
            _Overview(future: _stats, open: _open),
          ],
        ),
      ),
    );
  }
}

class _Tile {
  const _Tile(this.label, this.icon, this.onTap);
  final String label;
  final Widget icon;
  final VoidCallback onTap;
}

/// A Home tile that can be picked up (long press) and dropped on another tile to swap places.
class _DraggableTile extends StatelessWidget {
  const _DraggableTile({required this.tile, required this.shown});
  final _Tile tile;
  final List<String> shown;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => DragTarget<String>(
        onWillAcceptWithDetails: (d) => d.data != tile.label,
        onAcceptWithDetails: (d) => HomeOrder.instance.move(shown, d.data, tile.label),
        builder: (context, candidates, _) => LongPressDraggable<String>(
          data: tile.label,
          hapticFeedbackOnStart: true,
          feedback: SizedBox(
            width: box.maxWidth,
            height: box.maxHeight,
            child: Transform.scale(scale: 1.06, child: _TileCard(tile, lifted: true)),
          ),
          childWhenDragging: Opacity(opacity: 0.3, child: _TileCard(tile)),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: candidates.isEmpty ? Colors.transparent : AppColors.primary, width: 2.5),
            ),
            child: _TileCard(tile),
          ),
        ),
      ),
    );
  }
}

class _TileCard extends StatelessWidget {
  const _TileCard(this.tile, {this.lifted = false});
  final _Tile tile;
  final bool lifted; // while being dragged

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      elevation: lifted ? 12 : 2,
      shadowColor: Colors.black26,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: tile.onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          SizedBox(height: 70, child: Center(child: tile.icon)),
          const SizedBox(height: 16),
          Text(tile.label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: AppColors.navy, height: 1.15)),
        ]),
      ),
    );
  }
}

/// Camera inside scan corners, as on the design.
class _ScanIcon extends StatelessWidget {
  const _ScanIcon();
  @override
  Widget build(BuildContext context) => const Stack(alignment: Alignment.center, children: [
        Icon(Icons.crop_free_rounded, size: 66, color: AppColors.primary),
        Icon(Icons.photo_camera_rounded, size: 30, color: AppColors.primary),
      ]);
}

/// Dashboard: label and station health, below the module grid.
class _Overview extends StatelessWidget {
  const _Overview({required this.future, required this.open});
  final Future<DashboardStats> future;
  final void Function(Widget) open;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DashboardStats>(
      future: future,
      builder: (context, snap) {
        if (!snap.hasData) {
          return snap.hasError
              ? Text('Overview unavailable. Pull down to refresh.', style: TextStyle(color: AppColors.muted))
              : const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
        }
        final s = snap.data!;
        final synced = s.labelsByStatus['synced'] ?? 0;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Store overview', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.navy)),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.9,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _Stat('Labels up to date', '$synced / ${s.totalLabels}', Icons.check_circle_outline, AppColors.success,
                  () => open(const LabelsScreen(initialStatus: 'synced'))),
              _Stat('Pending updates', '${s.pendingUpdates}', Icons.sync, AppColors.primary,
                  () => open(const LabelsScreen(initialStatus: 'pending'))),
              _Stat('Failed (24 h)', '${s.failedUpdates24h}', Icons.error_outline,
                  s.failedUpdates24h > 0 ? AppColors.danger : AppColors.muted, () => open(LabelsScreen(initialStatus: 'failed'))),
              _Stat('Stations online', '${s.onlineStations} / ${s.totalStations}', Icons.cell_tower_rounded,
                  s.onlineStations < s.totalStations ? AppColors.warning : AppColors.success, () => open(const StationsScreen())),
              _Stat('Products', '${s.totalProducts}', Icons.inventory_2_outlined, AppColors.primary, () => open(const ProductsScreen())),
              _Stat('Racks', '${s.totalRacks}', Icons.shelves, AppColors.teal, () => open(const RacksScreen())),
            ],
          ),
          if (s.recentActivity.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Recent activity', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.navy)),
            const SizedBox(height: 8),
            Card(
              child: Column(children: [
                for (final a in s.recentActivity)
                  ListTile(
                    dense: true,
                    title: Text(a.summary, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text([a.userName, _ago(a.createdAt)].whereType<String>().join(' · ')),
                  ),
              ]),
            ),
          ],
        ]);
      },
    );
  }

  static String? _ago(DateTime? d) {
    if (d == null) return null;
    final m = DateTime.now().difference(d).inMinutes;
    if (m < 1) return tx('just now');
    if (m < 60) return tx('{n} min ago', {'n': m});
    if (m < 1440) return tx('{n} h ago', {'n': m ~/ 60});
    return tx('{n} d ago', {'n': m ~/ 1440});
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.icon, this.color, this.onTap);
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Row(children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: AppColors.muted, fontSize: 13))),
            ]),
            Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
          ]),
        ),
      ),
    );
  }
}
