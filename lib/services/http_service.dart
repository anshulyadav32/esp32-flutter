/// HTTP service for ESP32 API communication
/// 
/// This service handles all HTTP requests to the ESP32 device,
/// including error handling, retries, and response parsing.

import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/app_constants.dart';
import '../utils/network_utils.dart';
import '../models/device_status.dart';

class HttpService {
  late String _baseUrl;
  final http.Client _client;
  
  HttpService() : _client = http.Client();
  
  /// Set the base URL for HTTP requests
  void setBaseUrl(String baseUrl) {
    _baseUrl = NetworkUtils.formatBaseUrl(baseUrl);
  }
  
  /// Get current base URL
  String get baseUrl => _baseUrl;
  
  /// Dispose HTTP client
  void dispose() {
    _client.close();
  }
  
  // ===== Device Status Operations =====
  
  /// Get complete device status
  Future<DeviceStatus> getDeviceStatus() async {
    final response = await _makeRequest('GET', '/status');
    return DeviceStatus.fromJson(response);
  }
  
  /// Get sensor data only
  Future<Map<String, dynamic>> getSensorData() async {
    return await _makeRequest('GET', '/sensors');
  }
  
  // ===== Device Control Operations =====
  
  /// Control LED state
  Future<bool> controlLED(bool turnOn) async {
    final params = {'state': turnOn ? 'on' : 'off'};
    final response = await _makeRequest('POST', '/led', body: params);
    return response['success'] == true;
  }
  
  /// Control relay state
  Future<bool> controlRelay(bool turnOn) async {
    final params = {'state': turnOn ? 'on' : 'off'};
    final response = await _makeRequest('POST', '/relay', body: params);
    return response['success'] == true;
  }
  
  // ===== Connection Testing =====
  
  /// Test connection to ESP32 device
  Future<bool> testConnection() async {
    try {
      await _makeRequest('GET', '/status');
      return true;
    } catch (_) {
      return false;
    }
  }
  
  /// Get basic device info for connection validation
  Future<Map<String, dynamic>> getDeviceInfo() async {
    return await _makeRequest('GET', '/');
  }
  
  // ===== Private Helper Methods =====
  
  /// Make HTTP request with error handling and retries
  Future<Map<String, dynamic>> _makeRequest(
    String method, 
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    int retryCount = 0,
  }) async {
    final url = Uri.parse('$_baseUrl$endpoint');
    final requestHeaders = {
      'Content-Type': 'application/x-www-form-urlencoded',
      'Accept': 'application/json',
      ...?headers,
    };
    
    try {
      http.Response response;
      
      switch (method.toUpperCase()) {
        case 'GET':
          response = await _client.get(url, headers: requestHeaders)
              .timeout(Duration(milliseconds: AppConstants.httpTimeout));
          break;
          
        case 'POST':
          final requestBody = body != null ? _encodeFormBody(body) : '';
          response = await _client.post(url, headers: requestHeaders, body: requestBody)
              .timeout(Duration(milliseconds: AppConstants.httpTimeout));
          break;
          
        default:
          throw HttpException('Unsupported HTTP method: $method');
      }
      
      return _handleResponse(response);
      
    } catch (e) {
      // Handle retries for certain errors
      if (retryCount < AppConstants.maxRetryAttempts && _shouldRetry(e)) {
        await Future.delayed(Duration(milliseconds: AppConstants.connectionRetryDelay));
        return _makeRequest(method, endpoint, 
            body: body, headers: headers, retryCount: retryCount + 1);
      }
      
      throw _createHttpException(e);
    }
  }
  
  /// Handle HTTP response
  Map<String, dynamic> _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return json.decode(response.body) as Map<String, dynamic>;
      } catch (_) {
        // If JSON parsing fails, return a basic success response
        return {'success': true, 'data': response.body};
      }
    } else {
      throw HttpException(
        'HTTP ${response.statusCode}: ${NetworkUtils.getHttpStatusDescription(response.statusCode)}',
        statusCode: response.statusCode,
      );
    }
  }
  
  /// Encode form body for POST requests
  String _encodeFormBody(Map<String, dynamic> body) {
    return body.entries
        .map((entry) => '${Uri.encodeComponent(entry.key)}=${Uri.encodeComponent(entry.value.toString())}')
        .join('&');
  }
  
  /// Determine if error should trigger a retry
  bool _shouldRetry(dynamic error) {
    if (error is TimeoutException) return true;
    if (error is HttpException && error.statusCode != null) {
      // Retry on server errors (5xx) but not client errors (4xx)
      return error.statusCode! >= 500;
    }
    return false;
  }
  
  /// Create appropriate exception from error
  Exception _createHttpException(dynamic error) {
    if (error is TimeoutException) {
      return HttpException(AppConstants.errorConnectionTimeout);
    } else if (error is HttpException) {
      return error;
    } else {
      return HttpException(AppConstants.errorUnknown);
    }
  }
}

/// Custom HTTP exception with additional context
class HttpException implements Exception {
  final String message;
  final int? statusCode;
  final String? endpoint;
  
  const HttpException(this.message, {this.statusCode, this.endpoint});
  
  @override
  String toString() => 'HttpException: $message';
}