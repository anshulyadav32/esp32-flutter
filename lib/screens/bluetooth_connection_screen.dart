/// Bluetooth Connection Screen
///
/// Provides interface for discovering and connecting to ESP32 devices via Bluetooth

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/esp32_provider.dart';
import '../models/bluetooth_device.dart';
import '../constants/app_constants.dart';
import '../widgets/loading_indicator.dart';

class BluetoothConnectionScreen extends StatefulWidget {
  const BluetoothConnectionScreen({super.key});

  @override
  State<BluetoothConnectionScreen> createState() =>
      _BluetoothConnectionScreenState();
}

class _BluetoothConnectionScreenState extends State<BluetoothConnectionScreen> {
  List<BluetoothDeviceModel> _discoveredDevices = [];
  bool _isScanning = false;
  bool _isConnecting = false;
  String? _connectingDeviceAddress;
  String _statusMessage = '';

  @override
  void initState() {
    super.initState();
    _initializeBluetooth();
  }

  Future<void> _initializeBluetooth() async {
    final provider = Provider.of<ESP32Provider>(context, listen: false);

    setState(() {
      _statusMessage = 'Initializing Bluetooth...';
    });

    final initialized = await provider.initializeBluetooth();

    if (!initialized) {
      setState(() {
        _statusMessage = 'Failed to initialize Bluetooth';
      });
      return;
    }

    final isEnabled = await provider.isBluetoothEnabled();

    if (!isEnabled) {
      setState(() {
        _statusMessage = 'Bluetooth is disabled';
      });

      _showEnableBluetoothDialog();
      return;
    }

    setState(() {
      _statusMessage = 'Bluetooth ready';
    });

    // Auto-scan for devices
    _startDeviceDiscovery();
  }

  void _showEnableBluetoothDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enable Bluetooth'),
        content: const Text(
            'Bluetooth is required to connect to your ESP32 device. Would you like to enable it now?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _enableBluetooth,
            child: const Text('Enable'),
          ),
        ],
      ),
    );
  }

  Future<void> _enableBluetooth() async {
    Navigator.of(context).pop();

    final provider = Provider.of<ESP32Provider>(context, listen: false);
    final enabled = await provider.enableBluetooth();

    if (enabled) {
      setState(() {
        _statusMessage = 'Bluetooth enabled';
      });
      _startDeviceDiscovery();
    } else {
      setState(() {
        _statusMessage = 'Failed to enable Bluetooth';
      });
    }
  }

  Future<void> _startDeviceDiscovery() async {
    if (_isScanning) return;

    setState(() {
      _isScanning = true;
      _discoveredDevices.clear();
      _statusMessage = 'Scanning for ESP32 devices...';
    });

    try {
      final provider = Provider.of<ESP32Provider>(context, listen: false);
      final devices = await provider.discoverBluetoothDevices();

      setState(() {
        _discoveredDevices = devices;
        _statusMessage = devices.isEmpty
            ? 'No ESP32 devices found'
            : 'Found ${devices.length} device${devices.length == 1 ? '' : 's'}';
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'Discovery failed: $e';
      });
    } finally {
      setState(() {
        _isScanning = false;
      });
    }
  }

  Future<void> _connectToDevice(BluetoothDeviceModel device) async {
    if (_isConnecting) return;

    setState(() {
      _isConnecting = true;
      _connectingDeviceAddress = device.address;
      _statusMessage = 'Connecting to ${device.displayName}...';
    });

    final provider = Provider.of<ESP32Provider>(context, listen: false);
    final success = await provider.connectToBluetooth(device);

    setState(() {
      _isConnecting = false;
      _connectingDeviceAddress = null;
    });

    if (success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppConstants.successBluetoothConnected),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.of(context).pop(); // Return to previous screen
      }
    } else {
      setState(() {
        _statusMessage = 'Connection failed: ${provider.lastError}';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.lastError),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bluetooth Connection'),
        actions: [
          IconButton(
            onPressed: _isScanning ? null : _startDeviceDiscovery,
            icon: _isScanning
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            tooltip: 'Scan for devices',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Icon(
                      Icons.bluetooth,
                      color: Theme.of(context).primaryColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bluetooth Status',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _statusMessage,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Instructions
            Text(
              'ESP32 Devices',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Make sure your ESP32 is powered on and Bluetooth is enabled.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),

            const SizedBox(height: 16),

            // Device List
            Expanded(
              child: _buildDeviceList(),
            ),

            // Scan Button
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isScanning ? null : _startDeviceDiscovery,
                icon: _isScanning
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.bluetooth_searching),
                label: Text(_isScanning ? 'Scanning...' : 'Scan for Devices'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceList() {
    if (_isScanning && _discoveredDevices.isEmpty) {
      return const Center(
        child: LoadingIndicator(message: 'Scanning for ESP32 devices...'),
      );
    }

    if (_discoveredDevices.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.bluetooth_disabled,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'No ESP32 devices found',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Make sure your ESP32 is powered on and in pairing mode.',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _startDeviceDiscovery,
              icon: const Icon(Icons.refresh),
              label: const Text('Scan Again'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _discoveredDevices.length,
      itemBuilder: (context, index) {
        final device = _discoveredDevices[index];
        final isConnecting =
            _isConnecting && _connectingDeviceAddress == device.address;

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: device.isBonded
                  ? Colors.green.withOpacity(0.2)
                  : Colors.blue.withOpacity(0.2),
              child: Text(
                device.deviceIcon,
                style: const TextStyle(fontSize: 20),
              ),
            ),
            title: Text(
              device.displayName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(device.address),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (device.isBonded) ...[
                      Icon(
                        Icons.link,
                        size: 16,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Paired',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                    Text(
                      device.deviceType,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
            trailing: isConnecting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : ElevatedButton(
                    onPressed: () => _connectToDevice(device),
                    child: const Text('Connect'),
                  ),
            isThreeLine: true,
          ),
        );
      },
    );
  }
}
