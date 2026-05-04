import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/esp32_provider.dart';
import '../widgets/control_card.dart';
import '../widgets/sensor_card.dart';
import '../widgets/status_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Refresh data when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ESP32Provider>(context, listen: false).refreshStatus();
    });
  }

  Future<void> _onRefresh() async {
    final esp32Provider = Provider.of<ESP32Provider>(context, listen: false);
    await esp32Provider.refreshStatus();
  }

  void _disconnect() {
    Provider.of<ESP32Provider>(context, listen: false).disconnect();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ESP32 Controller'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _onRefresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
          IconButton(
            onPressed: _disconnect,
            icon: const Icon(Icons.logout),
            tooltip: 'Disconnect',
          ),
        ],
      ),
      body: Consumer<ESP32Provider>(
        builder: (context, esp32Provider, child) {
          final deviceStatus = esp32Provider.deviceStatus;

          return RefreshIndicator(
            onRefresh: _onRefresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Connection Status
                  Card(
                    color: esp32Provider.isWiFiConnection
                        ? Colors.green[50]
                        : Colors.blue[50],
                    child: ListTile(
                      leading: Icon(
                        esp32Provider.isWiFiConnection
                            ? Icons.wifi
                            : Icons.bluetooth,
                        color: esp32Provider.isWiFiConnection
                            ? Colors.green
                            : Colors.blue,
                      ),
                      title: const Text('Connected'),
                      subtitle: Text(
                        esp32Provider.isWiFiConnection
                            ? 'WiFi: ${esp32Provider.baseUrl.replaceAll('http://', '')}'
                            : 'Bluetooth: ${esp32Provider.connectedBluetoothDevice?.displayName ?? 'Unknown Device'}',
                      ),
                      trailing: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: esp32Provider.isWiFiConnection
                              ? Colors.green
                              : Colors.blue,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Device Controls Section
                  Text(
                    'Device Controls',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: ControlCard(
                          title: 'LED',
                          icon: Icons.lightbulb,
                          isOn: deviceStatus.ledState,
                          onToggle: (value) async {
                            final success = await esp32Provider.controlLED(
                              value,
                            );
                            if (!success && mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Failed to control LED'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ControlCard(
                          title: 'Relay',
                          icon: Icons.power,
                          isOn: deviceStatus.relayState,
                          onToggle: (value) async {
                            final success = await esp32Provider.controlRelay(
                              value,
                            );
                            if (!success && mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Failed to control Relay'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Sensor Data Section
                  Text(
                    'Sensor Data',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: SensorCard(
                          title: 'Temperature',
                          value:
                              '${deviceStatus.temperature.toStringAsFixed(1)}°C',
                          icon: Icons.thermostat,
                          color: Colors.red,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SensorCard(
                          title: 'Humidity',
                          value: '${deviceStatus.humidity.toStringAsFixed(1)}%',
                          icon: Icons.water_drop,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Device Status Section
                  Text(
                    'Device Status',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),

                  StatusCard(
                    wifiRssi: deviceStatus.wifiRssi,
                    wifiSignal: deviceStatus.signalStrengthDescription,
                    uptime: deviceStatus.uptimeFormatted,
                    freeHeap: deviceStatus.freeHeapFormatted,
                    ipAddress: deviceStatus.ipAddress.isEmpty
                        ? esp32Provider.baseUrl.replaceAll('http://', '')
                        : deviceStatus.ipAddress,
                  ),

                  const SizedBox(height: 20),

                  // Refresh Button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _onRefresh,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Refresh Data'),
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
