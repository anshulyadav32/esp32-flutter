/// Connection History Entry Model
///
/// Represents a connection attempt to an ESP32 device,
/// including IP address, device name, timestamp, and success status.

class ConnectionHistoryEntry {
  final String ipAddress;
  final String deviceName;
  final DateTime lastConnected;
  final bool wasSuccessful;

  ConnectionHistoryEntry({
    required this.ipAddress,
    required this.deviceName,
    required this.lastConnected,
    required this.wasSuccessful,
  });

  Map<String, dynamic> toJson() => {
        'ipAddress': ipAddress,
        'deviceName': deviceName,
        'lastConnected': lastConnected.millisecondsSinceEpoch,
        'wasSuccessful': wasSuccessful,
      };

  factory ConnectionHistoryEntry.fromJson(Map<String, dynamic> json) =>
      ConnectionHistoryEntry(
        ipAddress: json['ipAddress'] ?? '',
        deviceName: json['deviceName'] ?? 'Unknown Device',
        lastConnected:
            DateTime.fromMillisecondsSinceEpoch(json['lastConnected'] ?? 0),
        wasSuccessful: json['wasSuccessful'] ?? false,
      );

  @override
  String toString() {
    return 'ConnectionHistoryEntry(ip: $ipAddress, device: $deviceName, success: $wasSuccessful)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is ConnectionHistoryEntry &&
        other.ipAddress == ipAddress &&
        other.deviceName == deviceName &&
        other.lastConnected == lastConnected &&
        other.wasSuccessful == wasSuccessful;
  }

  @override
  int get hashCode {
    return Object.hash(
      ipAddress,
      deviceName,
      lastConnected,
      wasSuccessful,
    );
  }
}
