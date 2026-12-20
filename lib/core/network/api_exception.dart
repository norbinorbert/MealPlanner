import 'package:dio/dio.dart';

/// A failed request to the backend.
///
/// Carries a [message] that can be shown to the user, so the layers above the
/// API services never have to interpret HTTP or Dio details.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  /// Translates a low-level [DioException] into an application error.
  factory ApiException.fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.connectionError:
        return const ApiException(
          'Could not reach the server. Check your connection and try again.',
        );
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          'The server took too long to respond. Please try again.',
        );
      case DioExceptionType.badResponse:
        return ApiException(
          _serverMessage(error.response?.data) ??
              'The server reported a problem. Please try again later.',
          statusCode: error.response?.statusCode,
        );
      case DioExceptionType.cancel:
        return const ApiException('The request was cancelled.');
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return const ApiException(
          'Something went wrong while contacting the server.',
        );
    }
  }

  /// Explanation of the failure, suitable for display.
  final String message;

  /// HTTP status of the response, when the server answered at all.
  final int? statusCode;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// The message of the backend's `{"error": {"message": ...}}` body, if any.
String? _serverMessage(Object? body) {
  if (body is Map && body['error'] is Map) {
    final message = (body['error'] as Map)['message'];
    if (message is String && message.trim().isNotEmpty) {
      return message.trim();
    }
  }
  return null;
}

/// The text to show for [error]: its own message when it is an
/// [ApiException] or a [FormatException], otherwise [fallback].
String describeError(Object error, {required String fallback}) {
  return switch (error) {
    ApiException(:final message) => message,
    FormatException(:final message) => message,
    _ => fallback,
  };
}
