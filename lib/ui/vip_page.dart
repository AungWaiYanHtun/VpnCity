import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import 'app_scope.dart';
import 'theme.dart';

class VipPage extends StatefulWidget {
  const VipPage({super.key});
  @override
  State<VipPage> createState() => _VipPageState();
}

class _VipPageState extends State<VipPage> {
  bool _busy = false;

  Future<void> _check() async {
    setState(() => _busy = true);
    final app = AppScope.of(context);
    final r = await app.activateVip();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(r.ok
          ? 'VIP activated 🎉'
          : (r.invalid ? 'VIP is not on for this device yet' : (r.message ?? 'Check failed'))),
    ));
  }

  Future<void> _copyId(String id) async {
    await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Device ID copied')));
  }

  Future<void> _openTelegram() async {
    final uri = Uri.parse(AppConfig.telegramUrl);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Open ${AppConfig.telegramUrl}')));
    }
  }

  String _date(DateTime d) {
    final l = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${l.year}-${two(l.month)}-${two(l.day)}';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final active = app.isVip;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.gold, AppColors.goldDeep]),
        ),
        child: Row(children: [
          const Icon(Icons.workspace_premium_rounded, size: 48, color: Colors.black),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(active ? 'VIP Active' : 'Go VIP',
                  style: const TextStyle(
                      color: Colors.black, fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(
                active
                    ? 'Expires ${_date(app.vipExpires!)}'
                    : 'Unlock fast VIP servers',
                style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
              ),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(AppConfig.vipPlansText, style: const TextStyle(height: 1.5, fontSize: 14.5)),
        ),
      ),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Your Device ID',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: SelectableText(app.storage.deviceId,
                    style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                        color: AppColors.gold)),
              ),
              IconButton(
                tooltip: 'Copy',
                icon: const Icon(Icons.copy_rounded),
                onPressed: () => _copyId(app.storage.deviceId),
              ),
            ]),
            const SizedBox(height: 6),
            Text(
              active
                  ? 'VIP is on for this device.'
                  : 'Free 7-day trial: join our Telegram channel. Plans are in the Telegram shop.',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _busy ? null : _check,
              child: _busy
                  ? const SizedBox(
                      width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(active ? 'Refresh VIP' : 'Check VIP'),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF229ED9),
          foregroundColor: Colors.white,
        ),
        onPressed: _openTelegram,
        icon: const Icon(Icons.send_rounded),
        label: const Text('Open Telegram'),
      ),
    ]);
  }
}
