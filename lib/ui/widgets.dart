import 'package:flutter/material.dart';

import '../models/server.dart';
import '../utils/format.dart';
import 'theme.dart';

class FlagText extends StatelessWidget {
  const FlagText(this.countryCode, {super.key, this.size = 26});
  final String countryCode;
  final double size;
  @override
  Widget build(BuildContext context) =>
      Text(flagEmoji(countryCode), style: TextStyle(fontSize: size));
}

class VipBadge extends StatelessWidget {
  const VipBadge({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [AppColors.gold, AppColors.goldDeep]),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text('VIP',
            style: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.w800)),
      );
}

class PingLabel extends StatelessWidget {
  const PingLabel({super.key, required this.ms, this.busy = false, this.locked = false});
  final int? ms;
  final bool busy;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    // Show the number as soon as one is known; spin only while empty.
    // Old result stays on screen until the new one arrives.
    if (busy && ms == null) {
      return const SizedBox(
          width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (locked && ms == null) {
      return const Icon(Icons.lock_rounded, size: 18, color: AppColors.gold);
    }
    final weak = ms == -2; // port open, test request failed
    final text = ms == null
        ? '-- ms'
        : (weak ? 'Weak' : (ms! < 0 ? 'Timeout' : '$ms ms'));
    final c = weak ? AppColors.ok : pingColor(ms);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.signal_cellular_alt_rounded, size: 16, color: c),
      const SizedBox(width: 4),
      Text(text, style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 13)),
    ]);
  }
}

class ServerTile extends StatelessWidget {
  const ServerTile({
    super.key,
    required this.server,
    required this.ping,
    required this.pinging,
    required this.selected,
    required this.locked,
    required this.onTap,
    this.onLongPress,
  });
  final VpnServer server;
  final int? ping;
  final bool pinging, selected, locked;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
            color: selected ? AppColors.gold : Colors.transparent, width: 1.4),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            FlagText(server.countryCode),
            const SizedBox(width: 12),
            Expanded(
              child: Row(children: [
                Flexible(
                  child: Text(server.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                ),
                if (server.isVip) ...[const SizedBox(width: 8), const VipBadge()],
              ]),
            ),
            const SizedBox(width: 8),
            PingLabel(ms: ping, busy: pinging, locked: locked),
            if (selected) ...[
              const SizedBox(width: 8),
              Icon(Icons.check_circle_rounded, color: cs.primary, size: 20),
            ],
          ]),
        ),
      ),
    );
  }
}
