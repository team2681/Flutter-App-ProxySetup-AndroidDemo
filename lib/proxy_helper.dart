import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProxyHelper {
  static String _proxyAddress = "192.168.1.1:8888"; // default
  static bool _proxyEnabled = false;

  static bool get proxyEnabled => !kReleaseMode && _proxyEnabled;

  static String get proxyAddress => _proxyAddress;

  /// Initialize from SharedPreferences
  static Future<void> init() async {
    if (kReleaseMode) return;
    final prefs = await SharedPreferences.getInstance();
    _proxyAddress = prefs.getString("proxy_address") ?? _proxyAddress;
    _proxyEnabled = prefs.getBool("proxy_enabled") ?? false;
  }

  /// Update proxy address
  static Future<void> setProxyAddress(String address) async {
    if (!kReleaseMode) {
      _proxyAddress = address;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString("proxy_address", _proxyAddress);
      if (kDebugMode) {
        print("Proxy address set to $_proxyAddress");
      }
    }
  }

  /// Toggle proxy on/off
  static Future<void> toggleProxy(bool enable) async {
    if (!kReleaseMode) {
      _proxyEnabled = enable;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool("proxy_enabled", _proxyEnabled);
      if (kDebugMode) {
        print("Proxy is now ${_proxyEnabled ? "ENABLED" : "DISABLED"}");
      }
    }
  }

  /// Create Dio instance
  static Dio createDio() {
    final dio = Dio();
    if (proxyEnabled) {
      final ioAdapter = IOHttpClientAdapter(
        createHttpClient: () {
          final client = HttpClient();
          client.findProxy = (uri) => "PROXY $_proxyAddress";
          client.badCertificateCallback = (X509Certificate cert, String host, int port) => true;
          return client;
        },
      );
      dio.httpClientAdapter = ioAdapter;
    }
    return dio;
  }

  /// Create HttpClient instance
  static HttpClient createHttpClient() {
    final client = HttpClient();
    if (proxyEnabled) {
      client.findProxy = (uri) => "PROXY $_proxyAddress";
      client.badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
    }
    return client;
  }
}
