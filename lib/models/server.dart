import 'package:flutter_v2ray_client/flutter_v2ray.dart';

enum ServerTier { free, vip, custom }

ServerTier tierFromString(String? s) {
  switch ((s ?? 'free').toLowerCase().trim()) {
    case 'vip':
    case 'premium':
      return ServerTier.vip;
    case 'custom':
      return ServerTier.custom;
    default:
      return ServerTier.free;
  }
}

class VpnServer {
  VpnServer({
    required this.id,
    required this.name,
    required this.countryCode,
    required this.link,
    required this.tier,
    String? host,
    int? port,
  }) {
    _host = host;
    _port = port;
    if ((_host == null || _port == null) && link.isNotEmpty) {
      try {
        final p = V2ray.parseFromURL(link);
        _host ??= p.address;
        _port ??= p.port;
      } catch (_) {}
    }
  }

  final String id;
  final String name;
  final String countryCode;

  /// Share link (vless:// vmess:// trojan:// ss://). Empty for a locked VIP
  /// placeholder coming from the public list.
  final String link;
  final ServerTier tier;
  String? _host;
  int? _port;

  String? get host => (_host == null || _host!.isEmpty) ? null : _host;
  int? get port => _port;
  bool get isVip => tier == ServerTier.vip;
  bool get hasLink => link.isNotEmpty;

  factory VpnServer.fromJson(Map<String, dynamic> j, {ServerTier? forceTier}) {
    final link = (j['link'] ?? j['url'] ?? '').toString().trim();
    final name = (j['name'] ?? j['remark'] ?? '').toString().trim();
    final cc = (j['country'] ?? j['country_code'] ?? j['cc'] ?? '')
        .toString()
        .trim()
        .toUpperCase();
    final tier = forceTier ?? tierFromString(j['tier']?.toString());
    final port = j['port'] is int
        ? j['port'] as int
        : int.tryParse(j['port']?.toString() ?? '');
    return VpnServer(
      id: (j['id'] ?? '${tier.name}:$cc:$name:${link.hashCode}').toString(),
      name: name.isEmpty ? 'Server' : name,
      countryCode: cc,
      link: link,
      tier: tier,
      host: j['host']?.toString(),
      port: port,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'country': countryCode,
        'link': link,
        'tier': tier.name,
        if (_host != null) 'host': _host,
        if (_port != null) 'port': _port,
      };

  /// Build a server from a pasted share link (Custom tab).
  static VpnServer? fromLink(String link) {
    link = link.trim();
    if (!isSupportedLink(link)) return null;
    try {
      final p = V2ray.parseFromURL(link);
      // Make sure a config can actually be produced.
      p.getFullConfiguration();
      final remark = p.remark.trim();
      return VpnServer(
        id: 'custom:${link.hashCode}',
        name: remark.isEmpty ? '${p.address}:${p.port}' : remark,
        countryCode: guessCountry(remark),
        link: link,
        tier: ServerTier.custom,
        host: p.address,
        port: p.port,
      );
    } catch (_) {
      return null;
    }
  }

  static bool isSupportedLink(String s) {
    final l = s.toLowerCase();
    return l.startsWith('vless://') ||
        l.startsWith('vmess://') ||
        l.startsWith('trojan://') ||
        l.startsWith('ss://');
  }

  /// Picks a country code from a remark like "🇸🇬 Singapore" or "SG-01".
  static String guessCountry(String remark) {
    final runes = remark.runes.toList();
    for (var i = 0; i + 1 < runes.length; i++) {
      final a = runes[i], b = runes[i + 1];
      if (a >= 0x1F1E6 && a <= 0x1F1FF && b >= 0x1F1E6 && b <= 0x1F1FF) {
        return String.fromCharCodes([a - 0x1F1E6 + 65, b - 0x1F1E6 + 65]);
      }
    }
    final m = RegExp(r'^([A-Za-z]{2})(?:[\s\-_|]|$)').firstMatch(remark.trim());
    return m?.group(1)?.toUpperCase() ?? '';
  }
}
