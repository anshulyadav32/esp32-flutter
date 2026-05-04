/// Bluetooth Service - ESP32 Controller
///
/// This service handles Bluetooth communication with ESP32 devices,
/// including device discovery, connection management, and data exchange.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:permission_handler/permission_handler.dart';
import '../constants/app_constants.dart';
import '../models/device_status.dart';
import '../models/bluetooth_device.dart';

enum BluetoothConnectionState {
  disconnected,
  discovering,
  connecting,
  connected,
  error,
}

class BluetoothService {
  static final BluetoothService _instance = BluetoothService._internal();
  factory BluetoothService() => _instance;
  BluetoothService._internal();

  // Connection management
  BluetoothConnection? _connection;
  BluetoothDevice? _connectedDevice;
  BluetoothConnectionState _connectionState =
      BluetoothConnectionState.disconnected;
  String _lastError = '';

  // Data streaming
  final StreamController<String> _dataController =
      StreamController<String>.broadcast();
  final StreamController<DeviceStatus> _statusController =
      StreamController<DeviceStatus>.broadcast();
  final StreamController<BluetoothConnectionState> _connectionStateController =
      StreamController<BluetoothConnectionState>.broadcast();

  StreamSubscription<Uint8List>? _dataSubscription;
  String _receiveBuffer = '';

  // Getters
  BluetoothConnectionState get connectionState => _connectionState;
  BluetoothDevice? get connectedDevice => _connectedDevice;
  String get lastError => _lastError;
  bool get isConnected =>
      _connectionState == BluetoothConnectionState.connected;

  // Streams
  Stream<String> get dataStream => _dataController.stream;
  Stream<DeviceStatus> get statusStream => _statusController.stream;
  Stream<BluetoothConnectionState> get connectionStateStream =>
      _connectionStateController.stream;

  // Initialize Bluetooth service
  Future<bool> initialize() async {
    try {
      // Check if Bluetooth is available
      bool? isAvailable = await FlutterBluetoothSerial.instance.isAvailable;
      if (isAvailable != true) {
        _setError(AppConstants.errorBluetoothNotAvailable);
        return false;
      }

      // Request permissions
      if (!await _requestPermissions()) {
        _setError(AppConstants.errorBluetoothPermissionDenied);
        return false;
      }

      debugPrint('✅ Bluetooth service initialized');
      return true;
    } catch (e) {
      _setError('Failed to initialize Bluetooth: $e');
      return false;
    }
  }

  // Request necessary Bluetooth permissions
  Future<bool> _requestPermissions() async {
    Map<Permission, PermissionStatus> permissions = await [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();

    return permissions.values.every((status) =>
        status == PermissionStatus.granted ||
        status == PermissionStatus.limited);
  }

  // Check if Bluetooth is enabled
  Future<bool> isBluetoothEnabled() async {
    bool? isEnabled = await FlutterBluetoothSerial.instance.isEnabled;
    return isEnabled == true;
  }

  // Request to enable Bluetooth
  Future<bool> enableBluetooth() async {
    bool? result = await FlutterBluetoothSerial.instance.requestEnable();
    return result == true;
  }

  // Discover available Bluetooth devices
  Future<List<BluetoothDeviceModel>> discoverDevices() async {
    if (!await isBluetoothEnabled()) {
      _setError(AppConstants.errorBluetoothNotEnabled);
      return [];
    }

    _setConnectionState(BluetoothConnectionState.discovering);

    List<BluetoothDeviceModel> devices = [];

    try {
      // Get bonded devices first
      List<BluetoothDevice> bondedDevices =
          await FlutterBluetoothSerial.instance.getBondedDevices();
      for (BluetoothDevice device in bondedDevices) {
        devices.add(BluetoothDeviceModel.fromBluetoothDevice(device, true));
      }

      // Start discovery for nearby devices
      StreamSubscription<BluetoothDiscoveryResult>? discoverySubscription;
      Completer<void> discoveryCompleter = Completer<void>();

      discoverySubscription =
          FlutterBluetoothSerial.instance.startDiscovery().listen(
        (result) {
          // Only add ESP32 devices or devices with our target name pattern
          if (_isESP32Device(result.device)) {
            // Check if device already exists in bonded devices
            bool alreadyExists =
                devices.any((d) => d.address == result.device.address);
            if (!alreadyExists) {
              devices.add(BluetoothDeviceModel.fromBluetoothDevice(
                  result.device, false));
            }
          }
        },
        onError: (error) {
          debugPrint('❌ Discovery error: $error');
          if (!discoveryCompleter.isCompleted) {
            discoveryCompleter.complete();
          }
        },
        onDone: () {
          if (!discoveryCompleter.isCompleted) {
            discoveryCompleter.complete();
          }
        },
      );

      // Wait for discovery to complete or timeout
      await Future.any([
        discoveryCompleter.future,
        Future.delayed(
            Duration(milliseconds: AppConstants.bluetoothDiscoveryTimeout)),
      ]);

      await discoverySubscription.cancel();
      _setConnectionState(BluetoothConnectionState.disconnected);

      debugPrint('🔍 Found ${devices.length} Bluetooth devices');
      return devices;
    } catch (e) {
      _setError(AppConstants.errorBluetoothDiscoveryFailed);
      _setConnectionState(BluetoothConnectionState.error);
      return [];
    }
  }

  // Check if device is likely an ESP32
  bool _isESP32Device(BluetoothDevice device) {
    String name = device.name ?? '';
    String address = device.address;

    // Check for ESP32 patterns in name
    List<String> esp32Patterns = [
      'ESP32',
      'ESP-32',
      AppConstants.bluetoothDeviceName.toLowerCase(),
      'esp32-iot',
    ];

    for (String pattern in esp32Patterns) {
      if (name.toLowerCase().contains(pattern.toLowerCase())) {
        return true;
      }
    }

    // ESP32 MAC address patterns (Espressif Systems)
    // Espressif MAC addresses typically start with certain prefixes
    List<String> espressifPrefixes = [
      '24:6F:28',
      '30:AE:A4',
      '7C:9E:BD',
      'A4:CF:12',
      'B4:E6:2D',
      'CC:50:E3',
      'DC:A6:32',
      'EC:FA:BC',
      'F0:08:D1',
      'F4:CF:A2',
    ];

    for (String prefix in espressifPrefixes) {
      if (address.toUpperCase().startsWith(prefix)) {
        return true;
      }
    }

    return false;
  }

  // Connect to a specific Bluetooth device
  Future<bool> connectToDevice(BluetoothDevice device) async {
    if (_connection != null) {
      await disconnect();
    }

    _setConnectionState(BluetoothConnectionState.connecting);

    try {
      debugPrint(
          '📱 Connecting to Bluetooth device: ${device.name} (${device.address})');

      _connection = await BluetoothConnection.toAddress(device.address);
      _connectedDevice = device;

      // Set up data streaming
      _dataSubscription = _connection!.input!.listen(
        _handleIncomingData,
        onError: _handleConnectionError,
        onDone: _handleConnectionDone,
      );

      _setConnectionState(BluetoothConnectionState.connected);
      debugPrint('✅ Connected to Bluetooth device: ${device.name}');

      // Request initial status
      await sendCommand('GET_STATUS');

      return true;
    } catch (e) {
      _setError('${AppConstants.errorBluetoothConnectionFailed}: $e');
      _setConnectionState(BluetoothConnectionState.error);
      return false;
    }
  }

  // Disconnect from current device
  Future<void> disconnect() async {
    if (_connection != null) {
      await _dataSubscription?.cancel();
      await _connection?.close();

      _connection = null;
      _connectedDevice = null;
      _dataSubscription = null;
      _receiveBuffer = '';

      _setConnectionState(BluetoothConnectionState.disconnected);
      debugPrint('📱 Bluetooth disconnected');
    }
  }

  // Send command to connected ESP32 device
  Future<bool> sendCommand(String command,
      [Map<String, dynamic>? params]) async {
    if (!isConnected || _connection == null) {
      _setError('No Bluetooth connection available');
      return false;
    }

    try {
      String message;

      if (params != null) {
        // Send as JSON
        Map<String, dynamic> jsonMessage = {
          'command': command,
          'params': params,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        };
        message = json.encode(jsonMessage);
      } else {
        // Send as simple command
        message = command;
      }

      // Add newline for ESP32 parsing
      message += '\n';

      _connection!.output.add(Uint8List.fromList(message.codeUnits));
      await _connection!.output.allSent;

      debugPrint('📤 Bluetooth sent: $command');
      return true;
    } catch (e) {
      _setError('Failed to send command: $e');
      return false;
    }
  }

  // Control LED via Bluetooth
  Future<bool> controlLED(bool turnOn) async {
    return await sendCommand(turnOn ? 'LED_ON' : 'LED_OFF');
  }

  // Control Relay via Bluetooth
  Future<bool> controlRelay(bool turnOn) async {
    return await sendCommand(turnOn ? 'RELAY_ON' : 'RELAY_OFF');
  }

  // Request sensor data
  Future<bool> requestSensorData() async {
    return await sendCommand('GET_SENSORS');
  }

  // Request device status
  Future<bool> requestStatus() async {
    return await sendCommand('GET_STATUS');
  }

  // Handle incoming data from Bluetooth
  void _handleIncomingData(Uint8List data) {
    String receivedString = String.fromCharCodes(data);
    _receiveBuffer += receivedString;

    // Process complete messages (ended with newline)
    while (_receiveBuffer.contains('\n')) {
      int newlineIndex = _receiveBuffer.indexOf('\n');
      String message = _receiveBuffer.substring(0, newlineIndex).trim();
      _receiveBuffer = _receiveBuffer.substring(newlineIndex + 1);

      if (message.isNotEmpty) {
        debugPrint('📥 Bluetooth received: $message');
        _processMessage(message);
      }
    }
  }

  // Process received message
  void _processMessage(String message) {
    _dataController.add(message);

    try {
      // Try to parse as JSON
      Map<String, dynamic> data = json.decode(message);
      String messageType = data['type'] ?? '';

      switch (messageType) {
        case 'status':
        case 'device_state':
          // Parse as device status
          DeviceStatus status = DeviceStatus.fromJson(data);
          _statusController.add(status);
          break;

        case 'sensor_data':
          // Create device status with sensor data
          DeviceStatus sensorStatus = DeviceStatus(
            temperature: (data['temperature'] ?? 0.0).toDouble(),
            humidity: (data['humidity'] ?? 0.0).toDouble(),
            timestamp: data['timestamp']?.toString() ?? '',
          );
          _statusController.add(sensorStatus);
          break;

        case 'heartbeat':
          debugPrint('💗 Bluetooth heartbeat received');
          break;

        case 'command_response':
          debugPrint('📋 Command response: ${data['status']}');
          break;

        default:
          debugPrint('📨 Unknown Bluetooth message type: $messageType');
      }
    } catch (e) {
      // Not JSON, treat as plain text
      debugPrint('📨 Bluetooth text message: $message');
    }
  }

  // Handle connection errors
  void _handleConnectionError(error) {
    debugPrint('❌ Bluetooth connection error: $error');
    _setError('Connection error: $error');
    _setConnectionState(BluetoothConnectionState.error);
  }

  // Handle connection done
  void _handleConnectionDone() {
    debugPrint('📱 Bluetooth connection closed');
    disconnect();
  }

  // Set connection state and notify listeners
  void _setConnectionState(BluetoothConnectionState state) {
    _connectionState = state;
    _connectionStateController.add(state);
  }

  // Set error message
  void _setError(String error) {
    _lastError = error;
    debugPrint('❌ Bluetooth error: $error');
  }

  // Dispose resources
  void dispose() {
    disconnect();
    _dataController.close();
    _statusController.close();
    _connectionStateController.close();
  }
}
