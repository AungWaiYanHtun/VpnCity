# VPN City

Android VPN client (Flutter + Xray-core) in the style of N4 VPN: dark theme with gold
accent, big connect button, Free / VIP / Custom server tabs, ping, VIP keys sold on Telegram.

**Burmese step-by-step guide: [README_MY.md](README_MY.md)**

## What is where

| Path | What |
|---|---|
| `lib/config.dart` | **The only file you need to edit**: servers.json URL, VIP Worker URL, Telegram link, plan text |
| `lib/` | App code (Home, Servers, VIP pages, Xray engine wrapper, ping, storage) |
| `hosting/servers.json` | Sample public server list (free servers + VIP placeholders with no links) |
| `hosting/vip_servers.example.json` | Sample VIP list to paste into Cloudflare KV (`vip_servers`) |
| `worker/worker.js` | Cloudflare Worker: checks VIP key + expiry + device limit in KV, returns VIP links |
| `.github/workflows/build.yml` | Builds release APKs (arm64, armv7, x86_64 + universal) and uploads them as an artifact |
| `BUILD_WORKFLOW_COPY.txt` | Same workflow as plain text, for copy-pasting on a phone |

## Engine

[`flutter_v2ray_client` 3.5.0](https://pub.dev/packages/flutter_v2ray_client) (MIT, Xray v26.9.9,
Android VpnService). Share links supported by its parser: `vless://`, `vmess://`, `trojan://`,
`ss://` (also `socks://`, `hysteria2://`), transports tcp / ws / grpc / xhttp / h2, security
tls / reality.

## servers.json format

```json
{ "servers": [
  { "name": "Singapore 1", "country": "SG", "tier": "free", "link": "vless://..." },
  { "name": "VIP Japan",   "country": "JP", "tier": "vip",  "link": "", "host": "vip-jp.example.com", "port": 443 }
]}
```
`tier` is `free` or `vip`. VIP entries in the public file should have an empty `link`
(they are shown locked). `host`/`port` are optional, only used for the ping display.

## VIP flow

1. App sends `POST {vipApiUrl}/vip` `{"key": "...", "device": "<install id>"}`.
2. Worker reads `key:<KEY>` from KV, checks `expires` and `maxDevices`, returns
   `{"ok": true, "expires": "...", "servers": [...]}` with the links from KV `vip_servers`.
3. App caches the VIP links on the device and re-checks every 6 h / on refresh; an
   expired or deleted key removes them.

Admin URLs (open in any browser): `/admin/addkey?token=ADMIN_TOKEN&days=30&devices=2&note=Name`,
`/admin/extend?...&key=..&days=30`, `/admin/delkey?...&key=..`, `/admin/resetdevices?...&key=..`,
`/admin/keys?token=...`.

## Build

GitHub Actions (`build.yml`) with Flutter **3.47.9** pinned. Flutter 3.50+ requires Android
Gradle Plugin 9, which the plugin (AGP 8.13 Groovy build) is not yet verified with; bump
only after testing. Signing: secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`,
`KEY_PASSWORD`; without them the APK is debug-signed. Run the workflow manually with
"make_keystore" ticked once to generate a keystore.

Local: `flutter pub get && flutter build apk --release --split-per-abi`.
