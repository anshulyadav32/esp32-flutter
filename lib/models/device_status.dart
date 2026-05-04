/// Device Status Data Model
///
/// Represents the complete state of the ESP32 device including
/// sensor readings, device states, and connection information.

class DeviceStatus {
  // Sensor data
  double temperature;
  double humidity;

  // Device states
  bool ledState;
  bool relayState;
  bool buttonState;

  // Network information
  String ipAddress;
  String macAddress;
  String ssid;
  int wifiRssi;

  // System information
  String timestamp;
  int uptime;
  int freeHeap;
  String firmwareVersion;

  DeviceStatus({
    this.temperature = 0.0,
    this.humidity = 0.0,
    this.ledState = false,
    this.relayState = false,
    this.buttonState = false,
    this.ipAddress = '',
    this.macAddress = '',
    this.ssid = '',
    this.wifiRssi = 0,
    this.timestamp = '',
    this.uptime = 0,
    this.freeHeap = 0,
    this.firmwareVersion = '1.0.0',
  });

  factory DeviceStatus.fromJson(Map<String, dynamic> json) {
    return DeviceStatus(
      ledState: _parseBool(json['led'] ?? json['led_state']),
      relayState: _parseBool(json['relay'] ?? json['relay_state']),
      buttonState: _parseBool(json['button'] ?? json['button_state']),
      temperature: _parseDouble(json['temperature']),
      humidity: _parseDouble(json['humidity']),
      wifiRssi: _parseInt(json['wifi_rssi'] ?? json['rssi']),
      uptime: _parseInt(json['uptime']),
      freeHeap: _parseInt(json['free_heap']),
      ipAddress: json['ip_address'] as String? ?? '',
      macAddress: json['mac_address'] as String? ?? '',
      ssid: json['ssid'] as String? ?? '',
      timestamp: json['timestamp']?.toString() ?? '',
      firmwareVersion: json['firmware_version'] as String? ?? '1.0.0',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'led': ledState,
      'relay': relayState,
      'button': buttonState,
      'temperature': temperature,
      'humidity': humidity,
      'wifi_rssi': wifiRssi,
      'uptime': uptime,
      'free_heap': freeHeap,
      'ip_address': ipAddress,
      'mac_address': macAddress,
      'ssid': ssid,
      'timestamp': timestamp,
      'firmware_version': firmwareVersion,
    };
  }

  /// Create a copy with updated values
  DeviceStatus copyWith({
    double? temperature,
    double? humidity,
    bool? ledState,
    bool? relayState,
    bool? buttonState,
    String? ipAddress,
    String? macAddress,
    String? ssid,
    int? wifiRssi,
    String? timestamp,
    int? uptime,
    int? freeHeap,
    String? firmwareVersion,
  }) {
    return DeviceStatus(
      temperature: temperature ?? this.temperature,
      humidity: humidity ?? this.humidity,
      ledState: ledState ?? this.ledState,
      relayState: relayState ?? this.relayState,
      buttonState: buttonState ?? this.buttonState,
      ipAddress: ipAddress ?? this.ipAddress,
      macAddress: macAddress ?? this.macAddress,
      ssid: ssid ?? this.ssid,
      wifiRssi: wifiRssi ?? this.wifiRssi,
      timestamp: timestamp ?? this.timestamp,
      uptime: uptime ?? this.uptime,
      freeHeap: freeHeap ?? this.freeHeap,
      firmwareVersion: firmwareVersion ?? this.firmwareVersion,
    );
  }

  /// Check if sensor data is valid
  bool get hasSensorData {
    return temperature > -50 &&
        temperature < 100 &&
        humidity >= 0 &&
        humidity <= 100;
  }

  /// Check if network information is available
  bool get hasNetworkInfo {
    return ipAddress.isNotEmpty && ssid.isNotEmpty;
  }

  /// Get WiFi signal strength description
  String get signalStrengthDescription {
    if (wifiRssi >= -30) return 'Excellent';
    if (wifiRssi >= -50) return 'Good';
    if (wifiRssi >= -60) return 'Fair';
    if (wifiRssi >= -70) return 'Weak';
    return 'Very Weak';
  }

  /// Get uptime as human-readable string
  String get uptimeFormatted {
    if (uptime <= 0) return 'Unknown';

    final days = uptime ~/ (24 * 3600);
    final hours = (uptime % (24 * 3600)) ~/ 3600;
    final minutes = (uptime % 3600) ~/ 60;
    final seconds = uptime % 60;

    final parts = <String>[];
    if (days > 0) parts.add('${days}d');
    if (hours > 0) parts.add('${hours}h');
    if (minutes > 0) parts.add('${minutes}m');
    if (seconds > 0 || parts.isEmpty) parts.add('${seconds}s');

    return parts.join(' ');
  }

  /// Get free heap as human-readable string
  String get freeHeapFormatted {
    if (freeHeap <= 0) return 'Unknown';

    if (freeHeap >= 1024 * 1024) {
      return '${(freeHeap / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else if (freeHeap >= 1024) {
      return '${(freeHeap / 1024).toStringAsFixed(1)} KB';
    } else {
      return '$freeHeap B';
    }
  }

  @override
  String toString() {
    return 'DeviceStatus(temp: ${temperature.toStringAsFixed(1)}°C, humidity: ${humidity.toStringAsFixed(1)}%, LED: $ledState, Relay: $relayState)';
  }

  // Helper parsing methods
  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is String) {
      return value.toLowerCase() == 'true' ||
          value == '1' ||
          value.toLowerCase() == 'on';
    }
    if (value is int) return value != 0;
    return false;
  }

  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
