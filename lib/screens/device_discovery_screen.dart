import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/esp32_provider.dart';
import '../models/bluetooth_device.dart';
import '../models/device_type_model.dart';
import '../screens/wifi_setup_screen.dart';
import '../screens/home_screen.dart';

class DeviceDiscoveryScreen extends StatefulWidget {
  const DeviceDiscoveryScreen({super.key});

  @override
  State<DeviceDiscoveryScreen> createState() => _DeviceDiscoveryScreenState();
}

class _DeviceDiscoveryScreenState extends State<DeviceDiscoveryScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;
  bool _isScanning = false;
  List<DeviceTypeModel> _discoveredDevices = [];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.repeat();
    _startDiscovery();
  }

  Future<void> _startDiscovery() async {
    setState(() {
      _isScanning = true;
      _discoveredDevices = [];
    });

    final provider = Provider.of<ESP32Provider>(context, listen: false);

    // Simulate device discovery
    await Future.delayed(const Duration(seconds: 2));

    // Add different device types for demo
    setState(() {
      _discoveredDevices = [
        DeviceTypeModel(
          name: 'ESP32-DevBoard',
          model: 'ESP32-WROOM-32',
          description: 'Dual-mode WiFi + Bluetooth development board',
          connectivity: DeviceConnectivity.both,
          iconPath: 'assets/esp32_icon.png',
          features: ['WiFi', 'Bluetooth', 'GPIO', 'ADC', 'PWM'],
          signalStrength: -45,
          address: 'AA:BB:CC:DD:EE:FF',
        ),
        DeviceTypeModel(
          name: 'NodeMCU-01',
          model: 'NodeMCU ESP8266',
          description: 'WiFi development board',
          connectivity: DeviceConnectivity.wifi,
          iconPath: 'assets/nodemcu_icon.png',
          features: ['WiFi', 'GPIO', 'ADC', 'PWM'],
          signalStrength: -52,
          address: 'BB:CC:DD:EE:FF:AA',
        ),
        DeviceTypeModel(
          name: 'ESP32-S3',
          model: 'ESP32-S3-WROOM-1',
          description: 'Advanced ESP32 with WiFi + Bluetooth 5.0',
          connectivity: DeviceConnectivity.both,
          iconPath: 'assets/esp32s3_icon.png',
          features: ['WiFi 6', 'Bluetooth 5.0', 'AI Acceleration', 'Camera'],
          signalStrength: -38,
          address: 'CC:DD:EE:FF:AA:BB',
        ),
        DeviceTypeModel(
          name: 'Wemos D1 Mini',
          model: 'D1 Mini ESP8266',
          description: 'Compact WiFi microcontroller',
          connectivity: DeviceConnectivity.wifi,
          iconPath: 'assets/wemos_icon.png',
          features: ['WiFi', 'Compact Size', 'GPIO', 'I2C'],
          signalStrength: -58,
          address: 'DD:EE:FF:AA:BB:CC',
        ),
      ];
      _isScanning = false;
    });
    _animationController.stop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Discover Devices',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          if (!_isScanning)
            IconButton(
              onPressed: _startDiscovery,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _isScanning
                ? _buildScanningState()
                : _discoveredDevices.isEmpty
                ? _buildEmptyState()
                : _buildDeviceList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E88E5).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.search,
                  color: Color(0xFF1E88E5),
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Looking for devices',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      'Make sure your IoT device is powered on and discoverable',
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScanningState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _animation,
            builder: (context, child) {
              return Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(
                      0xFF1E88E5,
                    ).withOpacity(_animation.value),
                    width: 3,
                  ),
                ),
                child: Container(
                  margin: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Color(0xFF1E88E5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.bluetooth_searching,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 32),
          const Text(
            'Scanning for devices...',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This may take a few moments',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.device_hub_outlined,
                size: 60,
                color: Colors.grey[400],
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'No devices found',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Make sure your IoT device is:\n• Powered on\n• In pairing mode\n• Within range',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _startDiscovery,
              icon: const Icon(Icons.refresh),
              label: const Text('Scan Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E88E5),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _discoveredDevices.length,
      itemBuilder: (context, index) {
        final device = _discoveredDevices[index];
        return _buildDeviceCard(device);
      },
    );
  }

  Widget _buildDeviceCard(DeviceTypeModel device) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _connectToDevice(device),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Device header
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E88E5).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        _getDeviceIcon(device.model),
                        color: const Color(0xFF1E88E5),
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            device.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            device.model,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _getSignalIcon(device.signalStrength),
                              color: _getSignalColor(device.signalStrength),
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              device.signalDescription,
                              style: TextStyle(
                                fontSize: 12,
                                color: _getSignalColor(device.signalStrength),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${device.signalStrength} dBm',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Description
                Text(
                  device.description,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),

                // Connectivity options
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: device.supportsWiFi
                            ? const Color(0xFF4CAF50).withOpacity(0.1)
                            : Colors.grey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: device.supportsWiFi
                              ? const Color(0xFF4CAF50)
                              : Colors.grey,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.wifi,
                            size: 16,
                            color: device.supportsWiFi
                                ? const Color(0xFF4CAF50)
                                : Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'WiFi',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: device.supportsWiFi
                                  ? const Color(0xFF4CAF50)
                                  : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: device.supportsBluetooth
                            ? const Color(0xFF2196F3).withOpacity(0.1)
                            : Colors.grey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: device.supportsBluetooth
                              ? const Color(0xFF2196F3)
                              : Colors.grey,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bluetooth,
                            size: 16,
                            color: device.supportsBluetooth
                                ? const Color(0xFF2196F3)
                                : Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Bluetooth',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: device.supportsBluetooth
                                  ? const Color(0xFF2196F3)
                                  : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Features
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: device.features
                      .take(4)
                      .map(
                        (feature) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            feature,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),

                // Connect button
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E88E5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.link, color: Colors.white, size: 16),
                          const SizedBox(width: 6),
                          const Text(
                            'Connect',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _getDeviceIcon(String model) {
    String lowerModel = model.toLowerCase();
    if (lowerModel.contains('esp32-s3')) {
      return Icons.memory;
    } else if (lowerModel.contains('esp32')) {
      return Icons.developer_board;
    } else if (lowerModel.contains('nodemcu') ||
        lowerModel.contains('esp8266')) {
      return Icons.router;
    } else if (lowerModel.contains('wemos') || lowerModel.contains('d1')) {
      return Icons.settings_input_component;
    }
    return Icons.device_hub;
  }

  IconData _getSignalIcon(int strength) {
    if (strength > -50) return Icons.signal_cellular_4_bar;
    if (strength > -60) return Icons.signal_cellular_3_bar;
    if (strength > -70) return Icons.signal_cellular_2_bar;
    return Icons.signal_cellular_1_bar;
  }

  Color _getSignalColor(int strength) {
    if (strength > -50) return Colors.green;
    if (strength > -60) return Colors.orange;
    return Colors.red;
  }

  Future<void> _connectToDevice(DeviceTypeModel device) async {
    // Show connecting dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: Color(0xFF1E88E5)),
            const SizedBox(height: 20),
            Text(
              'Connecting to ${device.name}...',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Text(
              'Using ${device.connectivityDescription}',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );

    // Simulate connection delay
    await Future.delayed(const Duration(seconds: 3));

    if (mounted) {
      Navigator.of(context).pop(); // Close connecting dialog

      // Create a BluetoothDeviceModel for compatibility with WiFiSetupScreen
      final bluetoothDevice = BluetoothDeviceModel(
        name: device.name,
        address: device.address,
        isConnected: true,
        rssi: device.signalStrength,
        deviceType: device.model,
      );

      // Navigate to WiFi setup
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => WiFiSetupScreen(device: bluetoothDevice),
        ),
      );
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
}
