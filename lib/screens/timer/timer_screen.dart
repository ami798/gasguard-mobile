import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/ui_bits.dart';

class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key});
  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  int minutes = 15;
  final _customController = TextEditingController(text: '15');

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  String _format(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    return [h, m, s].map((n) => n.toString().padLeft(2, '0')).join(':');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final timer = app.timer;
    final remaining = timer == null ? minutes * 60 : ((timer.endsAtMs - app.nowMs) / 1000).ceil().clamp(0, 1 << 30);
    final valid = minutes >= 1 && minutes <= 180;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        AppCard(
          child: Column(children: [
            const SectionLabel('Auto shut-off timer'),
            const SizedBox(height: 16),
            Text(_format(remaining), style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
            const SizedBox(height: 16),
            if (timer != null) ...[
              LinearProgressIndicator(
                value: (remaining / timer.durationSeconds).clamp(0.0, 1.0),
                minHeight: 8,
                borderRadius: BorderRadius.circular(99),
                backgroundColor: Theme.of(context).colorScheme.outlineVariant,
              ),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: app.offline ? null : app.cancelTimer, child: const Text('Cancel timer'))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.critical),
                  onPressed: app.offline ? null : () => app.setValve(false),
                  child: const Text('Turn off now'),
                )),
              ]),
            ] else ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in [5, 15, 30, 60])
                    ChoiceChip(
                      label: Text('$m min'),
                      selected: minutes == m,
                      onSelected: (_) { setState(() { minutes = m; _customController.text = '$m'; }); },
                    ),
                  ActionChip(
                    label: SizedBox(
                      width: 70,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Flexible(child: TextField(
                          controller: _customController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          decoration: const InputDecoration(isDense: true, border: InputBorder.none, contentPadding: EdgeInsets.zero),
                          onChanged: (v) => setState(() => minutes = int.tryParse(v) ?? 0),
                        )),
                        const Text(' min', style: TextStyle(fontSize: 13)),
                      ]),
                    ),
                    backgroundColor: minutes != 5 && minutes != 15 && minutes != 30 && minutes != 60
                        ? (Theme.of(context).brightness == Brightness.dark ? AppColors.accentDark : AppColors.accent).withValues(alpha: 0.16)
                        : null,
                    side: minutes != 5 && minutes != 15 && minutes != 30 && minutes != 60
                        ? BorderSide(color: Theme.of(context).colorScheme.primary)
                        : null,
                    onPressed: () {},
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: (app.offline || !app.canOpen || !valid) ? null : () => app.startTimer(minutes * 60),
                  child: const Text('Turn on with timer'),
                ),
              ),
              if (!app.canOpen) const Padding(padding: EdgeInsets.only(top: 8), child: Muted('Locked until the problem is fixed.')),
            ],
          ]),
        ),
      ],
    );
  }
}
