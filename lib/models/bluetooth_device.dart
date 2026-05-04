/// Bluetooth Device Model
///
/// Represents a Bluetooth device discovered or bonded to the app
/// with information needed for connection and display

import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

class BluetoothDeviceModel {
  final String name;
  final String address;
  final bool isBonded;
  final bool isConnected;
  final int? rssi; // Signal strength
  final String deviceType;

  const BluetoothDeviceModel({
    required this.name,
    required this.address,
    this.isBonded = false,
    this.isConnected = false,
    this.rssi,
    this.deviceType = 'Unknown',
  });

  // Create from Flutter Bluetooth Serial device
  factory BluetoothDeviceModel.fromBluetoothDevice(
      BluetoothDevice device, bool isBonded,
      {bool isConnected = false, int? rssi}) {
    return BluetoothDeviceModel(
      name: device.name ?? 'Unknown Device',
      address: device.address,
      isBonded: isBonded,
      isConnected: isConnected,
      rssi: rssi,
      deviceType: _determineDeviceType(device.name ?? ''),
    );
  }

  // Determine device type from name
  static String _determineDeviceType(String name) {
    String lowerName = name.toLowerCase();

    if (lowerName.contains('esp32') || lowerName.contains('esp-32')) {
      return 'ESP32 Device';
    } else if (lowerName.contains('iot') || lowerName.contains('sensor')) {
      return 'IoT Device';
    } else if (lowerName.contains('controller') ||
        lowerName.contains('control')) {
      return 'Controller';
    } else {
      return 'Bluetooth Device';
    }
  }

  // Check if this is likely an ESP32 device
  bool get isESP32Device =>
      name.toLowerCase().contains('esp32') ||
      name.toLowerCase().contains('esp-32') ||
      deviceType == 'ESP32 Device';

  // Get display name with fallback
  String get displayName => name.isNotEmpty ? name : 'Device ($address)';

  // Get signal strength description
  String get signalStrengthDescription {
    if (rssi == null) return 'Unknown';

    int strength = rssi!;
    if (strength >= -50) {
      return 'Excellent';
    } else if (strength >= -60) {
      return 'Very Good';
    } else if (strength >= -70) {
      return 'Good';
    } else if (strength >= -80) {
      return 'Fair';
    } else {
      return 'Poor';
    }
  }

  // Get icon for device type
  String get deviceIcon {
    if (isESP32Device) {
      return '🔌'; // ESP32/IoT device
    } else if (deviceType.contains('Controller')) {
      return '🎮'; // Controller
    } else {
      return '📱'; // Generic device
    }
  }

  // Copy with method for creating modified versions
  BluetoothDeviceModel copyWith({
    String? name,
    String? address,
    bool? isBonded,
    bool? isConnected,
    int? rssi,
    String? deviceType,
  }) {
    return BluetoothDeviceModel(
      name: name ?? this.name,
      address: address ?? this.address,
      isBonded: isBonded ?? this.isBonded,
      isConnected: isConnected ?? this.isConnected,
      rssi: rssi ?? this.rssi,
      deviceType: deviceType ?? this.deviceType,
    );
  }

  // Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'address': address,
      'isBonded': isBonded,
      'isConnected': isConnected,
      'rssi': rssi,
      'deviceType': deviceType,
    };
  }

  // Create from JSON
  factory BluetoothDeviceModel.fromJson(Map<String, dynamic> json) {
    return BluetoothDeviceModel(
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      isBonded: json['isBonded'] ?? false,
      isConnected: json['isConnected'] ?? false,
      rssi: json['rssi'],
      deviceType: json['deviceType'] ?? 'Unknown',
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is BluetoothDeviceModel &&
        other.address == address; // Use address as unique identifier
  }

  @override
  int get hashCode => address.hashCode;

  @override
  String toString() {
    return 'BluetoothDeviceModel(name: $name, address: $address, isBonded: $isBonded, isConnected: $isConnected, deviceType: $deviceType)';
  }
}
