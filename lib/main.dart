import 'services/usage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config.dart';
import 'services/api.dart';
import 'services/app_state.dart';
import 'services/storage.dart';
import 'ui/app_scope.dart';
import 'ui/festive.dart';
import 'ui/home_page.dart';
import 'ui/servers_view.dart';
import 'ui/theme.dart';
import 'ui/vip_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await Storage.open();
  await UsageTracker.instance.load();
  final state = AppState(storage);
  runApp(VpnCityApp(state: state));
  await state.init();
}

class VpnCityApp extends StatelessWidget {
  const VpnCityApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: state.darkTheme ? ThemeMode.dark : ThemeMode.light,
          home: const RootShell(),
        ),
      ),
    );
  }
}

class RootShell extends StatelessWidget {
  const RootShell({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    SystemChrome.setSystemUIOverlayStyle(
        dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark);
    if (app.updateRequired) return const UpdateRequiredPage();
    final title = Text.rich(
          TextSpan(children: [
            TextSpan(
                text: 'VPN ',
                style: TextStyle(color: dark ? Colors.white : Colors.black87)),
            const TextSpan(text: 'City', style: TextStyle(color: AppColors.gold)),
          ]),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 0.5),
        );
    final nav = NavigationBar(
      height: festiveOn ? 62 : 66,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      selectedIndex: app.navIndex,
      onDestinationSelected: app.setNav,
      backgroundColor: festiveOn ? Colors.transparent : null,
      destinations: const [
        NavigationDestination(icon: Icon(Icons.power_settings_new_rounded), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.dns_rounded), label: 'Servers'),
        NavigationDestination(icon: Icon(Icons.workspace_premium_rounded), label: 'VIP'),
      ],
    );
    return FestiveBackground(
      child: Scaffold(
      backgroundColor: festiveOn ? Colors.transparent : null,
      appBar: AppBar(
        backgroundColor: festiveOn ? Colors.transparent : null,
        leadingWidth: 76,
        leading: festiveOn ? const Center(child: YearPill()) : null,
        title: festiveOn
            ? Stack(clipBehavior: Clip.none, children: [
                title,
                const Positioned(left: -12, top: -13, child: SantaHat(size: 24)),
              ])
            : title,
        bottom: festiveOn
            ? const PreferredSize(preferredSize: Size.fromHeight(30), child: ChristmasLights())
            : null,
        actions: [
          IconButton(
            tooltip: dark ? 'Light mode' : 'Dark mode',
            onPressed: app.toggleTheme,
            icon: Icon(dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                color: AppColors.gold),
          ),
        ],
      ),
      body: IndexedStack(
        index: app.navIndex,
        children: const [HomePage(), ServersPage(), VipPage()],
      ),
      bottomNavigationBar: festiveOn
          ? SafeArea(
              top: false,
              child: GlowBorder(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                radius: 28,
                colors: const [Color(0xFF5A78FF), Color(0xFFAA5AFF), Color(0xFFFF5AA0)],
                // NavigationBar has its own SafeArea; without this it adds the status
                // bar height on top and the bar looks twice as tall.
                child: MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    removeBottom: true,
                    removeLeft: true,
                    removeRight: true,
                    child: nav),
              ),
            )
          : nav,
      ),
    );
  }
}

/// Shown instead of the app when servers_v2.json has a bigger "min_build".
class UpdateRequiredPage extends StatelessWidget {
  const UpdateRequiredPage({super.key});

  @override
  Widget build(BuildContext context) {
    final url = Api.updateUrl ?? AppConfig.telegramUrl;
    final msg = Api.updateMessage ??
        'App အသစ်ထွက်ပါပြီ။ ဆက်သုံးရန် App အသစ်ကို ဒေါင်းလုဒ်လုပ်ပါ။\n'
            'A new version is available. Please update to keep using VPN City.';
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.system_update_rounded, size: 72, color: AppColors.gold),
              const SizedBox(height: 20),
              const Text('Update required',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Text(msg, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.download_rounded),
                label: const Text('Download new app'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
