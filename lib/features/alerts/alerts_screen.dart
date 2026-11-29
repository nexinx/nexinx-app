import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../core/auth.dart';
import '../../core/format.dart';
import '../../core/models.dart';
import '../../core/repo.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../labels/labels_screen.dart';
import '../stations/stations_screen.dart';
import '../../core/i18n.dart';

/// What needs attention: broker/worker down, offline stations, failed label updates.
class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});
  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _Alerts {
  _Alerts(this.mqtt, this.offline, this.failed);
  final MqttStatus mqtt;
  final List<Station> offline;
  final PageResult<PushJob> failed;
}

class _AlertsScreenState extends State<AlertsScreen> {
  late Future<_Alerts> _future = _load();

  Future<_Alerts> _load() async {
    final r = await Future.wait([
      Repo.mqtt(),
      Repo.stations.list(pageSize: 100, filters: {'online': false}),
      Repo.jobs(status: 'failed'),
    ]);
    final stations = (r[1] as PageResult<Station>).items.where((s) => s.isEnabled).toList();
    return _Alerts(r[0] as MqttStatus, stations, r[2] as PageResult<PushJob>);
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    final manage = AuthController.instance.user!.canManage;
    return Scaffold(
      appBar: AppBar(title: const Text('Alerts')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<_Alerts>(
          future: _future,
          builder: (context, snap) {
            if (snap.hasError) {
              return ListView(children: [
                EmptyView(icon: Icons.cloud_off_outlined, title: 'Could not load', message: '${snap.error}\nPull down to try again.'),
              ]);
            }
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final a = snap.data!;
            final nothing = a.mqtt.ok && a.offline.isEmpty && a.failed.items.isEmpty;
            return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 110), children: [
              if (nothing)
                const EmptyView(icon: Icons.verified_outlined, title: 'All good', message: 'Stations are online and labels are up to date.'),
              if (!a.mqtt.ok)
                _AlertCard(
                  color: AppColors.danger,
                  icon: Icons.cloud_off,
                  title: a.mqtt.workerRunning ? 'MQTT broker not reachable' : 'ESL worker is not running',
                  message: a.mqtt.lastError ?? 'Label updates are not delivered until it is back.',
                ),
              if (a.offline.isNotEmpty)
                _AlertCard(
                  color: AppColors.warning,
                  icon: Icons.cell_tower_rounded,
                  title: tx('{n} base station(s) offline', {'n': a.offline.length}),
                  message: a.offline.map((s) => tx('{name} · seen {when}', {'name': s.name, 'when': timeAgo(s.lastSeenAt)})).join('\n'),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const StationsScreen())),
                ),
              if (a.failed.items.isNotEmpty) ...[
                _AlertCard(
                  color: AppColors.danger,
                  icon: Icons.error_outline,
                  title: tx('{n} failed label update(s)', {'n': a.failed.total}),
                  message: 'Labels that did not confirm the new image.',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LabelsScreen(initialStatus: 'failed'))),
                  action: manage
                      ? FilledButton.icon(
                          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                          onPressed: () async {
                            var queued = 0;
                            if (await runAction(context, () async => queued = await Repo.retryFailed()) && context.mounted) {
                              showOk(context, tx('{n} update(s) queued again', {'n': queued}));
                              _refresh();
                            }
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry all'),
                        )
                      : null,
                ),
                const SizedBox(height: 4),
                for (final j in a.failed.items.take(20))
                  Card(
                    child: ListTile(
                      dense: true,
                      title: Text(j.tagId, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600)),
                      subtitle: Text([j.error ?? 'No answer from the base station', timeAgo(j.createdAt)].join(' · ')),
                      trailing: Text('${j.attempts}×', style: TextStyle(color: AppColors.muted)),
                    ),
                  ),
              ],
            ]);
          },
        ),
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.color, required this.icon, required this.title, required this.message, this.onTap, this.action});
  final Color color;
  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onTap;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(border: Border(left: BorderSide(color: color, width: 4))),
            padding: const EdgeInsets.all(14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(message, style: TextStyle(color: AppColors.muted)),
                  if (action != null) ...[const SizedBox(height: 10), action!],
                ]),
              ),
              if (onTap != null) Icon(Icons.chevron_right, color: AppColors.hint),
            ]),
          ),
        ),
      ),
    );
  }
}
