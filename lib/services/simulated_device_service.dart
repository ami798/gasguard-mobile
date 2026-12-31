import 'dart:async';
import 'dart:math';
import '../models/app_models.dart';
import 'diagnostics.dart';

class SimulatedDeviceService {
  final _random = Random();
  Timer? _ticker;
  final _controller = StreamController<DeviceSnapshot>.broadcast();

  double _gas = 220;
  double _temp = 24;
  double _humidity = 48;
  bool _valveOpen = false;
  bool _valveCommand = false;
  int _commandAt = 0;
  TimerState? _timer;
  List<Telemetry> _history = [];
  String scenario = 'normal';

  Stream<DeviceSnapshot> get stream => _controller.stream;
  DeviceSnapshot get snapshot => DeviceSnapshot(history: List.unmodifiable(_history), nowMs: DateTime.now().millisecondsSinceEpoch, timer: _timer);

  void start() {
    _ticker?.cancel();
    _tick();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void dispose() {
    _ticker?.cancel();
    _controller.close();
  }

  void setScenario(String next) {
    scenario = next;
  }

  void setValve(bool open) {
    if (open && !_allowed()) return;
    _command(open);
    _emit();
  }

  void startTimer(int seconds) {
    if (!_allowed()) return;
    _command(true);
    _timer = TimerState(endsAtMs: DateTime.now().millisecondsSinceEpoch + seconds * 1000, durationSeconds: seconds);
    _emit();
  }

  void cancelTimer() {
    _timer = null;
    _emit();
  }

  bool _allowed() => Diagnostics.canOpenValve(Diagnostics.evaluate(_history, DateTime.now().millisecondsSinceEpoch).alerts);

  void _command(bool open) {
    _valveCommand = open;
    _commandAt = DateTime.now().millisecondsSinceEpoch;
    if (!open) _timer = null;
  }

  double _toward(double v, double target, double step) {
    final delta = (target - v).clamp(-step, step);
    return v + delta;
  }

  double _noise(double size) => (_random.nextDouble() - 0.5) * size;

  void _tick() {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_timer != null && now >= _timer!.endsAtMs) {
      _command(false);
    }
    if (scenario != 'valveStuck') {
      _valveOpen = _valveCommand;
    }

    if (scenario != 'offline') {
      _gas = _toward(_gas, scenario == 'leak' ? 3200 : 220, scenario == 'leak' ? 160 : 400);
      _temp = _toward(_temp, scenario == 'hot' ? 66 : 24, 4);
      _humidity = _toward(_humidity, scenario == 'humid' ? 91 : 48, 5);

      final frozen = scenario == 'gasFrozen' && _history.isNotEmpty;
      final last = _history.isNotEmpty ? _history.last : null;
      final packet = Telemetry(
        t: now,
        gas: scenario == 'gasDead' ? null : frozen ? last!.gas : (_gas + _noise(16)).round(),
        temp: scenario == 'tempDead' ? null : double.parse((_temp + _noise(0.4)).toStringAsFixed(1)),
        humidity: (_humidity + _noise(2)).round(),
        valveOpen: _valveOpen,
        valveCommand: _valveCommand,
        commandAt: _commandAt,
        warmingUp: scenario == 'warmup',
      );
      _history = [..._history, packet];
      if (_history.length > Config.historySize) {
        _history = _history.sublist(_history.length - Config.historySize);
      }

      // Mirror firmware safety behavior: close on its own when unsafe.
      if (_valveCommand && !Diagnostics.canOpenValve(Diagnostics.evaluate(_history, now).alerts)) {
        _command(false);
      }
    }
    _emit();
  }

  void _emit() {
    _controller.add(snapshot);
  }
}

class DeviceSnapshot {
  final List<Telemetry> history;
  final int nowMs;
  final TimerState? timer;
  const DeviceSnapshot({required this.history, required this.nowMs, required this.timer});
}
