import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../services/discovery_service.dart';
import '../../state/app_state.dart';
import '../../widgets/ui_bits.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _showCurrent = false, _showNext = false, _showConfirm = false;
  bool saving = false;
  String? message;
  bool messageOk = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _fieldChanged() => setState(() => message = null);

  Future<void> _submit() async {
    final app = AppStateScope.of(context);
    final device = app.connectedDevice;
    if (device == null) return;
    void fail(String text) => setState(() { messageOk = false; message = text; });

    if (_next.text.length < minPasswordLength) return fail('New password needs at least $minPasswordLength characters.');
    if (_next.text != _confirm.text) return fail('New passwords do not match.');
    if (_next.text == _current.text) return fail('New password must be different from the current one.');

    setState(() { saving = true; message = null; });
    try {
      await app.discoveryService.changePassword(device, _current.text, _next.text);
      if (!mounted) return;
      setState(() {
        _current.clear();
        _next.clear();
        _confirm.clear();
        messageOk = true;
        message = 'Password changed. Use it the next time you connect.';
      });
    } catch (e) {
      if (!mounted) return;
      fail(e.toString().replaceFirst('Exception: ', ''));
    }
    if (mounted) setState(() => saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final accent = Theme.of(context).brightness == Brightness.dark ? AppColors.accentDark : AppColors.accent;
    final ready = _current.text.isNotEmpty && _next.text.isNotEmpty && _confirm.text.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Change password', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Muted('For ${app.connectedDevice?.name ?? 'device'}'),
            const SizedBox(height: 14),
            _passwordField('Current password', _current, _showCurrent, () => setState(() => _showCurrent = !_showCurrent), accent),
            const SizedBox(height: 10),
            _passwordField('New password', _next, _showNext, () => setState(() => _showNext = !_showNext), accent),
            const SizedBox(height: 10),
            _passwordField('Confirm new password', _confirm, _showConfirm, () => setState(() => _showConfirm = !_showConfirm), accent),
            const SizedBox(height: 12),
            if (message != null) Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(message!, style: TextStyle(fontSize: 13, fontWeight: messageOk ? FontWeight.w600 : FontWeight.normal,
                  color: messageOk ? (Theme.of(context).brightness == Brightness.dark ? AppColors.darkText : AppColors.lightText) : AppColors.critical)),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: (app.offline || saving || !ready) ? null : _submit,
                child: Text(saving ? 'Saving…' : 'Change password'),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              const Icon(Icons.brightness_6_outlined, size: 20),
              const SizedBox(width: 10),
              const Expanded(child: Text('Dark mode', style: TextStyle(fontSize: 15))),
              Switch(value: app.themeMode == ThemeMode.dark, onChanged: (_) => app.toggleTheme()),
            ]),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: app.disconnectDevice,
              icon: const Icon(Icons.link_off_outlined),
              label: const Text('Disconnect device'),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _passwordField(String label, TextEditingController controller, bool show, VoidCallback onToggle, Color accent) {
    return TextField(
      controller: controller,
      obscureText: !show,
      onChanged: (_) => _fieldChanged(),
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: TextButton(
          onPressed: onToggle,
          child: Text(show ? 'Hide' : 'Show', style: TextStyle(color: accent, fontWeight: FontWeight.w600, fontSize: 12)),
        ),
      ),
    );
  }
}
