/// Application-wide constants for ESP32 Controller
///
/// This file contains all the constant values used throughout the app
/// to maintain consistency and make configuration changes easier.

class AppConstants {
  // App Information
  static const String appName = 'ESP32 Controller';
  static const String appVersion = '2.0.0';
  static const String appDescription = 'Modular ESP32 IoT Device Controller';

  // Connection Settings
  static const int httpTimeout = 5000; // milliseconds
  static const int websocketTimeout = 3000; // milliseconds
  static const int connectionRetryDelay = 2000; // milliseconds
  static const int maxRetryAttempts = 3;

  // ESP32 Default Settings
  static const int defaultHttpPort = 80;
  static const int defaultWebSocketPort = 81;
  static const String defaultDeviceName = 'ESP32-IoT-Controller-Modular';

  // Bluetooth Settings
  static const String bluetoothDeviceName = 'ESP32-IoT-BT-Modular';
  static const int bluetoothConnectionTimeout = 10000; // milliseconds
  static const int bluetoothDiscoveryTimeout = 15000; // milliseconds
  static const int bluetoothDataTimeout = 5000; // milliseconds

  // Data Refresh Intervals
  static const int sensorRefreshInterval = 2000; // milliseconds
  static const int statusRefreshInterval = 5000; // milliseconds
  static const int connectionCheckInterval = 10000; // milliseconds

  // UI Constants
  static const double cardBorderRadius = 12.0;
  static const double buttonBorderRadius = 8.0;
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;

  // Icon Sizes
  static const double smallIconSize = 20.0;
  static const double mediumIconSize = 24.0;
  static const double largeIconSize = 40.0;
  static const double extraLargeIconSize = 80.0;

  // Animation Durations
  static const Duration shortAnimationDuration = Duration(milliseconds: 200);
  static const Duration mediumAnimationDuration = Duration(milliseconds: 300);
  static const Duration longAnimationDuration = Duration(milliseconds: 500);

  // Validation Constants
  static const int minIpOctet = 0;
  static const int maxIpOctet = 255;
  static const int ipAddressLength = 4; // number of octets

  // Storage Keys (SharedPreferences)
  static const String keyEsp32Ip = 'esp32_ip';
  static const String keyAutoConnect = 'auto_connect';
  static const String keyLastDeviceName = 'last_device_name';
  static const String keyConnectionHistory = 'connection_history';
  static const String keyThemeMode = 'theme_mode';
  static const String keyBluetoothDeviceAddress = 'bluetooth_device_address';
  static const String keyBluetoothAutoConnect = 'bluetooth_auto_connect';
  static const String keyBluetoothConnectionHistory =
      'bluetooth_connection_history';
  static const String keyPreferredConnectionType = 'preferred_connection_type';

  // Error Messages
  static const String errorNetworkUnavailable = 'Network not available';
  static const String errorConnectionTimeout = 'Connection timeout';
  static const String errorInvalidIpAddress = 'Invalid IP address format';
  static const String errorDeviceNotFound = 'ESP32 device not found';
  static const String errorUnknown = 'An unknown error occurred';
  static const String errorBluetoothNotAvailable = 'Bluetooth not available';
  static const String errorBluetoothNotEnabled = 'Please enable Bluetooth';
  static const String errorBluetoothConnectionFailed =
      'Failed to connect to Bluetooth device';
  static const String errorBluetoothDiscoveryFailed =
      'Failed to discover Bluetooth devices';
  static const String errorBluetoothPermissionDenied =
      'Bluetooth permission denied';

  // Success Messages
  static const String successConnected = 'Successfully connected to ESP32';
  static const String successLedControlled = 'LED controlled successfully';
  static const String successRelayControlled = 'Relay controlled successfully';
  static const String successDataRefreshed = 'Data refreshed successfully';
  static const String successBluetoothConnected =
      'Successfully connected via Bluetooth';
  static const String successBluetoothDisconnected = 'Bluetooth disconnected';
  static const String successBluetoothPaired = 'Device paired successfully';

  // Default Values
  static const String defaultIpAddress = '192.168.1.100';
  static const double defaultTemperature = 0.0;
  static const double defaultHumidity = 0.0;
  static const int defaultSignalStrength = -999;

  // Connection Types
  static const String connectionTypeWifi = 'wifi';
  static const String connectionTypeBluetooth = 'bluetooth';

  // Thresholds
  static const int excellentSignalThreshold = -50; // dBm
  static const int goodSignalThreshold = -60; // dBm
  static const int fairSignalThreshold = -70; // dBm
  static const int weakSignalThreshold = -80; // dBm

  static const double highTemperatureThreshold = 35.0; // Celsius
  static const double lowTemperatureThreshold = 10.0; // Celsius
  static const double highHumidityThreshold = 80.0; // Percent
  static const double lowHumidityThreshold = 30.0; // Percent
}

/// API endpoint constants for ESP32 communication
class ApiEndpoints {
  static const String status = '/status';
  static const String sensors = '/sensors';
  static const String ledControl = '/led';
  static const String relayControl = '/relay';
  static const String root = '/';
}

/// WebSocket message types
class WebSocketMessageTypes {
  static const String statusUpdate = 'status_update';
  static const String sensorUpdate = 'sensor_update';
  static const String deviceCommand = 'device_command';
  static const String ping = 'ping';
  static const String pong = 'pong';
  static const String error = 'error';
  static const String connectionInfo = 'connection_info';
}
