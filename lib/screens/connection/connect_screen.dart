import 'package:flutter/material.dart';
import '../../app/theme.dart';
import '../../models/app_models.dart';
import '../../services/discovery_service.dart';
import '../../state/app_state.dart';
import '../../widgets/ui_bits.dart';

class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});
  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  String method = 'bluetooth';
  List<DeviceInfo>? devices;
  bool scanning = false;
  String? connectingId;
  String error = '';
  String? selectedId;
  final _passwordController = TextEditingController();
  bool showPassword = false;
  int _requestId = 0;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _chooseMethod(String next) {
    if (connectingId != null) return;
    setState(() {
      _requestId++;
      method = next;
      selectedId = null;
      devices = null;
      scanning = false;
      error = '';
      _passwordController.clear();
      showPassword = false;
    });
  }

  Future<void> _search() async {
    final app = AppStateScope.of(context);
    final req = ++_requestId;
    setState(() {
      scanning = true;
      selectedId = null;
      error = '';
    });
    try {
      final found = await app.discoveryService.scan(method);
      if (!mounted || req != _requestId) return;
      setState(() => devices = found);
    } catch (_) {
      if (!mounted || req != _requestId) return;
      setState(() => error = 'Search failed. Please try again.');
    }
    if (!mounted || req != _requestId) return;
    setState(() => scanning = false);
  }

  Future<void> _connect(DeviceInfo device) async {
    final app = AppStateScope.of(context);
    setState(() {
      connectingId = device.id;
      error = '';
    });
    try {
      final connected = await app.discoveryService.connect(device, _passwordController.text);
      if (!mounted) return;
      app.connectDevice(connected);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString().replaceFirst('Exception: ', '');
        connectingId = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final accent = isDark ? AppColors.accentDark : AppColors.accent;
    final hint = method == 'bluetooth' ? 'Turn on Bluetooth and stay close to the device.' : 'Join the same Wi-Fi network as the device.';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const Text('Connect your device', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        const Muted('Find your ESP32 to start monitoring.'),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: line)),
          child: Row(children: [
            _methodButton('bluetooth', 'Bluetooth', accent),
            _methodButton('wifi', 'Wi-Fi', accent),
          ]),
        ),
        const SizedBox(height: 10),
        Muted(hint),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: (scanning || connectingId != null) ? null : _search,
            child: Text(scanning ? 'Searching…' : (devices == null ? 'Search for devices' : 'Search again')),
          ),
        ),
        const SizedBox(height: 14),
        if (scanning) const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Center(child: CircularProgressIndicator())),
        if (error.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(error, style: const TextStyle(color: AppColors.critical, fontSize: 13))),
        if (!scanning && devices != null && devices!.isEmpty)
          const Muted('No devices found. Check that the ESP32 is powered on.'),
        if (!scanning && devices != null)
          ...devices!.map((d) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(d.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        const SizedBox(height: 2),
                        Muted(d.detail),
                      ])),
                      if (selectedId != d.id)
                        FilledButton(
                          onPressed: connectingId != null ? null : () => setState(() { selectedId = d.id; _passwordController.clear(); error = ''; showPassword = false; }),
                          child: const Text('Connect'),
                        ),
                    ]),
                    if (selectedId == d.id) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passwordController,
                        obscureText: !showPassword,
                        enabled: connectingId == null,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: 'Device password',
                          suffixIcon: TextButton(
                            onPressed: () => setState(() => showPassword = !showPassword),
                            child: Text(showPassword ? 'Hide' : 'Show', style: TextStyle(color: accent, fontWeight: FontWeight.w600, fontSize: 12)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: (connectingId != null || _passwordController.text.isEmpty) ? null : () => _connect(d),
                          child: Text(connectingId == d.id ? 'Connecting…' : 'Connect'),
                        ),
                      ),
                    ],
                  ]),
                ),
              )),
        const SizedBox(height: 8),
        Muted('Demo: devices are simulated. Default password: $defaultPassword', align: TextAlign.center),
      ],
    );
  }

  Expanded _methodButton(String id, String label, Color accent) {
    final selected = method == id;
    return Expanded(
      child: GestureDetector(
        onTap: () => _chooseMethod(id),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: selected ? accent : Colors.transparent, borderRadius: BorderRadius.circular(9)),
          alignment: Alignment.center,
          child: Text(label, style: TextStyle(color: selected ? Colors.white : null, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}
