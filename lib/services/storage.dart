import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/server.dart';

/// Small wrapper around SharedPreferences (everything is stored on-device).
class Storage {
  Storage(this._p);
  final SharedPreferences _p;

  static Future<Storage> open() async =>
      Storage(await SharedPreferences.getInstance());

  static const _kCustom = 'custom_servers';
  static const _kPublicCache = 'public_servers_cache';
  static const _kVipCache = 'vip_servers_cache';
  static const _kSelected = 'selected_server';
  static const _kTheme = 'theme_dark';
  static const _kVipKey = 'vip_key';
  static const _kVipExpires = 'vip_expires';
  static const _kVipChecked = 'vip_checked';
  static const _kDeviceId = 'device_id';

  List<VpnServer> _readList(String key, {ServerTier? tier}) {
    final raw = _p.getString(key);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((e) => VpnServer.fromJson(Map<String, dynamic>.from(e),
              forceTier: tier))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _writeList(String key, List<VpnServer> list) =>
      _p.setString(key, jsonEncode(list.map((e) => e.toJson()).toList()));

  List<VpnServer> get customServers =>
      _readList(_kCustom, tier: ServerTier.custom);
  Future<void> saveCustom(List<VpnServer> l) => _writeList(_kCustom, l);

  List<VpnServer> get cachedPublic => _readList(_kPublicCache);
  Future<void> savePublic(List<VpnServer> l) => _writeList(_kPublicCache, l);

  List<VpnServer> get cachedVip => _readList(_kVipCache, tier: ServerTier.vip);
  Future<void> saveVip(List<VpnServer> l) => _writeList(_kVipCache, l);

  String? get selectedId => _p.getString(_kSelected);
  Future<void> setSelectedId(String id) => _p.setString(_kSelected, id);

  bool get darkTheme => _p.getBool(_kTheme) ?? true;
  Future<void> setDarkTheme(bool v) => _p.setBool(_kTheme, v);

  String? get vipKey => _p.getString(_kVipKey);
  DateTime? get vipExpires {
    final s = _p.getString(_kVipExpires);
    return s == null ? null : DateTime.tryParse(s);
  }

  DateTime? get vipCheckedAt {
    final s = _p.getString(_kVipChecked);
    return s == null ? null : DateTime.tryParse(s);
  }

  Future<void> saveVipKey(String key, DateTime expires) async {
    await _p.setString(_kVipKey, key);
    await _p.setString(_kVipExpires, expires.toIso8601String());
    await _p.setString(_kVipChecked, DateTime.now().toIso8601String());
  }

  Future<void> clearVip() async {
    await _p.remove(_kVipKey);
    await _p.remove(_kVipExpires);
    await _p.remove(_kVipChecked);
    await _p.remove(_kVipCache);
  }

  /// Random id for this install; the Worker uses it to limit devices per key.
  String get deviceId {
    var id = _p.getString(_kDeviceId);
    if (id == null) {
      final r = Random.secure();
      id = List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'))
          .join();
      _p.setString(_kDeviceId, id);
    }
    return id;
  }
}
