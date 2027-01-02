/// ============================================================
///  VPN City - EDIT THIS FILE ONLY (owner settings)
///  ဒီဖိုင်တစ်ခုတည်းကိုသာ ပြင်ပါ
/// ============================================================
class AppConfig {
  AppConfig._();

  /// App name shown in the top bar ("VPN" + gold "City").
  static const String appName = 'VPN City';

  /// Public server list (free servers + VIP placeholders without links).
  /// Host `hosting/servers.json` on GitHub (raw link), Gist (raw link)
  /// or Cloudflare Pages and paste the URL here.
  static const String serversJsonUrl = ''; // lists now live in the private Worker repo

  /// This app's build number. Keep it equal to the number after '+' in
  /// pubspec.yaml `version:` (1.0.1+2 -> 2). If servers_v2.json says
  /// "min_build" is bigger than this, the app shows "Update required".
  static const int appBuild = 2;

  /// Cloudflare Worker that checks VIP keys and returns VIP links.
  /// (see worker/worker.js). No trailing slash.
  static const String vipApiUrl =
      'https://vpncity-worker.aungwaiyanhtun786.workers.dev';

  /// "Buy on Telegram" button opens this link.
  static const String telegramUrl = 'https://t.me/JoeYDYer';

  /// VIP page "Support" button opens this (owner's Telegram account).
  static const String supportUrl = 'https://t.me/JoeYDYer';

  /// Owner name shown on the VIP page.
  static const String ownerName = 'Aung Wai Yan Htun';

  /// VIP prices shown on the VIP page: months, price, tag, old price (crossed out).
  static const List<List<String>> vipPrices = [
    ['1', 'Month', '\$1', '-67%', '\$3'],
    ['3', 'Months', '\$2', '-75%', '\$8'],
    ['6', 'Months', '\$4', '-73%', '\$15'],
  ];

  /// Plans text shown on the VIP page.
  static const String vipPlansText = '''
💎 VIP
✓ Fast VIP servers, no limits
✓ FREE 7-day trial: join our Telegram channel
✓ Plans & prices: open the shop in Telegram
✓ VIP turns on right after payment''';

  /// TCP ping timeout and colour thresholds (milliseconds).
  static const Duration pingTimeout = Duration(seconds: 3);

  /// URL fetched through each server for the real ping.
  static const String delayTestUrl = 'https://www.google.com/generate_204';
  static const int pingGoodMs = 300;
  static const int pingOkMs = 800;

  /// Do not route LAN / private addresses through the VPN.
  static const bool bypassLan = true;

  /// How often the app re-checks the VIP key with the Worker (on start-up
  /// it always re-checks when online).
  static const Duration vipRecheck = Duration(hours: 6);
}
