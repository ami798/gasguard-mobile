import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../models/app_models.dart';
import '../../state/app_state.dart';
import '../../widgets/ui_bits.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final last = app.last;
    final eval = app.evaluation;
    final offline = app.offline;
    final timeLeft = app.timer == null ? 0 : ((app.timer!.endsAtMs - app.nowMs) / 1000).ceil().clamp(0, 1 << 30);
    final timerLabel = app.timer == null
        ? 'Off'
        : '${(timeLeft ~/ 60)}:${(timeLeft % 60).toString().padLeft(2, '0')} left';

    final tiles = [
      _TileData('Gas', 'ppm', last?.gas?.toString(), eval.health.gas, eval.levels.gas),
      _TileData('Temp', '°C', last?.temp == null ? null : _fmtNum(last!.temp!), eval.health.temp, eval.levels.temp),
      _TileData('Humidity', '%', last?.humidity?.toString(), eval.health.humidity, eval.levels.humidity),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        StatusBanner(status: eval.status, alerts: eval.alerts),
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(children: [
            const Text('Gas type', style: TextStyle(fontSize: 15)),
            const Spacer(),
            DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: app.gasType.id,
                isDense: true,
                items: gasTypes.map((g) => DropdownMenuItem(value: g.id, child: Text(g.label, style: const TextStyle(fontSize: 13)))).toList(),
                onChanged: (v) { if (v != null) app.setGas(v); },
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        _ValveCard(last: last, canOpen: app.canOpen, offline: offline, onSet: app.setValve),
        const SizedBox(height: 12),
        Row(
          children: tiles.map((t) => Expanded(child: Padding(padding: EdgeInsets.only(right: t.name == 'Humidity' ? 0 : 8), child: _SensorTile(data: t, offline: offline)))).toList(),
        ),
        const SizedBox(height: 12),
        AppCard(
          onTap: () => app.setTab('timer'),
          child: Row(children: [
            const Expanded(child: Text('Auto shut-off timer', style: TextStyle(fontSize: 15))),
            Text('$timerLabel  ›', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          ]),
        ),
      ],
    );
  }

  static String _fmtNum(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
}

class _ValveCard extends StatelessWidget {
  final Telemetry? last;
  final bool canOpen;
  final bool offline;
  final void Function(bool) onSet;
  const _ValveCard({required this.last, required this.canOpen, required this.offline, required this.onSet});

  @override
  Widget build(BuildContext context) {
    final valveOpen = last?.valveOpen ?? false;
    final valveCommand = last?.valveCommand ?? false;
    final pending = valveOpen != valveCommand;
    final label = offline ? 'Unknown' : pending ? (valveCommand ? 'Opening…' : 'Closing…') : (valveOpen ? 'Open' : 'Closed');
    final showClose = valveOpen || valveCommand;
    final disabled = offline || (!showClose && !canOpen);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionLabel('Gas valve'),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700)),
            if (!canOpen && !showClose) const Muted('Locked until the problem is fixed.'),
          ])),
          FilledButton(
            onPressed: disabled ? null : () => onSet(!showClose),
            style: FilledButton.styleFrom(
              backgroundColor: showClose ? AppColors.critical : (Theme.of(context).brightness == Brightness.dark ? AppColors.accentDark : AppColors.accent),
            ),
            child: Text(showClose ? 'Turn off' : 'Turn on'),
          ),
        ]),
      ]),
    );
  }
}

class _TileData {
  final String name;
  final String unit;
  final String? value;
  final String health;
  final String level;
  const _TileData(this.name, this.unit, this.value, this.health, this.level);
}

class _SensorTile extends StatelessWidget {
  final _TileData data;
  final bool offline;
  const _SensorTile({required this.data, required this.offline});

  @override
  Widget build(BuildContext context) {
    final tone = switch (data.level) { 'warning' => AppColors.warning, 'danger' => AppColors.critical, 'unknown' => AppColors.serious, _ => AppColors.good };
    final border = data.level == 'normal' ? null : tone;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final muted = isDark ? AppColors.darkMuted : AppColors.lightMuted;
    final display = (offline || data.value == null) ? '—' : data.value!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border ?? line, width: border == null ? 1 : 2)),
      child: Column(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(color: tone.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(99)),
          child: Text(data.level.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 6),
        Text(data.name, style: TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 2),
        Text(display, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        Text(data.unit, style: TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 6),
        HealthTag(data.health),
      ]),
    );
  }
}
