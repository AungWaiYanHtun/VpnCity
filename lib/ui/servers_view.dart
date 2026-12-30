import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api_mirror.dart';
import '../config.dart';

import '../models/server.dart';
import 'add_custom_sheet.dart';
import 'app_scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// Servers tab in the bottom navigation.
class ServersPage extends StatelessWidget {
  const ServersPage({super.key});
  @override
  Widget build(BuildContext context) => const ServersView();
}

/// Opens the server list as a bottom sheet (used from Home).
Future<void> showServersSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    builder: (_) => const FractionallySizedBox(
      heightFactor: 0.9,
      child: ServersView(inSheet: true),
    ),
  );
}

class ServersView extends StatefulWidget {
  const ServersView({super.key, this.inSheet = false});
  final bool inSheet;
  @override
  State<ServersView> createState() => _ServersViewState();
}

class _ServersViewState extends State<ServersView> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  String _query = '';

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  List<VpnServer> _filter(List<VpnServer> l) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return l;
    return l
        .where((s) =>
            s.name.toLowerCase().contains(q) || s.countryCode.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _onTap(VpnServer s) async {
    final app = AppScope.of(context);
    final ok = await app.select(s);
    if (!mounted) return;
    if (!ok) {
      if (widget.inSheet) Navigator.of(context).pop();
      app.setNav(2);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This is a VIP server. Activate VIP to use it.')));
      return;
    }
    if (widget.inSheet) {
      Navigator.of(context).pop();
    } else {
      app.setNav(0);
    }
  }

  Future<void> _confirmDelete(VpnServer s) async {
    final app = AppScope.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete server?'),
        content: Text(s.name),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes == true) await app.removeCustom(s);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final selectedId = app.selected?.id;
    // Free tab: hide servers whose ping test failed (dead), fastest first.
    // Free tab: never hide servers (a weak phone signal made them all
    // vanish). Fastest first, Weak next, Timeout last.
    // Order uses the last finished ping run, so rows stay still while
    // a new run is in progress.
    int rank(s) {
      final p = app.sortPings[s.id];
      if (p == null) return 1 << 28;
      if (p == -2) return 1 << 29;
      if (p < 0) return 1 << 30;
      return p;
    }
    final freeAlive = app.freeServers.toList()
      ..sort((a, b) => rank(a).compareTo(rank(b)));
    final lists = [freeAlive, app.vipServers, app.custom];
    final current = _filter(lists[_tabs.index]);

    return Column(children: [
      TabBar(
        controller: _tabs,
        tabs: [
          Tab(text: 'Free ${freeAlive.length}'),
          Tab(text: 'VIP ${app.vipServers.length}'),
          Tab(text: 'Custom ${app.custom.length}'),
        ],
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        child: Row(children: [
          Expanded(
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search country or name',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12)),
            onPressed: () => app.pingList(lists[_tabs.index]),
            icon: const Icon(Icons.speed_rounded, size: 18),
            label: const Text('Ping All'),
          ),
          IconButton(
            tooltip: 'Refresh list',
            onPressed: app.loadingServers ? null : app.refreshServers,
            icon: app.loadingServers
                ? const SizedBox(
                    width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh_rounded, color: AppColors.gold),
          ),
        ]),
      ),
      if (_tabs.index == 2)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => showAddCustomSheet(context),
              icon: const Icon(Icons.add_link_rounded, color: AppColors.gold),
              label: const Text('Add server (link / clipboard / QR)'),
            ),
          ),
        ),
      if (app.serversError != null && !app.notRegistered && _tabs.index != 2)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text('${app.serversError}. Showing saved list.',
              style: const TextStyle(color: AppColors.bad, fontSize: 12)),
        ),
      Expanded(
        child: app.notRegistered && _tabs.index == 0
            ? _NotRegistered(deviceId: app.storage.deviceId)
            : current.isEmpty
            ? _Empty(tab: _tabs.index, loading: app.loadingServers)
            : RefreshIndicator(
                color: AppColors.gold,
                onRefresh: app.refreshServers,
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 20),
                  itemCount: current.length,
                  itemBuilder: (_, i) {
                    final s = current[i];
                    return ServerTile(
                      server: s,
                      ping: app.pings[s.id],
                      pinging: app.pinging.contains(s.id),
                      selected: s.id == selectedId,
                      locked: s.isVip && !app.isVip,
                      onTap: () => _onTap(s),
                      onLongPress:
                          s.tier == ServerTier.custom ? () => _confirmDelete(s) : null,
                    );
                  },
                ),
              ),
      ),
    ]);
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.tab, required this.loading});
  final int tab;
  final bool loading;
  @override
  Widget build(BuildContext context) {
    if (loading && tab != 2) {
      return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    }
    final text = switch (tab) {
      0 => 'No free servers yet. Pull to refresh.',
      1 => 'No VIP servers listed.',
      _ => 'No custom servers.\nAdd a vless / vmess / trojan / ss link.\nLong-press a server to delete it.',
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
      ),
    );
  }
}

/// Shown on the Free tab when this phone's Device ID is not added yet.
class _NotRegistered extends StatelessWidget {
  const _NotRegistered({required this.deviceId});
  final String deviceId;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.lock_person_rounded, color: AppColors.gold, size: 56),
          const SizedBox(height: 14),
          const Text('Your device is not activated yet',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          const Text(
            'Free servers: only \$1 for 3 months. To get access, please '
            'contact us on Telegram and send your Device ID below. We will '
            'activate your device, then tap Refresh.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, height: 1.4),
          ),
          const SizedBox(height: 18),
          SelectableText(deviceId,
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 2,
                  color: AppColors.gold)),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: deviceId));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Device ID copied')));
              },
              icon: const Icon(Icons.copy_rounded, color: AppColors.gold),
              label: const Text('Copy ID'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.gold, foregroundColor: Colors.black),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: deviceId));
                await launchUrl(Uri.parse('$telegramBotUrl?start=$deviceId'),
                    mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.send_rounded),
              label: const Text('Contact on Telegram'),
            ),
          ]),
        ]),
      ),
    );
  }
}
