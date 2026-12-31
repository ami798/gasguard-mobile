import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../screens/alerts/alerts_screen.dart';
import '../screens/connection/connect_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/timer/timer_screen.dart';
import '../state/app_state.dart';
import 'theme.dart';

const _scenarios = {
  'normal': 'Normal',
  'leak': 'Gas leak',
  'humid': 'High humidity',
  'hot': 'Overheating',
  'warmup': 'Sensor warming up',
  'gasDead': 'Gas sensor disconnected',
  'gasFrozen': 'Gas sensor frozen',
  'tempDead': 'Temp sensor disconnected',
  'valveStuck': 'Valve stuck (turn on first)',
  'offline': 'ESP32 offline',
};

class GasGuardApp extends StatelessWidget {
  final AppState state;
  const GasGuardApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      state: state,
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) => MaterialApp(
          title: 'GasGuard',
          debugShowCheckedModeBanner: false,
          themeMode: state.themeMode,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          home: const _Shell(),
        ),
      ),
    );
  }
}

class _Shell extends StatefulWidget {
  const _Shell();
  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  bool _showDemo = false;

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final muted = isDark ? AppColors.darkMuted : AppColors.lightMuted;

    if (!app.isReady) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (app.connectedDevice == null) {
      return Scaffold(
        appBar: _header(app),
        body: const ConnectScreen(),
      );
    }

    final eval = app.evaluation;
    final tab = app.tab;
    final stripVisible = (tab == 'timer' || tab == 'settings') && eval.status != OverallStatus.safe;
    final stripTone = switch (eval.status) {
      OverallStatus.danger => AppColors.critical,
      OverallStatus.unknown => AppColors.serious,
      _ => AppColors.warning,
    };

    return Scaffold(
      appBar: _header(app),
      body: Column(children: [
        if (stripVisible)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Material(
              color: Color.alphaBlend(stripTone.withValues(alpha: 0.16), surface),
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => app.setTab('alerts'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(border: Border.all(color: stripTone, width: 2), borderRadius: BorderRadius.circular(10)),
                  child: Row(children: [
                    Expanded(child: Text(eval.alerts.isNotEmpty ? eval.alerts.first.title : 'Warning',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                    const Text('›', style: TextStyle(fontWeight: FontWeight.bold)),
                  ]),
                ),
              ),
            ),
          ),
        Expanded(
          child: IndexedStack(
            index: ['home', 'timer', 'alerts', 'settings'].indexOf(tab).clamp(0, 3),
            children: const [HomeScreen(), TimerScreen(), AlertsScreen(), SettingsScreen()],
          ),
        ),
        if (_showDemo) _demoPanel(app, muted, line, surface),
        _bottomNav(app, line, surface),
      ]),
    );
  }

  AppBar _header(AppState app) {
    return AppBar(
      title: const Text('GasGuard'),
      actions: [
        if (app.connectedDevice != null && app.offline)
          Padding(padding: const EdgeInsets.only(right: 10), child: Center(
            child: Text('○ Offline', style: TextStyle(color: AppColors.critical, fontWeight: FontWeight.w600, fontSize: 13)),
          )),
        if (app.connectedDevice != null)
          IconButton(
            tooltip: 'Simulation controls',
            icon: Icon(_showDemo ? Icons.science : Icons.science_outlined),
            onPressed: () => setState(() => _showDemo = !_showDemo),
          ),
        IconButton(
          tooltip: app.themeMode == ThemeMode.dark ? 'Switch to light mode' : 'Switch to dark mode',
          icon: Icon(app.themeMode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          onPressed: app.toggleTheme,
        ),
      ],
    );
  }

  Widget _demoPanel(AppState app, Color muted, Color line, Color surface) {
    return Container(
      decoration: BoxDecoration(color: surface, border: Border(top: BorderSide(color: line))),
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('Simulation only', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          const Spacer(),
          InkWell(onTap: () => setState(() => _showDemo = false), child: const Icon(Icons.close, size: 16)),
        ]),
        const SizedBox(height: 4),
        Text('Simulated ESP32 readings — not a real device connection.', style: TextStyle(fontSize: 11, color: muted)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final e in _scenarios.entries)
            ChoiceChip(
              label: Text(e.value, style: const TextStyle(fontSize: 12)),
              selected: app.scenario == e.key,
              onSelected: (_) => app.setScenario(e.key),
              visualDensity: VisualDensity.compact,
            ),
        ]),
      ]),
    );
  }

  Widget _bottomNav(AppState app, Color line, Color surface) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.accentDark : AppColors.accent;
    final muted = isDark ? AppColors.darkMuted : AppColors.lightMuted;
    final tabs = [
      ('home', 'Home', Icons.home_outlined),
      ('timer', 'Timer', Icons.timer_outlined),
      ('alerts', 'Alerts', Icons.notifications_none_outlined),
      ('settings', 'Settings', Icons.settings_outlined),
    ];
    return Container(
      decoration: BoxDecoration(color: surface, border: Border(top: BorderSide(color: line))),
      padding: const EdgeInsets.only(bottom: 4, top: 4),
      child: Row(children: [
        for (final t in tabs) Expanded(child: _navItem(t, app, accent, muted)),
      ]),
    );
  }

  Widget _navItem((String, String, IconData) item, AppState app, Color accent, Color muted) {
    final (id, label, icon) = item;
    final active = app.tab == id;
    final count = id == 'alerts' ? app.unreadAlerts.length : 0;
    return InkWell(
      onTap: () => app.setTab(id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Stack(children: [
            Icon(icon, size: 24, color: active ? accent : muted),
            if (count > 0)
              Positioned(
                right: -8, top: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: AppColors.critical, borderRadius: BorderRadius.circular(99)),
                  child: Text('$count', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                ),
              ),
          ]),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.w700 : FontWeight.w400, color: active ? accent : muted)),
        ]),
      ),
    );
  }
}

