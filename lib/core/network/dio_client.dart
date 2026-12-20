import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');

/// Base URL of the Meal Planner backend (the `rest_api` folder).
///
/// Set it at build time with `--dart-define=API_BASE_URL=...`. Without it the
/// app expects the backend on the development machine, which the Android
/// emulator reaches through `10.0.2.2` and other platforms through
/// `localhost`.
String get apiBaseUrl {
  if (_configuredBaseUrl.isNotEmpty) {
    return _configuredBaseUrl;
  }
  return defaultTargetPlatform == TargetPlatform.android
      ? 'http://10.0.2.2:3000'
      : 'http://localhost:3000';
}

class DioClient {
  DioClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: apiBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Accept': 'application/json'},
      ),
    );
  }

  late final Dio dio;
}

final dioClientProvider = Provider<DioClient>((ref) => DioClient());
