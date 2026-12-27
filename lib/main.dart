import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'config.dart';
import 'services/app_state.dart';
import 'services/storage.dart';
import 'ui/app_scope.dart';
import 'ui/home_page.dart';
import 'ui/servers_view.dart';
import 'ui/theme.dart';
import 'ui/vip_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await Storage.open();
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
    return Scaffold(
      appBar: AppBar(
        title: Text.rich(
          TextSpan(children: [
            TextSpan(
                text: 'VPN ',
                style: TextStyle(color: dark ? Colors.white : Colors.black87)),
            const TextSpan(text: 'City', style: TextStyle(color: AppColors.gold)),
          ]),
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 0.5),
        ),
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: app.navIndex,
        onDestinationSelected: app.setNav,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.power_settings_new_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.dns_rounded), label: 'Servers'),
          NavigationDestination(icon: Icon(Icons.workspace_premium_rounded), label: 'VIP'),
        ],
      ),
    );
  }
}
