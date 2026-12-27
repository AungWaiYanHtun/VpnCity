import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_v2ray_client/flutter_v2ray.dart';
import 'package:vpn_city/models/server.dart';
import 'package:vpn_city/services/api.dart';
import 'package:vpn_city/utils/format.dart';

void main() {
  test('sample servers.json parses and every link builds an Xray config', () {
    final body = File('hosting/servers.json').readAsStringSync();
    final list = Api.parseServerList(body);
    expect(list, isNotEmpty);
    for (final s in list.where((s) => s.hasLink)) {
      final cfg = jsonDecode(V2ray.parseFromURL(s.link).getFullConfiguration()) as Map;
      expect(cfg['outbounds'], isNotEmpty, reason: s.name);
      expect(s.host, isNotNull, reason: s.name);
      expect(s.port, isNotNull, reason: s.name);
    }
  });

  test('VIP example links parse (reality+grpc, trojan+ws, vless+tls)', () {
    final list = jsonDecode(File('hosting/vip_servers.example.json').readAsStringSync()) as List;
    for (final e in list) {
      final s = VpnServer.fromJson(Map<String, dynamic>.from(e as Map), forceTier: ServerTier.vip);
      final cfg = jsonDecode(V2ray.parseFromURL(s.link).getFullConfiguration()) as Map;
      final out = (cfg['outbounds'] as List).first as Map;
      expect(out['streamSettings'], isNotNull);
    }
  });

  test('custom link + flags', () {
    final s = VpnServer.fromLink('trojan://pw@1.2.3.4:443?security=tls&type=ws&path=%2Fx#%F0%9F%87%B8%F0%9F%87%AC%20SG%20Node');
    expect(s, isNotNull);
    expect(s!.countryCode, 'SG');
    expect(s.port, 443);
    expect(flagEmoji('MM'), '🇲🇲');
    expect(flagEmoji(''), '🌐');
    expect(VpnServer.fromLink('http://nope'), isNull);
  });
}
