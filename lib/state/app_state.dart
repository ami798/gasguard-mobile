import 'dart:async';
import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/diagnostics.dart';
import '../services/discovery_service.dart';
import '../services/simulated_device_service.dart';

class AppState extends ChangeNotifier {
  final SimulatedDeviceService deviceService;
  final DiscoveryService discoveryService;
  StreamSubscription<DeviceSnapshot>? _sub;

  ThemeMode themeMode = ThemeMode.light;
  String tab = 'home';
  DeviceInfo? connectedDevice;
  String gasId = 'lpg';
  String scenario = 'normal';

  List<Telemetry> history = [];
  int nowMs = DateTime.now().millisecondsSinceEpoch;
  TimerState? timer;
  final Set<String> clearedAlertIds = {};
  final Map<String, int> alertFirstSeen = {};

  String alertTimestamp(String id) {
    final ms = alertFirstSeen[id];
    if (ms == null) return '';
    final t = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';
  }

  AppState({required this.deviceService, required this.discoveryService}) {
    _sub = deviceService.stream.listen((snap) {
      history = snap.history;
      nowMs = snap.nowMs;
      timer = snap.timer;
      final active = activeAlerts.map((a) => a.id).toSet();
      clearedAlertIds.removeWhere((id) => !active.contains(id));
      alertFirstSeen.removeWhere((id, _) => !active.contains(id));
      for (final id in active) {
        alertFirstSeen.putIfAbsent(id, () => nowMs);
      }
      notifyListeners();
    });
    deviceService.start();
  }

  GasType get gasType => gasTypes.firstWhere((g) => g.id == gasId, orElse: () => gasTypes.first);
  bool get isReady => history.isNotEmpty;
  Telemetry? get last => history.isEmpty ? null : history.last;
  Evaluation get evaluation => Diagnostics.evaluate(history, nowMs);
  List<AlertItem> get activeAlerts => evaluation.alerts;
  List<AlertItem> get unreadAlerts => activeAlerts.where((a) => !clearedAlertIds.contains(a.id)).toList();
  bool get offline => activeAlerts.any((a) => a.id == 'offline');
  bool get canOpen => Diagnostics.canOpenValve(activeAlerts);

  void toggleTheme() {
    themeMode = themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setTab(String next) {
    tab = next;
    notifyListeners();
  }

  void setGas(String id) {
    gasId = id;
    notifyListeners();
  }

  void setScenario(String next) {
    scenario = next;
    deviceService.setScenario(next);
    notifyListeners();
  }

  void connectDevice(DeviceInfo device) {
    connectedDevice = device;
    tab = 'home';
    notifyListeners();
  }

  void disconnectDevice() {
    connectedDevice = null;
    tab = 'home';
    notifyListeners();
  }

  void setValve(bool open) => deviceService.setValve(open);
  void startTimer(int seconds) => deviceService.startTimer(seconds);
  void cancelTimer() => deviceService.cancelTimer();
  void clearAlerts() {
    clearedAlertIds.addAll(activeAlerts.map((a) => a.id));
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    deviceService.dispose();
    super.dispose();
  }
}

class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({super.key, required AppState state, required super.child}) : super(notifier: state);
  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppStateScope>()!.notifier!;
}
