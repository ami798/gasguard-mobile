import '../models/app_models.dart';

const _sensors = {'gas': 'Gas sensor', 'temp': 'Temperature sensor', 'humidity': 'Humidity sensor'};

class Diagnostics {
  static Evaluation evaluate(List<Telemetry> history, int nowMs) {
    final alerts = <AlertItem>[];
    final health = <String, String>{'gas': 'ok', 'temp': 'ok', 'humidity': 'ok'};
    void add(String id, Severity severity, String title, String detail, [bool blocksValve = false]) {
      alerts.add(AlertItem(id: id, severity: severity, title: title, detail: detail, blocksValve: blocksValve));
    }

    final last = history.isEmpty ? null : history.last;
    if (last == null || nowMs - last.t > Config.staleMs) {
      add('offline', Severity.critical, 'Device offline',
          'No data from the ESP32. Readings cannot be trusted. Check power and Wi-Fi, and close the manual valve if unsure.', true);
      return Evaluation(
        alerts: alerts,
        health: const SensorHealth(gas: 'fault', temp: 'fault', humidity: 'fault'),
        levels: const SensorLevels(gas: 'unknown', temp: 'unknown', humidity: 'unknown'),
        status: OverallStatus.unknown,
      );
    }
    final prev = history.length > 1 ? history[history.length - 2] : null;

    for (final entry in _sensors.entries) {
      final key = entry.key;
      final name = entry.value;
      final value = _value(last, key);
      final isGas = key == 'gas';
      final min = _min(key);
      final max = _max(key);
      final maxStep = _maxStep(key);

      if (value == null || !value.isFinite) {
        health[key] = 'fault';
        add('$key-missing', isGas ? Severity.critical : Severity.warning, '$name not responding',
            'Check the wiring and power to this sensor.', isGas);
      } else if (value < min || value > max) {
        health[key] = 'fault';
        add('$key-range', isGas ? Severity.critical : Severity.warning, '$name reading out of range',
            '${_fmt(value)} is outside ${_fmt(min)} to ${_fmt(max)}. The sensor may be damaged or miswired.', isGas);
      } else if (maxStep != null && prev != null) {
        final pv = _value(prev, key);
        if (pv != null && (value - pv).abs() > maxStep) {
          health[key] = 'suspect';
          add('$key-jump', Severity.warning, '$name reading may be inaccurate',
              'Jumped from ${_fmt(pv)} to ${_fmt(value)} in one sample.');
        }
      }
    }

    final recent = history.length > Config.stuckSamples ? history.sublist(history.length - Config.stuckSamples) : history;
    if (health['gas'] == 'ok' && recent.length == Config.stuckSamples && recent.every((p) => p.gas == last.gas)) {
      health['gas'] = 'fault';
      add('gas-stuck', Severity.critical, 'Gas sensor appears frozen',
          'The value has not changed for ${Config.stuckSamples} samples.', true);
    }

    if (last.warmingUp) {
      health['gas'] = health['gas'] == 'fault' ? 'fault' : 'suspect';
      add('warmup', Severity.info, 'Gas sensor warming up', 'Readings are not reliable yet.', true);
    }

    final reasons = <String>[];
    if (last.humidity != null && (last.humidity! < Config.gasAccHumMin || last.humidity! > Config.gasAccHumMax)) {
      reasons.add('humidity ${last.humidity}%');
    }
    if (last.temp != null && (last.temp! < Config.gasAccTempMin || last.temp! > Config.gasAccTempMax)) {
      reasons.add('temperature ${last.temp} °C');
    }
    if (reasons.isNotEmpty) {
      if (health['gas'] == 'ok') health['gas'] = 'suspect';
      add('gas-env', Severity.warning, 'Gas reading may be inaccurate', 'Conditions affect the gas sensor: ${reasons.join(', ')}.');
    } else if (health['gas'] == 'ok' && (health['temp'] == 'fault' || health['humidity'] == 'fault')) {
      add('gas-unverified', Severity.info, 'Gas accuracy cannot be checked', 'Temperature or humidity data is missing.');
    }

    final gas = (last.gas != null && last.gas!.isFinite) ? last.gas! : 0;
    if (gas >= Config.gasDanger) {
      add('gas-danger', Severity.critical, 'Dangerous gas level',
          'Leave the area, do not use switches or flames, and ventilate if it is safe to do so.', true);
    } else if (gas >= Config.gasWarn) {
      add('gas-warn', Severity.serious, 'Gas level elevated', 'Ventilate and check for a leak.', true);
    }

    final fire = last.temp != null && last.temp! >= Config.tempFire;
    if (fire) add('temp-fire', Severity.critical, 'Very high temperature', 'Possible fire near the device.', true);

    if (last.valveOpen != last.valveCommand && nowMs - last.commandAt > Config.valveTimeoutMs) {
      add('valve-fail', Severity.critical, 'Valve did not respond',
          'Asked to ${last.valveCommand ? 'open' : 'close'}, but it still reports ${last.valveOpen ? 'open' : 'closed'}. Use the manual valve.', true);
    }

    final older = history.length > 6 ? history[history.length - 7] : null;
    if (older != null && !last.valveOpen && !older.valveOpen && gas >= Config.gasWarn && gas - (older.gas ?? 0) > 150) {
      add('leak-closed', Severity.critical, 'Gas rising while valve is closed',
          'The valve may not be sealing, or the leak is elsewhere. Shut the cylinder or main supply.', true);
    }

    final order = {Severity.critical: 0, Severity.serious: 1, Severity.warning: 2, Severity.info: 3};
    alerts.sort((a, b) => order[a.severity]!.compareTo(order[b.severity]!));

    var status = OverallStatus.safe;
    final stuckOpen = alerts.any((a) => a.id == 'valve-fail') && !last.valveCommand;
    if (gas >= Config.gasDanger || fire || stuckOpen || alerts.any((a) => a.id == 'leak-closed')) {
      status = OverallStatus.danger;
    } else if (health['gas'] == 'fault' || last.warmingUp) {
      status = OverallStatus.unknown;
    } else if (alerts.any((a) => a.severity != Severity.info)) {
      status = OverallStatus.warning;
    }

    String level(String key, bool isDanger, bool isWarning) {
      final v = _value(last, key);
      if (v == null || !v.isFinite) return 'unknown';
      if (isDanger) return 'danger';
      if (isWarning) return 'warning';
      return (health[key] == 'fault' || (key == 'gas' && last.warmingUp)) ? 'unknown' : 'normal';
    }

    final levels = SensorLevels(
      gas: level('gas', gas >= Config.gasDanger, gas >= Config.gasWarn),
      temp: level('temp', fire, last.temp != null && (last.temp! < Config.gasAccTempMin || last.temp! > Config.gasAccTempMax)),
      humidity: level('humidity', false, last.humidity != null && (last.humidity! < Config.gasAccHumMin || last.humidity! > Config.gasAccHumMax)),
    );

    return Evaluation(
      alerts: alerts,
      health: SensorHealth(gas: health['gas']!, temp: health['temp']!, humidity: health['humidity']!),
      levels: levels,
      status: status,
    );
  }

  static bool canOpenValve(List<AlertItem> alerts) => !alerts.any((a) => a.blocksValve);

  static double? _value(Telemetry p, String key) {
    switch (key) {
      case 'gas':
        return p.gas?.toDouble();
      case 'temp':
        return p.temp;
      case 'humidity':
        return p.humidity?.toDouble();
    }
    return null;
  }

  static double _min(String key) => key == 'gas' ? Config.gasMin.toDouble() : key == 'temp' ? Config.tempMin : Config.humMin;
  static double _max(String key) => key == 'gas' ? Config.gasMax.toDouble() : key == 'temp' ? Config.tempMax : Config.humMax;
  static double? _maxStep(String key) => key == 'temp' ? Config.tempMaxStep : key == 'humidity' ? Config.humMaxStep : null;
  static String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
}
