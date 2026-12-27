import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_scope.dart';
import 'qr_scan_page.dart';
import 'theme.dart';

Future<void> showAddCustomSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _AddCustomSheet(),
  );
}

class _AddCustomSheet extends StatefulWidget {
  const _AddCustomSheet();
  @override
  State<_AddCustomSheet> createState() => _AddCustomSheetState();
}

class _AddCustomSheetState extends State<_AddCustomSheet> {
  final _ctrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save(String text) async {
    if (text.trim().isEmpty) return;
    setState(() => _saving = true);
    final app = AppScope.of(context);
    final n = await app.addCustomFromText(text);
    if (!mounted) return;
    setState(() => _saving = false);
    final messenger = ScaffoldMessenger.of(context);
    if (n > 0) {
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text('Added $n server${n == 1 ? '' : 's'}')));
    } else {
      messenger.showSnackBar(const SnackBar(
          content: Text('No valid vless / vmess / trojan / ss link found (or already added).')));
    }
  }

  Future<void> _fromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    if (!mounted) return;
    if (text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Clipboard is empty')));
      return;
    }
    _ctrl.text = text;
    await _save(text);
  }

  Future<void> _fromQr() async {
    final code = await Navigator.of(context)
        .push<String>(MaterialPageRoute(builder: (_) => const QrScanPage()));
    if (code == null || !mounted) return;
    _ctrl.text = code;
    await _save(code);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Add custom server',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('Paste one or more links (vless://, vmess://, trojan://, ss://) '
            'or a base64 subscription.',
            style: TextStyle(color: Colors.grey, fontSize: 13)),
        const SizedBox(height: 12),
        TextField(
          controller: _ctrl,
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(hintText: 'vless://...'),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _saving ? null : _fromClipboard,
              icon: const Icon(Icons.content_paste_rounded, color: AppColors.gold),
              label: const Text('Clipboard'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _saving ? null : _fromQr,
              icon: const Icon(Icons.qr_code_scanner_rounded, color: AppColors.gold),
              label: const Text('Scan QR'),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: _saving ? null : () => _save(_ctrl.text),
          child: _saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Save'),
        ),
      ]),
    );
  }
}
