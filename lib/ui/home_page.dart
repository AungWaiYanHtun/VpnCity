import 'package:flutter/material.dart';

import '../services/app_state.dart';
import '../utils/format.dart';
import 'app_scope.dart';
import 'servers_view.dart';
import 'festive.dart';
import 'theme.dart';
import 'widgets.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  Future<void> _toggle(BuildContext context) async {
    final app = AppScope.of(context);
    final r = await app.toggle();
    if (!context.mounted) return;
    String? msg;
    switch (r) {
      case ConnectResult.noServer:
        msg = 'Choose a server first';
        await showServersSheet(context);
        break;
      case ConnectResult.needVip:
        msg = 'This is a VIP server. Activate VIP to use it.';
        app.setNav(2);
        break;
      case ConnectResult.permissionDenied:
        msg = 'VPN permission is needed to connect';
        break;
      case ConnectResult.badLink:
      case ConnectResult.error:
        msg = app.lastError ?? 'Could not connect';
        break;
      case ConnectResult.ok:
        break;
    }
    if (msg != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.selected;
    final connected = app.isConnected;
    final connecting = app.isConnecting && !connected;
    final statusText = connected ? 'Connected' : (connecting ? 'Connecting…' : 'Not connected');
    final statusColor = connected ? AppColors.good : (connecting ? AppColors.gold : Colors.grey);
    final ping = s == null ? null : (connected && app.connectedDelay != null && app.connectedDelay! > 0
        ? app.connectedDelay
        : app.pings[s.id]);

    return LayoutBuilder(builder: (context, c) {
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight - 32),
          child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            const SizedBox(height: 12),
            ConnectButton(
              connected: connected,
              connecting: connecting,
              onTap: () => _toggle(context),
            ),
            const SizedBox(height: 18),
            Text(statusText,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: statusColor)),
            const SizedBox(height: 4),
            Text(
                connected
                    ? app.status.duration
                    : (!connecting && app.lastError != null ? app.lastError! : 'Tap to connect'),
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: !connected && !connecting && app.lastError != null
                        ? Colors.redAccent
                        : Colors.grey,
                    fontFeatures: const [FontFeature.tabularFigures()])),
            const SizedBox(height: 22),
            _SpeedRow(
              up: app.status.uploadSpeed,
              down: app.status.downloadSpeed,
              upTotal: app.status.upload,
              downTotal: app.status.download,
            ),
            const SizedBox(height: 18),
            GlowBorder(
              colors: const [Color(0xFF3CDC8C), AppColors.gold],
              child: Card(
              margin: festiveOn ? EdgeInsets.zero : null,
              color: festiveOn ? Colors.transparent : null,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => showServersSheet(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Row(children: [
                    FlagText(s?.countryCode ?? '', size: 32),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Selected server',
                            style: TextStyle(color: Colors.grey, fontSize: 12)),
                        const SizedBox(height: 2),
                        Row(children: [
                          Flexible(
                            child: Text(s?.name ?? 'Choose a server',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                          if (s?.isVip ?? false) ...[const SizedBox(width: 8), const VipBadge()],
                        ]),
                      ]),
                    ),
                    if (s != null) PingLabel(ms: ping, busy: app.pinging.contains(s.id)),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.gold),
                  ]),
                ),
              ),
            ),
            ),
            if (festiveOn) ...[const SizedBox(height: 16), const NewYearBanner()],
          ]),
        ),
      );
    });
  }
}

class _SpeedRow extends StatelessWidget {
  const _SpeedRow({required this.up, required this.down, required this.upTotal, required this.downTotal});
  final int up, down, upTotal, downTotal;

  Widget _cell(BuildContext context, IconData icon, String label, int speed, int total) {
    final pal = label == 'Download'
        ? const [Color(0xFF50AAFF), Color(0xFF785AFF)]
        : const [Color(0xFFFF5A96), Color(0xFFFFAA3C)];
    return Expanded(
      child: GlowBorder(
        margin: festiveOn ? const EdgeInsets.symmetric(horizontal: 4) : EdgeInsets.zero,
        colors: pal,
        child: Card(
        margin: festiveOn ? EdgeInsets.zero : null,
        color: festiveOn ? Colors.transparent : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.gold, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                Text(formatSpeed(speed),
                    maxLines: 1,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                Text(formatBytes(total), style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ]),
            ),
          ]),
        ),
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Row(children: [
        _cell(context, Icons.arrow_downward_rounded, 'Download', down, downTotal),
        const SizedBox(width: 4),
        _cell(context, Icons.arrow_upward_rounded, 'Upload', up, upTotal),
      ]);
}

/// Big round gold power button with a pulse while connecting.
class ConnectButton extends StatefulWidget {
  const ConnectButton({super.key, required this.connected, required this.connecting, required this.onTap});
  final bool connected, connecting;
  final VoidCallback onTap;
  @override
  State<ConnectButton> createState() => _ConnectButtonState();
}

class _ConnectButtonState extends State<ConnectButton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant ConnectButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  /// Only animate while connecting (saves battery, lets tests settle).
  void _sync() {
    if (widget.connecting && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!widget.connecting && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final on = widget.connected;
    final ringColor = on ? AppColors.good : AppColors.gold;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final t = _pulse.value;
        final glow = widget.connecting ? 18 + 22 * t : (on ? 28.0 : 14.0);
        return SizedBox(
          width: 230,
          height: 230,
          child: Stack(alignment: Alignment.center, children: [
            if (festiveOn) const FestiveRing(size: 230),
            if (widget.connecting)
              Container(
                width: 190 + 40 * t,
                height: 190 + 40 * t,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.gold.withValues(alpha: 1 - t), width: 2),
                ),
              ),
            GestureDetector(
              onTap: widget.onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: on
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.gold, AppColors.goldDeep])
                      : null,
                  color: on ? null : (dark ? (festiveOn ? FestiveColors.card : AppColors.darkCard) : Colors.white),
                  border: Border.all(color: ringColor, width: 4),
                  boxShadow: [
                    BoxShadow(
                        color: ringColor.withValues(alpha: 0.45),
                        blurRadius: glow,
                        spreadRadius: 2),
                  ],
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.power_settings_new_rounded,
                      size: 72, color: on ? Colors.black : AppColors.gold),
                  const SizedBox(height: 4),
                  Text(
                    on ? 'STOP' : (widget.connecting ? '...' : 'START'),
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                        color: on ? Colors.black : AppColors.gold),
                  ),
                ]),
              ),
            ),
          ]),
        );
      },
    );
  }
}
