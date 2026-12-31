import 'package:flutter/material.dart';
import 'app/app.dart';
import 'services/discovery_service.dart';
import 'services/simulated_device_service.dart';
import 'state/app_state.dart';

void main() {
  final state = AppState(
    deviceService: SimulatedDeviceService(),
    discoveryService: DiscoveryService(),
  );
  runApp(GasGuardApp(state: state));
}
