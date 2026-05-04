/// Formatting utilities for data presentation
///
/// This class provides utility methods for formatting various data types
/// for display in the user interface.

import '../constants/app_constants.dart';

class FormatUtils {
  /// Formats temperature with unit
  static String formatTemperature(double temperature, {int decimals = 1}) {
    if (temperature == AppConstants.defaultTemperature) {
      return 'N/A';
    }
    return '${temperature.toStringAsFixed(decimals)}°C';
  }

  /// Formats humidity with unit
  static String formatHumidity(double humidity, {int decimals = 1}) {
    if (humidity == AppConstants.defaultHumidity) {
      return 'N/A';
    }
    return '${humidity.toStringAsFixed(decimals)}%';
  }

  /// Formats uptime duration
  static String formatUptime(int uptimeMillis) {
    if (uptimeMillis <= 0) return 'N/A';

    final duration = Duration(milliseconds: uptimeMillis);
    final days = duration.inDays;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;

    if (days > 0) {
      return '${days}d ${hours}h ${minutes}m';
    } else if (hours > 0) {
      return '${hours}h ${minutes}m ${seconds}s';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    } else {
      return '${seconds}s';
    }
  }

  /// Formats memory size with appropriate unit
  static String formatMemorySize(int bytes) {
    if (bytes <= 0) return 'N/A';

    const units = ['B', 'KB', 'MB', 'GB'];
    double size = bytes.toDouble();
    int unitIndex = 0;

    while (size >= 1024 && unitIndex < units.length - 1) {
      size /= 1024;
      unitIndex++;
    }

    return '${size.toStringAsFixed(size >= 100 ? 0 : 1)} ${units[unitIndex]}';
  }

  /// Formats WiFi signal strength description
  static String formatWiFiSignalStrength(int rssi) {
    if (rssi >= AppConstants.excellentSignalThreshold) {
      return 'Excellent';
    } else if (rssi >= AppConstants.goodSignalThreshold) {
      return 'Good';
    } else if (rssi >= AppConstants.fairSignalThreshold) {
      return 'Fair';
    } else if (rssi >= AppConstants.weakSignalThreshold) {
      return 'Weak';
    } else {
      return 'Very Weak';
    }
  }

  /// Formats date and time from timestamp
  static String formatDateTime(int timestampMillis) {
    if (timestampMillis <= 0) return 'N/A';

    final dateTime = DateTime.fromMillisecondsSinceEpoch(timestampMillis);
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hr ago';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }

  /// Formats time from timestamp (HH:MM:SS format)
  static String formatTime(int timestampMillis) {
    if (timestampMillis <= 0) return 'N/A';

    final dateTime = DateTime.fromMillisecondsSinceEpoch(timestampMillis);
    return '${dateTime.hour.toString().padLeft(2, '0')}:'
        '${dateTime.minute.toString().padLeft(2, '0')}:'
        '${dateTime.second.toString().padLeft(2, '0')}';
  }

  /// Formats percentage value
  static String formatPercentage(double value, {int decimals = 1}) {
    return '${value.toStringAsFixed(decimals)}%';
  }

  /// Formats device state as human readable text
  static String formatDeviceState(bool isOn) {
    return isOn ? 'ON' : 'OFF';
  }

  /// Formats connection status
  static String formatConnectionStatus(bool isConnected, String ipAddress) {
    if (isConnected && ipAddress.isNotEmpty) {
      return 'Connected to $ipAddress';
    } else if (isConnected) {
      return 'Connected';
    } else {
      return 'Disconnected';
    }
  }

  /// Capitalizes first letter of each word
  static String capitalize(String text) {
    if (text.isEmpty) return text;

    return text
        .split(' ')
        .map((word) => word.isEmpty
            ? word
            : word[0].toUpperCase() + word.substring(1).toLowerCase())
        .join(' ');
  }

  /// Truncates text to specified length with ellipsis
  static String truncate(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength - 3)}...';
  }

  /// Formats error message for display
  static String formatErrorMessage(String error) {
    // Remove common technical prefixes
    error = error
        .replaceAll('Exception: ', '')
        .replaceAll('Error: ', '')
        .replaceAll('SocketException: ', '');

    // Capitalize first letter
    if (error.isNotEmpty) {
      error = error[0].toUpperCase() + error.substring(1);
    }

    return error.isEmpty ? AppConstants.errorUnknown : error;
  }

  /// Gets temperature status based on thresholds
  static String getTemperatureStatus(double temperature) {
    if (temperature > AppConstants.highTemperatureThreshold) {
      return 'High';
    } else if (temperature < AppConstants.lowTemperatureThreshold) {
      return 'Low';
    } else {
      return 'Normal';
    }
  }

  /// Gets humidity status based on thresholds
  static String getHumidityStatus(double humidity) {
    if (humidity > AppConstants.highHumidityThreshold) {
      return 'High';
    } else if (humidity < AppConstants.lowHumidityThreshold) {
      return 'Low';
    } else {
      return 'Normal';
    }
  }
}
