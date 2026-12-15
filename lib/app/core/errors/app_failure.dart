import 'package:dio/dio.dart';

import '../utils/json_parse.dart';

enum FailureCode {
  network,
  timeout,
  cancelled,
  unauthorized,
  forbidden,
  notFound,
  validation,
  conflict,
  payloadTooLarge,
  unsupportedMedia,
  server,
  unknown,
}

class AppFailure implements Exception {
  const AppFailure({
    required this.code,
    this.statusCode,
    this.serverMessage,
    this.requestId,
    this.relationshipStatus,
  });

  final FailureCode code;
  final int? statusCode;
  final String? serverMessage;
  final String? requestId;
  final String? relationshipStatus;

  bool get isIncomingFriendRequest =>
      code == FailureCode.conflict &&
      requestId != null &&
      relationshipStatus == 'request_received';

  factory AppFailure.fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const AppFailure(code: FailureCode.timeout);
      case DioExceptionType.connectionError:
        return const AppFailure(code: FailureCode.network);
      case DioExceptionType.cancel:
        return const AppFailure(code: FailureCode.cancelled);
      case DioExceptionType.badResponse:
        return AppFailure.fromResponse(
          error.response?.statusCode,
          error.response?.data,
        );
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        final message = error.message?.toLowerCase() ?? '';
        if (message.contains('socket') || message.contains('network')) {
          return const AppFailure(code: FailureCode.network);
        }
        return const AppFailure(code: FailureCode.unknown);
    }
  }

  factory AppFailure.fromResponse(int? status, Object? data) {
    final body = jsonMap(data);
    final message = jsonString(body?['error']);
    return AppFailure(
      code: _codeForStatus(status),
      statusCode: status,
      serverMessage: message,
      requestId: jsonString(body?['request_id']),
      relationshipStatus: jsonString(body?['status']),
    );
  }

  static FailureCode _codeForStatus(int? status) {
    return switch (status) {
      400 => FailureCode.validation,
      401 => FailureCode.unauthorized,
      403 => FailureCode.forbidden,
      404 => FailureCode.notFound,
      409 => FailureCode.conflict,
      413 => FailureCode.payloadTooLarge,
      415 => FailureCode.unsupportedMedia,
      503 => FailureCode.server,
      _ when status != null && status >= 500 => FailureCode.server,
      _ => FailureCode.unknown,
    };
  }

  @override
  String toString() => 'AppFailure($code, $statusCode)';
}

const tokenRejectionMessages = <String>{
  'missing authorization header',
  'invalid authorization header',
  'invalid or expired access token',
};

bool isAccessTokenRejection(AppFailure failure) {
  if (failure.code != FailureCode.unauthorized) return false;
  if (isSessionReplacement(failure)) return false;
  final message = failure.serverMessage?.trim().toLowerCase();
  if (message == null || message.isEmpty) return true;
  return tokenRejectionMessages.contains(message);
}

bool isSessionReplacement(AppFailure failure) {
  final message = failure.serverMessage?.trim().toLowerCase() ?? '';
  return message.contains('session replaced') || message.contains('session revoked');
}
