/// Network utilities for ESP32 communication
///
/// This class provides utility methods for network operations,
/// URL formatting, and connectivity checks.

import 'dart:io';
import '../constants/app_constants.dart';

class NetworkUtils {
  /// Formats IP address to include http:// protocol
  static String formatBaseUrl(String ipAddress) {
    // Remove any existing protocol
    ipAddress = ipAddress.replaceAll('http://', '').replaceAll('https://', '');

    // Remove trailing slashes
    ipAddress = ipAddress.replaceAll(RegExp(r'/+$'), '');

    // Add http protocol
    return 'http://$ipAddress';
  }

  /// Formats WebSocket URL from HTTP URL
  static String formatWebSocketUrl(String httpUrl,
      {int port = AppConstants.defaultWebSocketPort}) {
    final wsUrl = httpUrl
        .replaceFirst('http://', 'ws://')
        .replaceFirst('https://', 'wss://');

    return '$wsUrl:$port';
  }

  /// Validates IP address format
  static bool isValidIpAddress(String ipAddress) {
    if (ipAddress.isEmpty) return false;

    // Remove protocol if present
    ipAddress = ipAddress.replaceAll('http://', '').replaceAll('https://', '');

    // Split by dots
    final parts = ipAddress.split('.');

    if (parts.length != AppConstants.ipAddressLength) return false;

    // Validate each octet
    for (final part in parts) {
      final octet = int.tryParse(part);
      if (octet == null ||
          octet < AppConstants.minIpOctet ||
          octet > AppConstants.maxIpOctet) {
        return false;
      }
    }

    return true;
  }

  /// Extracts IP address from URL
  static String extractIpAddress(String url) {
    return url
        .replaceAll('http://', '')
        .replaceAll('https://', '')
        .replaceAll('ws://', '')
        .replaceAll('wss://', '')
        .split(':')[0]; // Remove port if present
  }

  /// Checks if device has internet connectivity
  static Future<bool> hasInternetConnection() async {
    try {
      final result = await InternetAddress.lookup('google.com');
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Checks if device can reach local network
  static Future<bool> canReachLocalNetwork() async {
    try {
      // Try to reach common router gateway addresses
      final commonGateways = ['192.168.1.1', '192.168.0.1', '10.0.0.1'];

      for (final gateway in commonGateways) {
        try {
          final socket = await Socket.connect(gateway, 80,
              timeout: const Duration(seconds: 2));
          socket.destroy();
          return true;
        } catch (_) {
          continue;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Generates common IP addresses in the same subnet
  static List<String> generateSubnetIpAddresses(String baseIp) {
    final suggestions = <String>[];

    if (!isValidIpAddress(baseIp)) return suggestions;

    final parts = baseIp.split('.');
    final subnet = '${parts[0]}.${parts[1]}.${parts[2]}';

    // Generate common IP addresses in the subnet
    for (int i = 100; i <= 110; i++) {
      suggestions.add('$subnet.$i');
    }

    return suggestions;
  }

  /// Gets HTTP status code description
  static String getHttpStatusDescription(int statusCode) {
    switch (statusCode) {
      case 200:
        return 'OK';
      case 400:
        return 'Bad Request';
      case 401:
        return 'Unauthorized';
      case 404:
        return 'Not Found';
      case 500:
        return 'Internal Server Error';
      case 502:
        return 'Bad Gateway';
      case 503:
        return 'Service Unavailable';
      case 504:
        return 'Gateway Timeout';
      default:
        return 'HTTP $statusCode';
    }
  }

  /// Builds query parameters string
  static String buildQueryParams(Map<String, dynamic> params) {
    if (params.isEmpty) return '';

    final queryParts = params.entries
        .map((entry) =>
            '${entry.key}=${Uri.encodeComponent(entry.value.toString())}')
        .toList();

    return '?' + queryParts.join('&');
  }
}
