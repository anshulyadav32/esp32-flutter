/// Enhanced ESP32 Provider - Modular Architecture
///
/// This provider manages all ESP32 communication using a modular approach
/// with separate HTTP and WebSocket services, better error handling,
/// and connection management.

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import '../services/http_service.dart';
import '../services/storage_service.dart';
import '../services/bluetooth_service.dart';
import '../models/device_status.dart';
import '../models/connection_history_entry.dart';
import '../models/bluetooth_device.dart';
import '../constants/app_constants.dart';
import '../utils/network_utils.dart';
import '../utils/format_utils.dart';

enum ConnectionState {
  disconnected,
  connecting,
  connected,
  reconnecting,
  error,
}

class ESP32Provider extends ChangeNotifier {
  // Services
  final HttpService _httpService = HttpService();
  final StorageService _storageService = StorageService.instance;
  final BluetoothService _bluetoothService = BluetoothService();

  // Connection state
  ConnectionState _connectionState = ConnectionState.disconnected;
  String _connectionType =
      AppConstants.connectionTypeWifi; // 'wifi' or 'bluetooth'
  String _baseUrl = '';
  String _lastError = '';

  // Device data
  DeviceStatus _deviceStatus = DeviceStatus();

  // WiFi connection
  WebSocketChannel? _webSocketChannel;
  StreamSubscription? _webSocketSubscription;
  Timer? _pingTimer;
  Timer? _reconnectTimer;
  bool _isReconnecting = false;

  // Bluetooth connection
  StreamSubscription? _bluetoothDataSubscription;
  StreamSubscription? _bluetoothStatusSubscription;
  StreamSubscription? _bluetoothConnectionStateSubscription;
  BluetoothDeviceModel? _connectedBluetoothDevice;

  // Auto-refresh timers
  Timer? _statusRefreshTimer;
  Timer? _sensorRefreshTimer;

  // Getters
  ConnectionState get connectionState => _connectionState;
  bool get isConnected => _connectionState == ConnectionState.connected;
  bool get isConnecting => _connectionState == ConnectionState.connecting;
  bool get isReconnecting => _connectionState == ConnectionState.reconnecting;
  DeviceStatus get deviceStatus => _deviceStatus;
  String get baseUrl => _baseUrl;
  String get lastError => _lastError;
  String get ipAddress => NetworkUtils.extractIpAddress(_baseUrl);

  // Connection type getters
  String get connectionType => _connectionType;
  bool get isWiFiConnection =>
      _connectionType == AppConstants.connectionTypeWifi;
  bool get isBluetoothConnection =>
      _connectionType == AppConstants.connectionTypeBluetooth;
  BluetoothDeviceModel? get connectedBluetoothDevice =>
      _connectedBluetoothDevice;

  @override
  void dispose() {
    _cleanup();
    _httpService.dispose();
    _bluetoothService.dispose();
    super.dispose();
  }

  /// Load saved connection and attempt auto-connect
  Future<void> loadSavedConnection() async {
    final savedIp = await _storageService.getEsp32Ip();
    final autoConnect = await _storageService.getAutoConnect();

    if (savedIp != null && savedIp.isNotEmpty && autoConnect) {
      await connectToESP32(savedIp);
    }
  }

  /// Connect to ESP32 device
  Future<bool> connectToESP32(String ipAddress) async {
    if (_connectionState == ConnectionState.connecting) return false;

    _setConnectionState(ConnectionState.connecting);
    _lastError = '';

    try {
      // Validate IP address
      if (!NetworkUtils.isValidIpAddress(ipAddress)) {
        throw Exception(AppConstants.errorInvalidIpAddress);
      }

      // Setup HTTP service
      _baseUrl = NetworkUtils.formatBaseUrl(ipAddress);
      _httpService.setBaseUrl(_baseUrl);

      // Test connection
      final deviceStatus = await _httpService.getDeviceStatus();
      _deviceStatus = deviceStatus;

      // Save successful connection
      await _storageService.saveEsp32Ip(ipAddress);
      await _storageService.addConnectionHistory(
        ConnectionHistoryEntry(
          ipAddress: ipAddress,
          deviceName: AppConstants.defaultDeviceName,
          lastConnected: DateTime.now(),
          wasSuccessful: true,
        ),
      );

      // Setup WebSocket connection
      await _setupWebSocket();

      // Start auto-refresh timers
      _startAutoRefresh();

      _setConnectionState(ConnectionState.connected);

      debugPrint('✅ Connected to ESP32 at $ipAddress');
      return true;
    } catch (e) {
      _lastError = FormatUtils.formatErrorMessage(e.toString());
      debugPrint('❌ Connection failed: $_lastError');

      // Save failed connection to history
      await _storageService.addConnectionHistory(
        ConnectionHistoryEntry(
          ipAddress: ipAddress,
          deviceName: AppConstants.defaultDeviceName,
          lastConnected: DateTime.now(),
          wasSuccessful: false,
        ),
      );

      _setConnectionState(ConnectionState.error);
      return false;
    }
  }

  /// Disconnect from ESP32 device
  Future<void> disconnect() async {
    debugPrint('🔌 Disconnecting from ESP32');

    _cleanup();
    _deviceStatus = DeviceStatus();
    _baseUrl = '';
    _lastError = '';
    _connectedBluetoothDevice = null;

    _setConnectionState(ConnectionState.disconnected);
  }

  /// Initialize Bluetooth service
  Future<bool> initializeBluetooth() async {
    return await _bluetoothService.initialize();
  }

  /// Get available Bluetooth devices
  Future<List<BluetoothDeviceModel>> discoverBluetoothDevices() async {
    return await _bluetoothService.discoverDevices();
  }

  /// Connect to ESP32 via Bluetooth
  Future<bool> connectToBluetooth(BluetoothDeviceModel device) async {
    if (_connectionState == ConnectionState.connecting) return false;

    _setConnectionState(ConnectionState.connecting);
    _lastError = '';
    _connectionType = AppConstants.connectionTypeBluetooth;

    try {
      // Convert to FlutterBluetoothSerial device
      final bluetoothDevice = BluetoothDevice(
        name: device.name,
        address: device.address,
      );

      // Connect to device
      final success = await _bluetoothService.connectToDevice(bluetoothDevice);

      if (success) {
        _connectedBluetoothDevice = device;

        // Setup Bluetooth data streams
        _setupBluetoothStreams();

        // Start auto-refresh for Bluetooth connection
        _startAutoRefresh();

        _setConnectionState(ConnectionState.connected);

        // Save connection
        await _storageService.savePreference(
            AppConstants.keyBluetoothDeviceAddress, device.address);

        debugPrint('✅ Connected to ESP32 via Bluetooth: ${device.name}');
        return true;
      } else {
        throw Exception(_bluetoothService.lastError);
      }
    } catch (e) {
      _lastError = FormatUtils.formatErrorMessage(e.toString());
      debugPrint('❌ Bluetooth connection failed: $_lastError');

      _setConnectionState(ConnectionState.error);
      _connectionType = AppConstants.connectionTypeWifi; // Reset to WiFi
      return false;
    }
  }

  /// Setup Bluetooth data streams
  void _setupBluetoothStreams() {
    // Listen to Bluetooth data stream
    _bluetoothDataSubscription = _bluetoothService.dataStream.listen(
      (data) {
        debugPrint('📥 Bluetooth data received: $data');
      },
      onError: (error) {
        debugPrint('❌ Bluetooth data stream error: $error');
      },
    );

    // Listen to device status updates from Bluetooth
    _bluetoothStatusSubscription = _bluetoothService.statusStream.listen(
      (status) {
        _deviceStatus = status;
        notifyListeners();
      },
      onError: (error) {
        debugPrint('❌ Bluetooth status stream error: $error');
      },
    );

    // Listen to Bluetooth connection state changes
    _bluetoothConnectionStateSubscription =
        _bluetoothService.connectionStateStream.listen(
      (state) {
        switch (state) {
          case BluetoothConnectionState.connected:
            if (_connectionState != ConnectionState.connected) {
              _setConnectionState(ConnectionState.connected);
            }
            break;
          case BluetoothConnectionState.disconnected:
            if (_connectionState == ConnectionState.connected) {
              disconnect();
            }
            break;
          case BluetoothConnectionState.error:
            _lastError = _bluetoothService.lastError;
            _setConnectionState(ConnectionState.error);
            break;
          default:
            break;
        }
      },
    );
  }

  /// Check if Bluetooth is enabled
  Future<bool> isBluetoothEnabled() async {
    return await _bluetoothService.isBluetoothEnabled();
  }

  /// Request to enable Bluetooth
  Future<bool> enableBluetooth() async {
    return await _bluetoothService.enableBluetooth();
  }

  /// Setup WebSocket connection for real-time updates
  Future<void> _setupWebSocket() async {
    try {
      final wsUrl = NetworkUtils.formatWebSocketUrl(_baseUrl);
      _webSocketChannel = WebSocketChannel.connect(Uri.parse(wsUrl));

      _webSocketSubscription = _webSocketChannel!.stream.listen(
        _handleWebSocketMessage,
        onError: _handleWebSocketError,
        onDone: _handleWebSocketDone,
      );

      // Start ping timer to keep connection alive
      _startPingTimer();

      debugPrint('🔌 WebSocket connected');
    } catch (e) {
      debugPrint('⚠️ WebSocket setup failed: $e');
      // Continue without WebSocket - HTTP still works
    }
  }

  /// Handle incoming WebSocket messages
  void _handleWebSocketMessage(dynamic data) {
    try {
      final jsonData = json.decode(data) as Map<String, dynamic>;
      final messageType = jsonData['type'] as String?;

      switch (messageType) {
        case WebSocketMessageTypes.statusUpdate:
          _deviceStatus = DeviceStatus.fromJson(jsonData);
          notifyListeners();
          break;

        case WebSocketMessageTypes.sensorUpdate:
          _updateSensorData(jsonData);
          notifyListeners();
          break;

        case WebSocketMessageTypes.pong:
          // Ping response received - connection is alive
          break;

        default:
          debugPrint('📨 Unknown WebSocket message type: $messageType');
      }
    } catch (e) {
      debugPrint('❌ WebSocket message parsing error: $e');
    }
  }

  /// Handle WebSocket errors
  void _handleWebSocketError(error) {
    debugPrint('❌ WebSocket error: $error');

    // Try to reconnect if we were connected
    if (_connectionState == ConnectionState.connected && !_isReconnecting) {
      _startReconnectTimer();
    }
  }

  /// Handle WebSocket connection closed
  void _handleWebSocketDone() {
    debugPrint('🔌 WebSocket connection closed');

    // Try to reconnect if we were connected
    if (_connectionState == ConnectionState.connected && !_isReconnecting) {
      _startReconnectTimer();
    }
  }

  /// Update sensor data from WebSocket message
  void _updateSensorData(Map<String, dynamic> data) {
    _deviceStatus.temperature =
        (data['temperature'] ?? _deviceStatus.temperature).toDouble();
    _deviceStatus.humidity =
        (data['humidity'] ?? _deviceStatus.humidity).toDouble();
    _deviceStatus.timestamp = data['timestamp'] ?? _deviceStatus.timestamp;
  }

  /// Start ping timer to keep WebSocket alive
  void _startPingTimer() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _sendWebSocketPing();
    });
  }

  /// Send ping message via WebSocket
  void _sendWebSocketPing() {
    if (_webSocketChannel != null) {
      try {
        final pingMessage = json.encode({
          'command': 'ping',
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        });
        _webSocketChannel!.sink.add(pingMessage);
      } catch (e) {
        debugPrint('❌ Failed to send WebSocket ping: $e');
      }
    }
  }

  /// Start reconnection timer
  void _startReconnectTimer() {
    if (_isReconnecting) return;

    _isReconnecting = true;
    _setConnectionState(ConnectionState.reconnecting);

    _reconnectTimer?.cancel();
    _reconnectTimer = Timer.periodic(
      Duration(milliseconds: AppConstants.connectionRetryDelay),
      _attemptReconnection,
    );
  }

  /// Attempt to reconnect
  void _attemptReconnection(Timer timer) async {
    if (_baseUrl.isEmpty) {
      timer.cancel();
      _isReconnecting = false;
      return;
    }

    try {
      // Test HTTP connection
      final isConnected = await _httpService.testConnection();

      if (isConnected) {
        // Re-establish WebSocket connection
        await _setupWebSocket();

        _setConnectionState(ConnectionState.connected);
        _isReconnecting = false;
        timer.cancel();

        debugPrint('✅ Reconnected to ESP32');
      } else {
        debugPrint('🔄 Reconnection attempt failed');
      }
    } catch (e) {
      debugPrint('❌ Reconnection error: $e');
    }
  }

  /// Start auto-refresh timers
  void _startAutoRefresh() {
    // Status refresh timer
    _statusRefreshTimer?.cancel();
    _statusRefreshTimer = Timer.periodic(
      Duration(milliseconds: AppConstants.statusRefreshInterval),
      (_) => refreshStatus(),
    );

    // Sensor refresh timer
    _sensorRefreshTimer?.cancel();
    _sensorRefreshTimer = Timer.periodic(
      Duration(milliseconds: AppConstants.sensorRefreshInterval),
      (_) => refreshSensorData(),
    );
  }

  /// Control LED
  Future<bool> controlLED(bool turnOn) async {
    if (!isConnected) return false;

    try {
      bool success = false;

      if (isWiFiConnection) {
        success = await _httpService.controlLED(turnOn);
      } else if (isBluetoothConnection) {
        success = await _bluetoothService.controlLED(turnOn);
      }

      if (success) {
        _deviceStatus.ledState = turnOn;
        notifyListeners();
      }

      return success;
    } catch (e) {
      debugPrint('❌ LED control failed: $e');
      return false;
    }
  }

  /// Control relay
  Future<bool> controlRelay(bool turnOn) async {
    if (!isConnected) return false;

    try {
      bool success = false;

      if (isWiFiConnection) {
        success = await _httpService.controlRelay(turnOn);
      } else if (isBluetoothConnection) {
        success = await _bluetoothService.controlRelay(turnOn);
      }

      if (success) {
        _deviceStatus.relayState = turnOn;
        notifyListeners();
      }

      return success;
    } catch (e) {
      debugPrint('❌ Relay control failed: $e');
      return false;
    }
  }

  /// Refresh sensor data
  Future<void> refreshSensorData() async {
    if (!isConnected) return;

    try {
      if (isWiFiConnection) {
        final sensorData = await _httpService.getSensorData();

        _deviceStatus.temperature =
            (sensorData['temperature'] ?? _deviceStatus.temperature).toDouble();
        _deviceStatus.humidity =
            (sensorData['humidity'] ?? _deviceStatus.humidity).toDouble();
        _deviceStatus.timestamp =
            sensorData['timestamp'] ?? _deviceStatus.timestamp;

        notifyListeners();
      } else if (isBluetoothConnection) {
        // For Bluetooth, request sensor data via command
        await _bluetoothService.requestSensorData();
        // Data will be received via stream and handled in _setupBluetoothStreams
      }
    } catch (e) {
      debugPrint('❌ Sensor data refresh failed: $e');
    }
  }

  /// Refresh complete device status
  Future<void> refreshStatus() async {
    if (!isConnected) return;

    try {
      if (isWiFiConnection) {
        _deviceStatus = await _httpService.getDeviceStatus();
        notifyListeners();
      } else if (isBluetoothConnection) {
        // For Bluetooth, request status via command
        await _bluetoothService.requestStatus();
        // Status will be received via stream and handled in _setupBluetoothStreams
      }
    } catch (e) {
      debugPrint('❌ Status refresh failed: $e');

      // If status refresh fails, we might be disconnected (WiFi only)
      if (isWiFiConnection &&
          (e.toString().contains('timeout') ||
              e.toString().contains('connection'))) {
        _startReconnectTimer();
      }
    }
  }

  /// Set connection state and notify listeners
  void _setConnectionState(ConnectionState state) {
    _connectionState = state;
    notifyListeners();
  }

  /// Clean up all resources
  void _cleanup() {
    // WiFi cleanup
    _pingTimer?.cancel();
    _reconnectTimer?.cancel();
    _statusRefreshTimer?.cancel();
    _sensorRefreshTimer?.cancel();

    _webSocketSubscription?.cancel();
    _webSocketChannel?.sink.close();

    _pingTimer = null;
    _reconnectTimer = null;
    _statusRefreshTimer = null;
    _sensorRefreshTimer = null;
    _webSocketSubscription = null;
    _webSocketChannel = null;

    // Bluetooth cleanup
    _bluetoothDataSubscription?.cancel();
    _bluetoothStatusSubscription?.cancel();
    _bluetoothConnectionStateSubscription?.cancel();

    if (isBluetoothConnection) {
      _bluetoothService.disconnect();
    }

    _bluetoothDataSubscription = null;
    _bluetoothStatusSubscription = null;
    _bluetoothConnectionStateSubscription = null;

    _isReconnecting = false;
  }
}
