/// Storage service for persistent data management
///
/// This service handles all data persistence using SharedPreferences,
/// including connection history, user preferences, and device settings.

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../models/connection_history_entry.dart';

class StorageService {
  static StorageService? _instance;
  static SharedPreferences? _prefs;

  StorageService._();

  /// Singleton instance getter
  static StorageService get instance {
    _instance ??= StorageService._();
    return _instance!;
  }

  /// Initialize the storage service
  static Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Ensure preferences are initialized
  static Future<SharedPreferences> get _preferences async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // ===== ESP32 Connection Management =====

  /// Save ESP32 IP address
  Future<void> saveEsp32Ip(String ipAddress) async {
    final prefs = await _preferences;
    await prefs.setString(AppConstants.keyEsp32Ip, ipAddress);
  }

  /// Get saved ESP32 IP address
  Future<String?> getEsp32Ip() async {
    final prefs = await _preferences;
    return prefs.getString(AppConstants.keyEsp32Ip);
  }

  /// Save auto-connect preference
  Future<void> setAutoConnect(bool autoConnect) async {
    final prefs = await _preferences;
    await prefs.setBool(AppConstants.keyAutoConnect, autoConnect);
  }

  /// Get auto-connect preference
  Future<bool> getAutoConnect() async {
    final prefs = await _preferences;
    return prefs.getBool(AppConstants.keyAutoConnect) ?? false;
  }

  /// Save last connected device name
  Future<void> saveLastDeviceName(String deviceName) async {
    final prefs = await _preferences;
    await prefs.setString(AppConstants.keyLastDeviceName, deviceName);
  }

  /// Get last connected device name
  Future<String?> getLastDeviceName() async {
    final prefs = await _preferences;
    return prefs.getString(AppConstants.keyLastDeviceName);
  }

  // ===== Connection History Management =====

  /// Add connection to history
  Future<void> addConnectionHistory(ConnectionHistoryEntry entry) async {
    final history = await getConnectionHistory();

    // Remove existing entry with same IP
    history.removeWhere((item) => item.ipAddress == entry.ipAddress);

    // Add new entry at the beginning
    history.insert(0, entry);

    // Keep only last 10 entries
    if (history.length > 10) {
      history.removeRange(10, history.length);
    }

    await _saveConnectionHistory(history);
  }

  /// Get connection history
  Future<List<ConnectionHistoryEntry>> getConnectionHistory() async {
    final prefs = await _preferences;
    final historyJson = prefs.getString(AppConstants.keyConnectionHistory);

    if (historyJson == null) return [];

    try {
      final List<dynamic> historyList = json.decode(historyJson);
      return historyList
          .map((item) => ConnectionHistoryEntry.fromJson(item))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Save connection history
  Future<void> _saveConnectionHistory(
      List<ConnectionHistoryEntry> history) async {
    final prefs = await _preferences;
    final historyJson =
        json.encode(history.map((entry) => entry.toJson()).toList());
    await prefs.setString(AppConstants.keyConnectionHistory, historyJson);
  }

  /// Clear connection history
  Future<void> clearConnectionHistory() async {
    final prefs = await _preferences;
    await prefs.remove(AppConstants.keyConnectionHistory);
  }

  // ===== Theme Management =====

  /// Save theme mode
  Future<void> setThemeMode(String themeMode) async {
    final prefs = await _preferences;
    await prefs.setString(AppConstants.keyThemeMode, themeMode);
  }

  /// Get theme mode
  Future<String> getThemeMode() async {
    final prefs = await _preferences;
    return prefs.getString(AppConstants.keyThemeMode) ?? 'system';
  }

  /// Save theme mode (Flutter ThemeMode enum support)
  Future<bool> saveThemeMode(ThemeMode themeMode) async {
    String themeModeString;
    switch (themeMode) {
      case ThemeMode.light:
        themeModeString = 'light';
        break;
      case ThemeMode.dark:
        themeModeString = 'dark';
        break;
      case ThemeMode.system:
        themeModeString = 'system';
        break;
    }
    await setThemeMode(themeModeString);
    return true;
  }

  /// Get theme mode (Flutter ThemeMode enum support)
  Future<ThemeMode?> getThemeModeEnum() async {
    final themeModeString = await getThemeMode();

    switch (themeModeString) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return null;
    }
  }

  // ===== General Data Management =====

  /// Save string value
  Future<void> setString(String key, String value) async {
    final prefs = await _preferences;
    await prefs.setString(key, value);
  }

  /// Get string value
  Future<String?> getString(String key) async {
    final prefs = await _preferences;
    return prefs.getString(key);
  }

  /// Save boolean value
  Future<void> setBool(String key, bool value) async {
    final prefs = await _preferences;
    await prefs.setBool(key, value);
  }

  /// Get boolean value
  Future<bool> getBool(String key, {bool defaultValue = false}) async {
    final prefs = await _preferences;
    return prefs.getBool(key) ?? defaultValue;
  }

  /// Save integer value
  Future<void> setInt(String key, int value) async {
    final prefs = await _preferences;
    await prefs.setInt(key, value);
  }

  /// Get integer value
  Future<int> getInt(String key, {int defaultValue = 0}) async {
    final prefs = await _preferences;
    return prefs.getInt(key) ?? defaultValue;
  }

  /// Save double value
  Future<void> setDouble(String key, double value) async {
    final prefs = await _preferences;
    await prefs.setDouble(key, value);
  }

  /// Get double value
  Future<double> getDouble(String key, {double defaultValue = 0.0}) async {
    final prefs = await _preferences;
    return prefs.getDouble(key) ?? defaultValue;
  }

  /// Remove specific key
  Future<void> remove(String key) async {
    final prefs = await _preferences;
    await prefs.remove(key);
  }

  /// Clear all stored data
  Future<void> clearAll() async {
    final prefs = await _preferences;
    await prefs.clear();
  }

  /// Check if key exists
  Future<bool> containsKey(String key) async {
    final prefs = await _preferences;
    return prefs.containsKey(key);
  }

  /// Get all stored keys
  Future<Set<String>> getAllKeys() async {
    final prefs = await _preferences;
    return prefs.getKeys();
  }

  /// Generic save preference method (for different data types)
  Future<void> savePreference(String key, dynamic value) async {
    if (value is String) {
      await setString(key, value);
    } else if (value is bool) {
      await setBool(key, value);
    } else if (value is int) {
      await setInt(key, value);
    } else if (value is double) {
      await setDouble(key, value);
    } else {
      // Convert to string for unsupported types
      await setString(key, value.toString());
    }
  }
}
