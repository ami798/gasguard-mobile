import '../models/app_models.dart';

const defaultPassword = '12345678';
const minPasswordLength = 8;

class DiscoveryService {
  static final Map<String, String> _passwords = {};

  static String _key(DeviceInfo device) => 'sim-password:${device.name}';
  static String _passwordOf(DeviceInfo device) => _passwords[_key(device)] ?? defaultPassword;

  Future<List<DeviceInfo>> scan(String method) async {
    await Future.delayed(const Duration(seconds: 2));
    if (method == 'bluetooth') {
      return const [
        DeviceInfo(id: 'bt-1', name: 'GasGuard-ESP32', detail: 'Strong signal', method: 'bluetooth'),
        DeviceInfo(id: 'bt-2', name: 'ESP32-DevKit', detail: 'Weak signal', method: 'bluetooth'),
      ];
    }
    return const [
      DeviceInfo(id: 'wf-1', name: 'GasGuard-ESP32', detail: '192.168.1.42', method: 'wifi'),
      DeviceInfo(id: 'wf-2', name: 'ESP32-DevKit', detail: '192.168.1.57', method: 'wifi'),
    ];
  }

  Future<DeviceInfo> connect(DeviceInfo device, String password) async {
    await Future.delayed(const Duration(milliseconds: 1500));
    if (password != _passwordOf(device)) {
      throw Exception('Wrong password.');
    }
    return device;
  }

  Future<void> changePassword(DeviceInfo device, String current, String next) async {
    await Future.delayed(const Duration(milliseconds: 800));
    if (current != _passwordOf(device)) {
      throw Exception('Current password is wrong.');
    }
    _passwords[_key(device)] = next;
  }
}
