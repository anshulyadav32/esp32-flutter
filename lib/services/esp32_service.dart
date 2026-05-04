import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/device_status.dart';

class ESP32Service extends ChangeNotifier {
  String _baseUrl = '';
  bool _isConnected = false;
  DeviceStatus _deviceStatus = DeviceStatus();
  WebSocketChannel? _webSocketChannel;
  Timer? _pingTimer;
  bool _isConnecting = false;

  // Getters
  bool get isConnected => _isConnected;
  bool get isConnecting => _isConnecting;
  DeviceStatus get deviceStatus => _deviceStatus;
  String get baseUrl => _baseUrl;

  ESP32Service() {
    _loadSavedConnection();
  }

  // Load saved IP address from shared preferences
  Future<void> _loadSavedConnection() async {
    final prefs = await SharedPreferences.getInstance();
    final savedIp = prefs.getString('esp32_ip');
    if (savedIp != null && savedIp.isNotEmpty) {
      _baseUrl = 'http://$savedIp';
      // Try to connect automatically
      await connectToESP32(savedIp);
    }
  }

  // Save IP address to shared preferences
  Future<void> _saveConnection(String ipAddress) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('esp32_ip', ipAddress);
  }

  // Connect to ESP32
  Future<bool> connectToESP32(String ipAddress) async {
    if (_isConnecting) return false;

    _isConnecting = true;
    notifyListeners();

    try {
      // Ensure proper URL format
      if (!ipAddress.startsWith('http://') &&
          !ipAddress.startsWith('https://')) {
        ipAddress = 'http://$ipAddress';
      }

      // Remove trailing slashes
      _baseUrl = ipAddress.replaceAll(RegExp(r'/+$'), '');

      // Test connection by getting status
      final response = await http
          .get(
            Uri.parse('$_baseUrl/status'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _deviceStatus = DeviceStatus.fromJson(data);
        _isConnected = true;

        // Save successful connection
        final cleanIp = _baseUrl
            .replaceAll('http://', '')
            .replaceAll('https://', '');
        await _saveConnection(cleanIp);

        // Setup WebSocket connection
        await _setupWebSocket();

        // Start ping timer to check connection
        _startPingTimer();

        _isConnecting = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Connection failed: $e');
    }

    _isConnected = false;
    _isConnecting = false;
    notifyListeners();
    return false;
  }

  // Setup WebSocket for real-time updates
  Future<void> _setupWebSocket() async {
    try {
      final wsUrl = _baseUrl
          .replaceFirst('http://', 'ws://')
          .replaceFirst('https://', 'wss://');
      _webSocketChannel = WebSocketChannel.connect(Uri.parse('$wsUrl:81'));

      _webSocketChannel!.stream.listen(
        (data) {
          try {
            final jsonData = json.decode(data);
            if (jsonData['type'] == 'status_update') {
              _deviceStatus = DeviceStatus.fromJson(jsonData);
              notifyListeners();
            }
          } catch (e) {
            debugPrint('WebSocket data parsing error: $e');
          }
        },
        onError: (error) {
          debugPrint('WebSocket error: $error');
        },
        onDone: () {
          debugPrint('WebSocket connection closed');
        },
      );
    } catch (e) {
      debugPrint('WebSocket setup failed: $e');
    }
  }

  // Start ping timer to check connection status
  void _startPingTimer() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      if (!await _pingDevice()) {
        await disconnect();
      }
    });
  }

  // Ping device to check if still connected
  Future<bool> _pingDevice() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/status'))
          .timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // Disconnect from ESP32
  Future<void> disconnect() async {
    _isConnected = false;
    _pingTimer?.cancel();
    await _webSocketChannel?.sink.close();
    _webSocketChannel = null;
    notifyListeners();
  }

  // Control LED
  Future<bool> controlLED(bool turnOn) async {
    if (!_isConnected) return false;

    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/led'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {'state': turnOn ? 'on' : 'off'},
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          _deviceStatus.ledState = data['led'];
          notifyListeners();
          return true;
        }
      }
    } catch (e) {
      debugPrint('LED control failed: $e');
    }
    return false;
  }

  // Control Relay
  Future<bool> controlRelay(bool turnOn) async {
    if (!_isConnected) return false;

    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/relay'),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {'state': turnOn ? 'on' : 'off'},
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          _deviceStatus.relayState = data['relay'];
          notifyListeners();
          return true;
        }
      }
    } catch (e) {
      debugPrint('Relay control failed: $e');
    }
    return false;
  }

  // Get sensor data
  Future<void> refreshSensorData() async {
    if (!_isConnected) return;

    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/sensors'))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _deviceStatus.temperature = data['temperature']?.toDouble() ?? 0.0;
        _deviceStatus.humidity = data['humidity']?.toDouble() ?? 0.0;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Sensor data refresh failed: $e');
    }
  }

  // Get complete device status
  Future<void> refreshStatus() async {
    if (!_isConnected) return;

    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/status'))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _deviceStatus = DeviceStatus.fromJson(data);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Status refresh failed: $e');
    }
  }

  @override
  void dispose() {
    _pingTimer?.cancel();
    _webSocketChannel?.sink.close();
    super.dispose();
  }
}
