class GasType {
  final String id;
  final String shortLabel;
  final String label;
  const GasType(this.id, this.shortLabel, this.label);
}

const gasTypes = [
  GasType('lpg', 'LPG', 'LPG (Liquefied Petroleum Gas)'),
  GasType('propane', 'Propane', 'Propane'),
  GasType('butane', 'Butane', 'Butane'),
  GasType('isobutane', 'Isobutane', 'Isobutane'),
];

class Config {
  static const gasWarn = 1000;
  static const gasDanger = 2000;
  static const gasMin = 1;
  static const gasMax = 10000;
  static const tempMin = -40.0;
  static const tempMax = 80.0;
  static const tempMaxStep = 8.0;
  static const tempFire = 60.0;
  static const humMin = 0.0;
  static const humMax = 100.0;
  static const humMaxStep = 15.0;
  static const gasAccTempMin = -10.0;
  static const gasAccTempMax = 50.0;
  static const gasAccHumMin = 20.0;
  static const gasAccHumMax = 80.0;
  static const staleMs = 5000;
  static const stuckSamples = 15;
  static const valveTimeoutMs = 3000;
  static const historySize = 120;
}

class Telemetry {
  final int t;
  final int? gas;
  final double? temp;
  final int? humidity;
  final bool valveOpen;
  final bool valveCommand;
  final int commandAt;
  final bool warmingUp;

  const Telemetry({
    required this.t,
    required this.gas,
    required this.temp,
    required this.humidity,
    required this.valveOpen,
    required this.valveCommand,
    required this.commandAt,
    this.warmingUp = false,
  });
}

enum Severity { critical, serious, warning, info }

class AlertItem {
  final String id;
  final Severity severity;
  final String title;
  final String detail;
  final bool blocksValve;
  const AlertItem({
    required this.id,
    required this.severity,
    required this.title,
    required this.detail,
    this.blocksValve = false,
  });
}

enum OverallStatus { safe, warning, danger, unknown }

class SensorHealth {
  final String gas;
  final String temp;
  final String humidity;
  const SensorHealth({required this.gas, required this.temp, required this.humidity});
}

class SensorLevels {
  final String gas;
  final String temp;
  final String humidity;
  const SensorLevels({required this.gas, required this.temp, required this.humidity});
}

class Evaluation {
  final List<AlertItem> alerts;
  final SensorHealth health;
  final SensorLevels levels;
  final OverallStatus status;
  const Evaluation({
    required this.alerts,
    required this.health,
    required this.levels,
    required this.status,
  });
}

class DeviceInfo {
  final String id;
  final String name;
  final String detail;
  final String method; // bluetooth or wifi
  const DeviceInfo({required this.id, required this.name, required this.detail, required this.method});
}

class TimerState {
  final int endsAtMs;
  final int durationSeconds;
  const TimerState({required this.endsAtMs, required this.durationSeconds});
}
