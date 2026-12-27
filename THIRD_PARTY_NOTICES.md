# Third-party notices

All UI and app code in `lib/`, `worker/` and `hosting/` was written for VPN City
(MIT, see LICENSE). No GPL source code was copied into this repository.

The APK pulls in these components through Flutter packages (downloaded from
pub.dev at build time, not stored in this repo):

| Component | Comes from | License |
|---|---|---|
| flutter_v2ray_client 3.5.0 | https://pub.dev/packages/flutter_v2ray_client | MIT (c) 2025 Amir Ziari |
| Xray-core (inside `libv2ray.aar`) | https://github.com/XTLS/Xray-core | MPL-2.0 |
| AndroidLibXrayLite (`libv2ray.aar` wrapper) | https://github.com/2dust/AndroidLibXrayLite | LGPL-3.0 |
| badvpn tun2socks (`libtun2socks.so`) | https://github.com/ambrop72/badvpn | BSD-3-Clause |
| mobile_scanner (QR) | https://pub.dev/packages/mobile_scanner | BSD-3-Clause |
| http, shared_preferences, url_launcher | pub.dev (Dart / Flutter team) | BSD-3-Clause |
| Flutter engine & framework | https://flutter.dev | BSD-3-Clause |

If you publish the APK, keep this file (or an "Open-source licenses" screen) with it.
The LGPL / MPL parts are used unmodified as shared libraries; their source is
available at the links above.
