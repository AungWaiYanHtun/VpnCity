import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vpn_city/main.dart';
import 'package:vpn_city/services/app_state.dart';
import 'package:vpn_city/services/storage.dart';

void main() {
  testWidgets('shell renders Home / Servers / VIP without layout errors', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532); // phone-sized screen
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final storage = await Storage.open();
    final state = AppState(storage);
    await tester.pumpWidget(VpnCityApp(state: state));
    await tester.pump();
    expect(find.text('City'), findsNothing); // inside a RichText span
    expect(find.text('Not connected'), findsOneWidget);

    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    expect(find.text('Free 0'), findsOneWidget);
    expect(find.text('Ping All'), findsOneWidget);

    await tester.tap(find.text('Custom 0'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Add server'), findsOneWidget);

    await tester.tap(find.text('VIP').last);
    await tester.pumpAndSettle();
    expect(find.text('Activate'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Buy on Telegram'), 200,
        scrollable: find.byType(Scrollable).last);
    expect(find.text('Buy on Telegram'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.light_mode_rounded));
    await tester.pumpAndSettle();
    expect(state.darkTheme, isFalse);
  });
}
