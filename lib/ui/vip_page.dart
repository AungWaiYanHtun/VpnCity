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
  final _key = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _activate() async {
    final key = _key.text.trim();
    if (key.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final app = AppScope.of(context);
    final r = await app.activateVip(key);
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(r.ok ? 'VIP activated 🎉' : (r.message ?? 'Activation failed')),
    ));
    if (r.ok) _key.clear();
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
            Text(active ? 'Your key' : 'Activate key',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 10),
            if (active) ...[
              SelectableText(app.vipKey ?? '', style: const TextStyle(fontFamily: 'monospace')),
              const SizedBox(height: 10),
              OutlinedButton(onPressed: app.logoutVip, child: const Text('Remove key')),
            ] else ...[
              TextField(
                controller: _key,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _activate(),
                decoration: InputDecoration(
                  hintText: 'VC-XXXX-XXXX-XXXX',
                  prefixIcon: const Icon(Icons.vpn_key_rounded, color: AppColors.gold),
                  suffixIcon: IconButton(
                    tooltip: 'Paste',
                    icon: const Icon(Icons.content_paste_rounded),
                    onPressed: () async {
                      final d = await Clipboard.getData(Clipboard.kTextPlain);
                      if (d?.text != null) _key.text = d!.text!.trim();
                    },
                  ),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _busy ? null : _activate,
                child: _busy
                    ? const SizedBox(
                        width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Activate'),
              ),
            ],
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
        label: const Text('Buy on Telegram'),
      ),
      const SizedBox(height: 16),
      Center(
        child: SelectableText('Device ID: ${app.storage.deviceId}',
            style: const TextStyle(color: Colors.grey, fontSize: 11)),
      ),
    ]);
  }
}
