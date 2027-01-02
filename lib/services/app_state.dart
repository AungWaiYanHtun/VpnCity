import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_v2ray_client/flutter_v2ray.dart';

import '../config.dart';
import '../models/server.dart';
import '../data_bundled.dart';
import 'api.dart';
import 'ping_service.dart';
import 'storage.dart';
import 'usage.dart';

enum ConnectResult { ok, noServer, needVip, permissionDenied, badLink, error }

/// Private / LAN ranges excluded from the tunnel when [AppConfig.bypassLan]
/// is on (list from the flutter_v2ray_client README).
const List<String> _lanBypassSubnets = [
  '0.0.0.0/5', '8.0.0.0/7', '11.0.0.0/8', '12.0.0.0/6', '16.0.0.0/4',
  '32.0.0.0/3', '64.0.0.0/2', '128.0.0.0/3', '160.0.0.0/5', '168.0.0.0/6',
  '172.0.0.0/12', '172.32.0.0/11', '172.64.0.0/10', '172.128.0.0/9',
  '173.0.0.0/8', '174.0.0.0/7', '176.0.0.0/4', '192.0.0.0/9',
  '192.128.0.0/11', '192.160.0.0/13', '192.169.0.0/16', '192.170.0.0/15',
  '192.172.0.0/14', '192.176.0.0/12', '192.192.0.0/10', '193.0.0.0/8',
  '194.0.0.0/7', '196.0.0.0/6', '200.0.0.0/5', '208.0.0.0/4', '240.0.0.0/4',
];

class AppState extends ChangeNotifier {
  AppState(this.storage);

  final Storage storage;
  late final V2ray _v2ray = V2ray(onStatusChanged: _onStatus);

  // ---- UI ----
  int navIndex = 0;
  late bool darkTheme = storage.darkTheme;

  // ---- connection ----
  V2RayStatus status = V2RayStatus();
  bool _busy = false;
  int? connectedDelay; // real delay through the tunnel, ms
  bool _verifying = false; // tunnel up, traffic check still running
  bool _wantOn = false; // true from connect() until disconnect()
  DateTime _stoppedAt = DateTime.fromMillisecondsSinceEpoch(0);
  int _session = 0; // bumps on every connect/disconnect
  DateTime _lastStatusAt = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _watchdog;
  Timer? _health;
  Timer? _waitList;
  int _healthFails = 0;
  bool _reconnecting = false;
  String? _lastConfig;
  String _lastRemark = '';
  AppLifecycleListener? _lifecycle;
  String? lastError;
  String? _connectedId;

  // ---- servers ----
  List<VpnServer> _public = [];
  List<VpnServer> _vipUnlocked = [];
  List<VpnServer> custom = [];
  final Map<String, int> pings = {}; // -1 = timeout
  final Set<String> pinging = {};
  /// Ping values used for the list order. Updated only when a ping run
  /// ends, so rows do not jump up and down while results arrive.
  Map<String, int> sortPings = {};
  bool loadingServers = false;
  String? serversError;
  /// true when the Worker says this Device ID is not added yet.
  bool notRegistered = false;
  String? _selectedId;

  /// true when the server list says this build is too old.
  bool get updateRequired => Api.minBuild > AppConfig.appBuild;

  // ---- VIP ----
  String? vipKey;
  DateTime? vipExpires;

  bool get isVip =>
      vipKey != null && vipExpires != null && vipExpires!.isAfter(DateTime.now());

  String get state => status.state; // CONNECTED / CONNECTING / DISCONNECTED
  // Show Connected as soon as the tunnel is up (fast). The traffic check runs
  // in the background and drops the connection if nothing gets through.
  bool get isConnected => state == 'CONNECTED';
  bool get isConnecting => !isConnected && (_busy || state == 'CONNECTING');

  List<VpnServer> get freeServers =>
      _public.where((s) => s.tier == ServerTier.free).toList();

  /// VIP list: real links when unlocked, otherwise the public placeholders.
  List<VpnServer> get vipServers {
    if (isVip && _vipUnlocked.isNotEmpty) return _vipUnlocked;
    return _public.where((s) => s.tier == ServerTier.vip).toList();
  }

  List<VpnServer> get allServers => [...freeServers, ...vipServers, ...custom];

  VpnServer? get selected {
    final all = allServers;
    if (all.isEmpty) return null;
    for (final s in all) {
      if (s.id == _selectedId) return s;
    }
    // default: first free server
    return freeServers.isNotEmpty ? freeServers.first : null;
  }

  // =================================================================
  Future<void> init() async {
    custom = storage.customServers;
    _public = storage.cachedPublic;
    _vipUnlocked = storage.cachedVip;
    _selectedId = storage.selectedId;
    vipKey = storage.vipKey;
    vipExpires = storage.vipExpires;
    notifyListeners();

    try {
      await _v2ray.initialize(
        notificationIconResourceType: 'mipmap',
        notificationIconResourceName: 'ic_launcher',
      );
    } catch (e) {
      lastError = 'VPN engine init failed: $e';
    }

    unawaited(refreshServers());
    unawaited(_recheckVip(force: vipKey == null));
    _watchdog = Timer.periodic(const Duration(seconds: 3), (_) => checkStale());
    // Status updates can pause while the app is in the background; don't
    // count that pause as a dead tunnel when the user comes back.
    _lifecycle = AppLifecycleListener(onResume: () {
      _lastStatusAt = DateTime.now();
      if (_public.isEmpty) unawaited(refreshServers());
    });
    // While this phone has no free list (not activated yet, or the list could
    // not load), ask again every 15 s so servers appear by themselves once
    // the owner activates the Device ID.
    _waitList = Timer.periodic(const Duration(seconds: 15), (_) {
      if (_public.isEmpty && !loadingServers &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        unawaited(refreshServers());
      }
    });
  }

  /// The engine sends a status update every second while the tunnel runs.
  /// If the VPN was stopped outside the app (notification button, Android
  /// settings, another VPN app) that DISCONNECTED event can be missed and the
  /// screen would keep saying "Connected". When updates stop arriving, we
  /// treat the tunnel as down.
  void checkStale() {
    if (status.state != 'CONNECTED' || _reconnecting) return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) return;
    if (DateTime.now().difference(_lastStatusAt) < const Duration(seconds: 15)) return;
    status = V2RayStatus();
    _busy = false;
    _verifying = false;
    connectedDelay = null;
    _connectedId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _watchdog?.cancel();
    _waitList?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }

  void setNav(int i) {
    navIndex = i;
    notifyListeners();
  }

  void toggleTheme() {
    darkTheme = !darkTheme;
    storage.setDarkTheme(darkTheme);
    notifyListeners();
  }

  void _onStatus(V2RayStatus s) {
    // Silent restart: keep showing "Connected" while the engine restarts.
    if (_reconnecting && s.state != 'CONNECTED') return;
    // After the user taps Disconnect the engine keeps sending a few late
    // CONNECTED/CONNECTING updates while it shuts down. Ignore them so the
    // screen does not jump back to "Connecting…".
    if (!_wantOn &&
        s.state != 'DISCONNECTED' &&
        DateTime.now().difference(_stoppedAt) < const Duration(seconds: 6)) {
      return;
    }
    final wasRaw = status.state == 'CONNECTED';
    UsageTracker.instance.feed(s.state, s.download, s.upload);
    status = s;
    _lastStatusAt = DateTime.now();
    if (s.state != 'CONNECTING') _busy = false;
    if (s.state == 'DISCONNECTED') {
      connectedDelay = null;
      _connectedId = null;
      _verifying = false;
    }
    if (!wasRaw && s.state == 'CONNECTED') {
      _verifying = true; // confirm the tunnel actually carries traffic
      unawaited(measureConnectedDelay());
    }
    notifyListeners();
  }

  // ---------------------------------------------------------- servers
  Future<void> refreshServers() async {
    if (loadingServers) return;
    loadingServers = true;
    serversError = null;
    notifyListeners();
    try {
      // Free list and VIP check run side by side, so the spinner stops fast.
      await Future.wait([
        _loadPublic(),
        _recheckVip(force: true).catchError((_) {}),
      ]).timeout(const Duration(seconds: 25), onTimeout: () => []);
    } finally {
      loadingServers = false;
      notifyListeners();
    }
    // Re-test everything after a refresh (links may have changed).
    unawaited(pingList(allServers));
  }

  Future<void> _loadPublic() async {
    try {
      final list = await Api.fetchPublicServers(storage.deviceId,
          connected: isConnected);
      notRegistered = false;
      _public = list.where((s) => s.tier != ServerTier.custom).toList();
      await storage.savePublic(_public);
    } on NotRegisteredException {
      // Not added yet: show the "contact us" card, no servers.
      notRegistered = true;
      _public = [];
      await storage.savePublic(_public);
    } catch (e) {
      if (_public.isEmpty && bundledServersJson.isNotEmpty) {
        try {
          _public = Api.parseServerList(bundledServersJson)
              .where((s) => s.tier != ServerTier.custom)
              .toList();
        } catch (_) {}
      }
      if (_public.isEmpty) serversError = 'Could not load server list';
    }
  }

  /// Real ping: sends a small web request THROUGH each server (like
  /// v2rayNG's "real delay"). A server that is reachable but passes no
  /// traffic now shows red instead of a fake green TCP ping.
  Future<void> pingList(List<VpnServer> list) async {
    final targets = list
        .where((s) => !pinging.contains(s.id))
        .where((s) => s.hasLink || (s.host != null && s.port != null))
        .toList();
    if (targets.isEmpty) return;
    for (final s in targets) {
      pinging.add(s.id);
    }
    notifyListeners();
    // 1) Fast TCP check for all at once, so numbers appear in ~2 seconds.
    final alive = <VpnServer>[];
    await PingService.runPool(
      targets
          .map((s) => () async {
                final ms = (s.host == null || s.port == null)
                    ? 1
                    : await PingService.tcpPing(s.host!, s.port!,
                        timeout: const Duration(seconds: 2));
                if (ms < 0) {
                  pings[s.id] = -1;
                  pinging.remove(s.id);
                } else {
                  if (s.host != null) pings[s.id] = ms;
                  alive.add(s);
                }
                notifyListeners();
              })
          .toList(),
      concurrency: 16,
    );
    // 2) Real test through the server for the reachable ones; replaces the
    //    number (red if no traffic passes). The whole pass is capped at 25 s
    //    so spinners never turn forever; late results still update numbers.
    final real = PingService.runPool(
      alive
          .map((s) => () async {
                var ms = await _realDelay(s);
                // One retry: the engine's test sometimes fails once on
                // mobile data even though the server is fine.
                if (ms < 0) ms = await _realDelay(s);
                // TCP answered but the test request failed: keep it visible
                // as "Weak" instead of hiding a server that may still work.
                pings[s.id] = ms < 0 ? -2 : ms;
                pinging.remove(s.id);
                notifyListeners();
              })
          .toList(),
      concurrency: 3,
    );
    await Future.any<void>([
      real.then((_) {}),
      Future<void>.delayed(const Duration(seconds: 25)),
    ]);
    for (final s in targets) {
      pinging.remove(s.id);
    }
    sortPings = Map.of(pings);
    notifyListeners();
  }

  Future<int> _realDelay(VpnServer s) async {
    if (s.hasLink) {
      try {
        final config = _fixTransport(V2ray.parseFromURL(s.link).getFullConfiguration(), s.link);
        final d = await _v2ray
            .getServerDelay(config: config, url: AppConfig.delayTestUrl)
            .timeout(const Duration(seconds: 6), onTimeout: () => -1);
        return d > 0 ? d : -1;
      } catch (_) {
        // fall through to TCP ping
      }
    }
    if (s.host == null || s.port == null) return -1;
    return PingService.tcpPing(s.host!, s.port!);
  }

  // ---------------------------------------------------------- custom
  /// Adds every supported link found in [text]. Also understands a base64
  /// subscription blob. Returns how many servers were added.
  Future<int> addCustomFromText(String text) async {
    var body = text.trim();
    if (!body.contains('://')) {
      try {
        body = utf8.decode(base64.decode(base64.normalize(body.replaceAll(RegExp(r'\s'), ''))));
      } catch (_) {}
    }
    final links = body
        .split(RegExp(r'[\s]+'))
        .map((e) => e.trim())
        .where(VpnServer.isSupportedLink);
    var added = 0;
    final newOnes = <VpnServer>[];
    for (final l in links) {
      final s = VpnServer.fromLink(l);
      if (s == null) continue;
      if (custom.any((c) => c.link == s.link)) continue;
      custom.add(s);
      newOnes.add(s);
      added++;
    }
    if (added > 0) {
      await storage.saveCustom(custom);
      notifyListeners();
      unawaited(pingList(newOnes));
    }
    return added;
  }

  Future<void> removeCustom(VpnServer s) async {
    custom.removeWhere((c) => c.id == s.id);
    await storage.saveCustom(custom);
    notifyListeners();
  }

  // ---------------------------------------------------------- selection
  /// Returns false if the server is VIP and the user has no VIP.
  Future<bool> select(VpnServer s) async {
    if (s.isVip && (!isVip || !s.hasLink)) return false;
    _selectedId = s.id;
    await storage.setSelectedId(s.id);
    notifyListeners();
    if (isConnected && _connectedId != s.id) {
      await disconnect();
      await Future.delayed(const Duration(milliseconds: 600));
      await connect();
    }
    return true;
  }

  // ---------------------------------------------------------- connect
  Future<ConnectResult> toggle() async {
    if (isConnected || isConnecting) {
      await disconnect();
      return ConnectResult.ok;
    }
    return connect();
  }

  Future<ConnectResult> connect() async {
    final s = selected;
    if (s == null) return ConnectResult.noServer;
    if (s.isVip && (!isVip || !s.hasLink)) return ConnectResult.needVip;
    lastError = null;
    _session++;
    try {
      final parser = V2ray.parseFromURL(s.link);
      final config = _withHttpInbound(_fixTransport(parser.getFullConfiguration(), s.link));
      if (!await _v2ray.requestPermission()) {
        return ConnectResult.permissionDenied;
      }
      _busy = true;
      _wantOn = true;
      notifyListeners();
      _lastConfig = config;
      _lastRemark = s.name;
      await _v2ray.startV2Ray(
        remark: s.name,
        config: config,
        blockedApps: null,
        bypassSubnets: AppConfig.bypassLan ? _lanBypassSubnets : null,
        proxyOnly: false,
        notificationDisconnectButtonName: 'DISCONNECT',
      );
      _connectedId = s.id;
      // Safety: if no CONNECTED event arrives, stop showing the spinner.
      Future.delayed(const Duration(seconds: 20), () {
        if (_busy && !isConnected) {
          _busy = false;
          notifyListeners();
        }
      });
      return ConnectResult.ok;
    } on ArgumentError {
      _busy = false;
      _wantOn = false;
      lastError = 'This server link is not valid';
      notifyListeners();
      return ConnectResult.badLink;
    } catch (e) {
      _busy = false;
      _wantOn = false;
      lastError = e.toString();
      notifyListeners();
      return ConnectResult.error;
    }
  }

  /// Every 30 s check that traffic still passes. Some networks silently drop
  /// a long-lived tunnel while it still says "Connected"; after 2 failed
  /// checks in a row, reconnect to the same server by itself.
  void _startHealth() {
    _health?.cancel();
    _healthFails = 0;
    _health = Timer.periodic(const Duration(seconds: 20), (_) async {
      if (!_wantOn || _reconnecting || _busy) return;
      int d;
      try {
        d = await _v2ray
            .getConnectedServerDelay()
            .timeout(const Duration(seconds: 6), onTimeout: () => -1);
      } catch (_) {
        d = -1;
      }
      if (!_wantOn || _reconnecting) return;
      if (d > 0) {
        _healthFails = 0;
        connectedDelay = d;
        notifyListeners();
        return;
      }
      _healthFails++;
      if (_healthFails >= 2) unawaited(_reconnect());
    });
  }

  /// Restarts the engine quietly on the same server. The screen stays on
  /// "Connected" and the timer keeps running; only stuck connections are
  /// dropped.
  Future<void> _reconnect() async {
    final cfg = _lastConfig;
    if (_reconnecting || cfg == null || !_wantOn) return;
    _reconnecting = true;
    try {
      await _v2ray.stopV2Ray();
      await Future.delayed(const Duration(milliseconds: 800));
      if (!_wantOn) return;
      await _v2ray.startV2Ray(
        remark: _lastRemark,
        config: cfg,
        blockedApps: null,
        bypassSubnets: AppConfig.bypassLan ? _lanBypassSubnets : null,
        proxyOnly: false,
        notificationDisconnectButtonName: 'DISCONNECT',
      );
      await Future.delayed(const Duration(seconds: 3));
    } catch (_) {
    } finally {
      _lastStatusAt = DateTime.now();
      _reconnecting = false;
      _healthFails = 0;
    }
  }

  Future<void> disconnect() async {
    _health?.cancel();
    _health = null;
    _wantOn = false;
    _stoppedAt = DateTime.now();
    _session++;
    _busy = false;
    _verifying = false;
    status = V2RayStatus();
    connectedDelay = null;
    _connectedId = null;
    notifyListeners(); // update the screen at once, before the engine stops
    try {
      await _v2ray.stopV2Ray();
    } catch (_) {}
    _busy = false;
    _verifying = false;
    status = V2RayStatus();
    connectedDelay = null;
    _connectedId = null;
    notifyListeners();
  }

  Future<void> measureConnectedDelay() async {
    // Ask the real delay through the tunnel a few times. A server that
    // connects but passes no traffic returns -1 (or throws) every time;
    // in that case we drop the connection instead of showing "Connected".
    final session = _session;
    bool stale() => session != _session || state != 'CONNECTED';
    int d = -1;
    for (var i = 0; i < 3; i++) {
      if (stale()) return; // user disconnected or switched server
      try {
        d = await _v2ray
            .getConnectedServerDelay()
            .timeout(const Duration(seconds: 10), onTimeout: () => -1);
      } catch (_) {
        d = -1;
      }
      if (d > 0) break;
      await Future.delayed(const Duration(seconds: 1));
    }
    if (stale()) return;
    if (d > 0) {
      connectedDelay = d;
      _verifying = false;
      notifyListeners();
      _startHealth();
      // VIP check may be blocked without the tunnel; retry now that it's up.
      if (!isVip) unawaited(_recheckVip(force: true));
      unawaited(refreshServers());
    } else if (status.download > 2048) {
      // The ping test failed (slow or blocked test URL) but real data is
      // coming back through the tunnel, so the connection works. Keep it.
      _verifying = false;
      notifyListeners();
      _startHealth();
    } else {
      // Tunnel is up but nothing gets through: treat as a failed connection.
      lastError = 'Server connected but no internet. Try another server.';
      connectedDelay = null;
      await disconnect();
    }
  }

  // ---------------------------------------------------------- VIP
  /// Direct first; if the network blocks it and the VPN is on, ask again
  /// through the tunnel's local HTTP proxy.
  Future<VipResult> _checkVip() async {
    // When the VPN is on, the direct request is usually blocked, so try
    // through the tunnel first.
    if (isConnected) {
      final p = await Api.checkVip('', storage.deviceId, viaProxy: true);
      if (p.ok || p.invalid) return p;
    }
    return Api.checkVip('', storage.deviceId);
  }

  /// The link parser does not know "httpupgrade": it leaves out the path and
  /// host, so the server rejects the tunnel. Fill them in from the link.
  String _fixTransport(String config, String link) {
    try {
      final q = Uri.parse(link.split('#').first).queryParameters;
      if ((q['type'] ?? '') != 'httpupgrade') return config;
      final j = jsonDecode(config) as Map<String, dynamic>;
      final outs = j['outbounds'];
      if (outs is List && outs.isNotEmpty && outs.first is Map) {
        final o = outs.first as Map;
        final ss = (o['streamSettings'] as Map?) ?? {};
        ss['network'] = 'httpupgrade';
        final host = (q['host'] ?? '').isNotEmpty ? q['host']! : Uri.parse(link).host;
        ss['httpupgradeSettings'] = {'path': q['path'] ?? '/', 'host': host};
        o['streamSettings'] = ss;
      }
      return jsonEncode(j);
    } catch (_) {
      return config;
    }
  }

  /// Adds a local HTTP proxy inbound (127.0.0.1:10808) so the app itself
  /// can reach the VIP Worker through the tunnel.
  String _withHttpInbound(String config) {
    try {
      final j = jsonDecode(config) as Map<String, dynamic>;
      final inbounds = (j['inbounds'] as List?) ?? [];
      inbounds.add({
        'tag': 'app-http',
        'port': Api.localHttpProxyPort,
        'listen': '127.0.0.1',
        'protocol': 'http',
        'settings': {'allowTransparent': false},
      });
      j['inbounds'] = inbounds;
      // Drop stuck connections quickly and keep the tunnel's TCP alive, so
      // traffic resumes by itself after the line blips.
      j['policy'] = {
        'levels': {
          '0': {'handshake': 4, 'connIdle': 60, 'uplinkOnly': 1, 'downlinkOnly': 1}
        }
      };
      final outs = j['outbounds'];
      if (outs is List && outs.isNotEmpty && outs.first is Map) {
        final o = outs.first as Map;
        final ss = (o['streamSettings'] as Map?) ?? {};
        final so = (ss['sockopt'] as Map?) ?? {};
        so['tcpKeepAliveIdle'] = 30;
        so['tcpKeepAliveInterval'] = 15;
        ss['sockopt'] = so;
        o['streamSettings'] = ss;
      }
      return jsonEncode(j);
    } catch (_) {
      return config;
    }
  }

  /// Asks the Worker whether the owner turned VIP on for this device ID.
  Future<VipResult> activateVip() async {
    final r = await _checkVip();
    if (r.ok) {
      vipKey = storage.deviceId;
      vipExpires = r.expires;
      _vipUnlocked = r.servers;
      await storage.saveVipKey(vipKey!, vipExpires!);
      await storage.saveVip(_vipUnlocked);
      notifyListeners();
      unawaited(pingList(_vipUnlocked));
    }
    return r;
  }

  /// Checks this device's VIP on start, on refresh, and every few hours.
  Future<void> _recheckVip({bool force = false}) async {
    final last = storage.vipCheckedAt;
    if (!force && vipKey != null && last != null &&
        DateTime.now().difference(last) < AppConfig.vipRecheck) {
      return;
    }
    final r = await _checkVip();
    if (r.ok) {
      final first = vipKey == null;
      vipKey = storage.deviceId;
      vipExpires = r.expires;
      _vipUnlocked = r.servers;
      await storage.saveVipKey(vipKey!, r.expires!);
      await storage.saveVip(_vipUnlocked);
      if (first) unawaited(pingList(_vipUnlocked));
    } else if (r.invalid && vipKey != null) {
      await logoutVip();
    }
    notifyListeners();
  }

  Future<void> logoutVip() async {
    vipKey = null;
    vipExpires = null;
    _vipUnlocked = [];
    await storage.clearVip();
    final s = selected;
    if (s != null && s.isVip && isConnected) await disconnect();
    notifyListeners();
  }
}
