import 'package:flutter/material.dart';
import '../app/theme.dart';
import '../models/app_models.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? borderColor;
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.borderColor});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final line = borderColor ?? (isDark ? AppColors.darkLine : AppColors.lightLine);
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: line, width: borderColor != null ? 2 : 1)),
      child: child,
    );
    if (onTap == null) return card;
    return Material(color: Colors.transparent, child: InkWell(borderRadius: BorderRadius.circular(14), onTap: onTap, child: card));
  }
}

class SectionLabel extends StatelessWidget {
  final String text;
  const SectionLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).brightness == Brightness.dark ? AppColors.darkMuted : AppColors.lightMuted;
    return Text(text, style: TextStyle(color: muted, fontSize: 13, fontWeight: FontWeight.w600));
  }
}

class Muted extends StatelessWidget {
  final String text;
  final TextAlign? align;
  const Muted(this.text, {super.key, this.align});
  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).brightness == Brightness.dark ? AppColors.darkMuted : AppColors.lightMuted;
    return Text(text, textAlign: align, style: TextStyle(color: muted, fontSize: 13));
  }
}

class HealthTag extends StatelessWidget {
  final String health;
  const HealthTag(this.health, {super.key});
  @override
  Widget build(BuildContext context) {
    final label = switch (health) { 'ok' => '✓ Sensor OK', 'suspect' => '! Check', 'fault' => '✕ Fault', _ => health };
    final color = switch (health) { 'ok' => AppColors.good, 'suspect' => AppColors.warning, 'fault' => AppColors.critical, _ => AppColors.warning };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), border: Border.all(color: color, width: 1.5)),
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface)),
    );
  }
}

class StatusBanner extends StatelessWidget {
  final OverallStatus status;
  final List<AlertItem> alerts;
  const StatusBanner({super.key, required this.status, required this.alerts});

  @override
  Widget build(BuildContext context) {
    final (icon, title, text, tone) = switch (status) {
      OverallStatus.safe => ('✓', 'Safe', 'All readings are normal.', AppColors.good),
      OverallStatus.warning => ('!', 'Warning', 'Check the alerts below.', AppColors.warning),
      OverallStatus.danger => ('✕', 'Danger', 'Act now.', AppColors.critical),
      OverallStatus.unknown => ('?', 'Safety unknown', 'Gas level cannot be verified.', AppColors.serious),
    };
    final subtitle = status == OverallStatus.safe ? text : (alerts.isNotEmpty ? alerts.first.title : text);
    final bg = Color.alphaBlend(tone.withValues(alpha: 0.14), Theme.of(context).colorScheme.surface);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14), border: Border.all(color: tone, width: 2)),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(icon, style: const TextStyle(color: Color(0xFF0B0B0B), fontSize: 22, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurface)),
            ]),
          ),
        ],
      ),
    );
  }
}
