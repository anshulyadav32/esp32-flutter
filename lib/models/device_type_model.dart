/// Device Type Model
///
/// Represents different types of IoT devices with their connectivity capabilities

enum DeviceConnectivity { bluetooth, wifi, both }

class DeviceTypeModel {
  final String name;
  final String model;
  final String description;
  final DeviceConnectivity connectivity;
  final String iconPath;
  final List<String> features;
  final int signalStrength;
  final String address;

  const DeviceTypeModel({
    required this.name,
    required this.model,
    required this.description,
    required this.connectivity,
    required this.iconPath,
    required this.features,
    required this.signalStrength,
    required this.address,
  });

  // Get connectivity description
  String get connectivityDescription {
    switch (connectivity) {
      case DeviceConnectivity.bluetooth:
        return 'Bluetooth Only';
      case DeviceConnectivity.wifi:
        return 'WiFi Only';
      case DeviceConnectivity.both:
        return 'WiFi + Bluetooth';
    }
  }

  // Get connectivity icon
  String get connectivityIcon {
    switch (connectivity) {
      case DeviceConnectivity.bluetooth:
        return 'bluetooth';
      case DeviceConnectivity.wifi:
        return 'wifi';
      case DeviceConnectivity.both:
        return 'wifi_bluetooth';
    }
  }

  // Check if supports Bluetooth
  bool get supportsBluetooth =>
      connectivity == DeviceConnectivity.bluetooth ||
      connectivity == DeviceConnectivity.both;

  // Check if supports WiFi
  bool get supportsWiFi =>
      connectivity == DeviceConnectivity.wifi ||
      connectivity == DeviceConnectivity.both;

  // Get signal strength color
  String get signalColor {
    if (signalStrength > -50) return 'green';
    if (signalStrength > -60) return 'orange';
    return 'red';
  }

  // Get signal strength description
  String get signalDescription {
    if (signalStrength > -50) return 'Excellent';
    if (signalStrength > -60) return 'Good';
    if (signalStrength > -70) return 'Fair';
    return 'Poor';
  }
}
