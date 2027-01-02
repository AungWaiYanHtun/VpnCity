import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api_mirror.dart';
import '../config.dart';
import '../services/api.dart';
import '../services/usage.dart';
import 'app_scope.dart';
import 'theme.dart';

class VipPage extends StatefulWidget {
  const VipPage({super.key});
  @override
  State<VipPage> createState() => _VipPageState();
}

class _VipPageState extends State<VipPage> {
  bool _busy = false;
  // Free-servers plan from the Worker (VIP comes from the app's own check).
  bool _freeOn = false;
  DateTime? _freeExp;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPlan());
  }

  Future<void> _loadPlan() async {
    if (!mounted) return;
    final r = await Api.planStatus(AppScope.of(context).storage.deviceId);
    if (!mounted || r == null) return;
    final exp = DateTime.tryParse(r['expires']?.toString() ?? '');
    setState(() {
      _freeOn = r['active'] == true && r['plan'] == 'Free' && exp != null;
      _freeExp = exp;
    });
  }

  Future<void> _check() async {
    setState(() => _busy = true);
    final app = AppScope.of(context);
    final r = await app.activateVip();
    await _loadPlan();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(r.ok
          ? 'VIP activated 🎉'
          : _freeOn
              ? 'Free servers active until ${_date(_freeExp!)}'
              : (r.invalid ? 'Not active for this device yet' : (r.message ?? 'Check failed'))),
    ));
  }

  Future<void> _copyId(String id) async {
    await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Device ID copied')));
  }

  Future<void> _openBot(String id) async {
    await Clipboard.setData(ClipboardData(text: id));
    final url = '$telegramBotUrl?start=$id';
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Open $url')));
    }
  }

  Future<void> _openSupport() async {
    final ok = await launchUrl(Uri.parse(AppConfig.supportUrl), mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Open ${AppConfig.supportUrl}')));
    }
  }

  Widget _supportBtn(Color bg, Color fg) => Material(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _openSupport,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.support_agent_rounded, size: 18, color: fg),
              const SizedBox(width: 5),
              Text('Support', style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 13)),
            ]),
          ),
        ),
      );

  String _date(DateTime d) {
    final l = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${l.year}-${two(l.month)}-${two(l.day)}';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final active = app.isVip;
    final id = app.storage.deviceId;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final sub = dark ? Colors.white60 : Colors.black54;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      active
          ? _activeCard(app.vipExpires!, id, 'VIP Active')
          : _freeOn
              ? _activeCard(_freeExp!, id, 'Free servers Active')
              : _inactiveCard(id),
      const SizedBox(height: 18),
      _title('Data usage'),
      const SizedBox(height: 10),
      _usage(sub),
      const SizedBox(height: 12),
      _chart(sub),
      const SizedBox(height: 20),
      _title('Free server plans'),
      const SizedBox(height: 14),
      _plans(sub),
      const SizedBox(height: 14),
      const Text('🔥 Discount prices for Free servers',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 15)),
      const SizedBox(height: 4),
      Text('💎 VIP servers: coming soon',
          textAlign: TextAlign.center, style: TextStyle(color: sub, fontSize: 13)),
      const SizedBox(height: 2),
      Text('To buy, message our Telegram bot with your Device ID',
          textAlign: TextAlign.center, style: TextStyle(color: sub, fontSize: 13)),
      const SizedBox(height: 16),
      FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF229ED9),
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        ),
        onPressed: () => _openBot(id),
        icon: const Icon(Icons.send_rounded),
        label: const Text('Buy on Telegram bot',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      ),
      const SizedBox(height: 10),
      OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.gold,
          side: const BorderSide(color: AppColors.gold, width: 1.5),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        ),
        onPressed: _busy ? null : _check,
        child: _busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : Text(active || _freeOn ? 'Refresh' : 'Check status',
                style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    ]);
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      );

  Widget _idRow(String id, Color c) => Row(children: [
        Text('ID  ', style: TextStyle(color: c, fontWeight: FontWeight.w700)),
        Text(id,
            style: TextStyle(
                color: c, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontFamily: 'monospace')),
        const SizedBox(width: 4),
        InkWell(
          onTap: () => _copyId(id),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(Icons.copy_rounded, size: 18, color: c),
          ),
        ),
      ]);

  Widget _activeCard(DateTime exp, String id, String title) {
    final left = exp.difference(DateTime.now()).inHours / 24;
    final days = left.ceil().clamp(0, 9999);
    final frac = (left / 30).clamp(0.03, 1.0);
    const ink = Color(0xFF1E1440);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.gold, Color(0xFFE59400)]),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 56, height: 56,
            decoration: const BoxDecoration(color: ink, shape: BoxShape.circle),
            child: const Icon(Icons.star_rounded, color: AppColors.gold, size: 34),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(title,
                    style: const TextStyle(color: Colors.black, fontSize: 22, fontWeight: FontWeight.w900)),
              ),
              _idRow(id, const Color(0xFF3C2800)),
            ]),
          ),
          const SizedBox(width: 8),
          _supportBtn(ink, AppColors.gold),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: Text('Expires ${_date(exp)}',
                style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w800)),
          ),
          Text('$days days left',
              style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: frac.toDouble(),
            minHeight: 12,
            color: ink,
            backgroundColor: const Color(0x55000000),
          ),
        ),
        const SizedBox(height: 10),
        const Text('Owner: ${AppConfig.ownerName}',
            style: TextStyle(color: Color(0xFF3C2800), fontSize: 12.5)),
      ]),
    );
  }

  Widget _inactiveCard(String id) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = dark ? Colors.white : Colors.black87;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.6), width: 1.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.25), shape: BoxShape.circle),
            child: const Icon(Icons.lock_rounded, color: Colors.grey, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Not active',
                  style: TextStyle(color: fg, fontSize: 22, fontWeight: FontWeight.w900)),
              _idRow(id, AppColors.gold),
            ]),
          ),
          const SizedBox(width: 8),
          _supportBtn(AppColors.gold, const Color(0xFF1E1440)),
        ]),
        const SizedBox(height: 12),
        Text('Discount: Free servers from \$1 a month (was \$3). Send your Device ID to our Telegram bot.',
            style: TextStyle(color: fg.withValues(alpha: 0.75), height: 1.4)),
        const SizedBox(height: 10),
        Text('Owner: ${AppConfig.ownerName}',
            style: TextStyle(color: fg.withValues(alpha: 0.55), fontSize: 12.5)),
      ]),
    );
  }

  Widget _usage(Color sub) {
    final u = UsageTracker.instance;
    final now = DateTime.now();
    final items = [
      ['Today', u.day(now), true],
      ['Month', u.month(now), false],
      ['Total', u.total, false],
    ];
    return Row(children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) const SizedBox(width: 10),
        Expanded(child: _tile(items[i][0] as String, items[i][1] as List<int>, items[i][2] as bool, sub)),
      ],
    ]);
  }

  Widget _tile(String label, List<int> v, bool hi, Color sub) {
    final parts = UsageTracker.fmt(v[0] + v[1]).split(' ');
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(children: [
          Text(label, style: TextStyle(color: sub, fontSize: 13)),
          const SizedBox(height: 6),
          FittedBox(
            child: Text(parts[0],
                style: TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w900, color: hi ? AppColors.gold : null)),
          ),
          Text(parts[1], style: TextStyle(color: sub, fontSize: 12)),
        ]),
      ),
    );
  }

  Widget _chart(Color sub) {
    final u = UsageTracker.instance;
    final data = u.last7();
    final maxV = data.map((e) => e.value).fold<int>(1, (a, b) => b > a ? b : a);
    final m = u.month(DateTime.now());
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(children: [
          Row(children: [
            const Expanded(
                child: Text('Last 7 days', style: TextStyle(fontWeight: FontWeight.w800))),
            Text('↓ ${UsageTracker.fmt(m[0])}  ↑ ${UsageTracker.fmt(m[1])}',
                style: TextStyle(color: sub, fontSize: 12)),
          ]),
          const SizedBox(height: 14),
          SizedBox(
            height: 110,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < data.length; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Tooltip(
                      message: UsageTracker.fmt(data[i].value),
                      child: Container(
                        height: 6 + 104 * data[i].value / maxV,
                        decoration: BoxDecoration(
                          color: i == data.length - 1
                              ? AppColors.gold
                              : const Color(0xFF5A5A96),
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 6),
          Row(children: [
            for (final e in data)
              Expanded(
                child: Text(names[e.key.weekday - 1],
                    textAlign: TextAlign.center, style: TextStyle(color: sub, fontSize: 11)),
              ),
          ]),
          const SizedBox(height: 4),
          Text('Counted on this phone', style: TextStyle(color: sub, fontSize: 11)),
        ]),
      ),
    );
  }

  Widget _plans(Color sub) {
    return Row(children: [
      for (var i = 0; i < AppConfig.vipPrices.length; i++) ...[
        if (i > 0) const SizedBox(width: 10),
        Expanded(child: _plan(AppConfig.vipPrices[i], i == 1, sub)),
      ],
    ]);
  }

  Widget _plan(List<String> p, bool sel, Color sub) {
    return Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: sel ? AppColors.gold : Colors.grey.withValues(alpha: 0.35), width: 2),
        ),
        child: Column(children: [
          Text(p[0], style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900)),
          Text(p[1], style: TextStyle(color: sub, fontSize: 13)),
          const SizedBox(height: 8),
          if (p.length > 4)
            Text(p[4],
                style: TextStyle(
                    color: sub, fontSize: 14, decoration: TextDecoration.lineThrough)),
          Text(p[2],
              style: const TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.gold)),
        ]),
      ),
      if (p[3].isNotEmpty)
        Positioned(
          top: -11,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
                color: AppColors.gold, borderRadius: BorderRadius.circular(12)),
            child: Text(p[3],
                style: const TextStyle(
                    color: Colors.black, fontSize: 11, fontWeight: FontWeight.w800)),
          ),
        ),
    ]);
  }
}
