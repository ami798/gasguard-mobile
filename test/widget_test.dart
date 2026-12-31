import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gasguard_mobile/app/app.dart';
import 'package:gasguard_mobile/models/app_models.dart';
import 'package:gasguard_mobile/services/diagnostics.dart';
import 'package:gasguard_mobile/services/discovery_service.dart';
import 'package:gasguard_mobile/services/simulated_device_service.dart';
import 'package:gasguard_mobile/state/app_state.dart';

AppState makeState() => AppState(
      deviceService: SimulatedDeviceService(),
      discoveryService: DiscoveryService(),
    );

void main() {
  test('diagnostics detects gas danger and blocks valve', () {
    final now = DateTime.now().millisecondsSinceEpoch;
    final history = [
      Telemetry(t: now, gas: 2500, temp: 24, humidity: 48, valveOpen: false, valveCommand: false, commandAt: 0),
    ];
    final eval = Diagnostics.evaluate(history, now);
    expect(eval.status, OverallStatus.danger);
    expect(Diagnostics.canOpenValve(eval.alerts), isFalse);
  });

  test('diagnostics detects offline', () {
    final now = DateTime.now().millisecondsSinceEpoch;
    final history = [
      Telemetry(t: now - 10000, gas: 220, temp: 24, humidity: 48, valveOpen: false, valveCommand: false, commandAt: 0),
    ];
    final eval = Diagnostics.evaluate(history, now);
    expect(eval.alerts.any((a) => a.id == 'offline'), isTrue);
  });

  testWidgets('connection screen shows bluetooth and wifi options', (tester) async {
    final state = makeState();
    await tester.pumpWidget(GasGuardApp(state: state));
    await tester.pump();
    expect(find.text('Connect your device'), findsOneWidget);
    expect(find.text('Bluetooth'), findsOneWidget);
    expect(find.text('Wi-Fi'), findsOneWidget);
    expect(find.text('Search for devices'), findsOneWidget);
    await tester.tap(find.text('Wi-Fi'));
    await tester.pump();
    expect(find.text('Join the same Wi-Fi network as the device.'), findsOneWidget);
    state.dispose();
  });

  testWidgets('connect flow and bottom navigation work', (tester) async {
    final state = makeState();
    await tester.pumpWidget(GasGuardApp(state: state));
    await tester.pump();
    await tester.tap(find.text('Search for devices'));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('GasGuard-ESP32'), findsOneWidget);
    await tester.tap(find.text('Connect').first);
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, defaultPassword);
    await tester.pump();
    await tester.tap(find.text('Connect').first);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Safe'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    await tester.tap(find.text('Timer'));
    await tester.pump();
    expect(find.text('Auto shut-off timer'), findsWidgets);
    await tester.tap(find.text('Alerts'));
    await tester.pump();
    expect(find.text('No active alerts.'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.text('Change password'), findsWidgets);
    state.dispose();
  });

  testWidgets('password validation and theme toggle', (tester) async {
    final state = makeState();
    state.connectDevice(const DeviceInfo(id: 'wf-1', name: 'GasGuard-ESP32', detail: '192.168.1.42', method: 'wifi'));
    await tester.pumpWidget(GasGuardApp(state: state));
    await tester.pump();
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).at(0), defaultPassword);
    await tester.enterText(find.byType(TextField).at(1), 'short');
    await tester.enterText(find.byType(TextField).at(2), 'short');
    await tester.pump();
    await tester.tap(find.text('Change password').last);
    await tester.pump();
    expect(find.textContaining('at least 8 characters'), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to dark mode'));
    await tester.pump();
    expect(state.themeMode, ThemeMode.dark);
    state.dispose();
  });
}
