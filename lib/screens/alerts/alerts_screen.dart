import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../models/app_models.dart';
import '../../state/app_state.dart';
import '../../widgets/ui_bits.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final alerts = app.unreadAlerts;
    final hidden = app.activeAlerts.length - alerts.length;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('Alerts', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              if (alerts.isNotEmpty) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                  decoration: BoxDecoration(color: AppColors.critical, borderRadius: BorderRadius.circular(99)),
                  child: Text('${alerts.length}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
              const Spacer(),
              ActionChip(label: Text('Clear'), onPressed: alerts.isEmpty ? null : app.clearAlerts),
            ]),
            const SizedBox(height: 12),
            if (alerts.isEmpty)
              Muted(hidden > 0
                  ? 'No new alerts. $hidden cleared problem${hidden > 1 ? 's are' : ' is'} still active.'
                  : 'No active alerts.'),
            ...alerts.map((a) => _AlertRow(alert: a, timestamp: app.alertTimestamp(a.id), isDark: isDark)),
          ]),
        ),
      ],
    );
  }
}

class _AlertRow extends StatelessWidget {
  final AlertItem alert;
  final String timestamp;
  final bool isDark;
  const _AlertRow({required this.alert, required this.timestamp, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = switch (alert.severity) {
      Severity.critical => ('✕', AppColors.critical),
      Severity.serious => ('!', AppColors.serious),
      Severity.warning => ('!', AppColors.warning),
      Severity.info => ('i', AppColors.accent),
    };
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final bg = Color.alphaBlend(tone.withValues(alpha: 0.12), surface);
    final muted = isDark ? AppColors.darkMuted : AppColors.lightMuted;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10), border: Border(left: BorderSide(color: tone, width: 4))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 22, height: 22,
            decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(icon, style: const TextStyle(color: Color(0xFF0B0B0B), fontSize: 12, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(alert.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 2),
            Text(alert.detail, style: TextStyle(fontSize: 12, color: muted)),
            if (timestamp.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text('Since $timestamp', style: TextStyle(fontSize: 11, color: muted)),
            ],
          ])),
        ]),
      ),
    );
  }
}
