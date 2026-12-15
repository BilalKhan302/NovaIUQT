import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../constants/api_paths.dart';
import '../errors/app_failure.dart';
import '../storage/secure_storage_service.dart';
import '../storage/storage_providers.dart';
import '../../shared/models/token_pair_response.dart';

final sessionEventsProvider = Provider<SessionEvents>((ref) {
  final events = SessionEvents();
  ref.onDispose(events.dispose);
  return events;
});

class SessionEvents {
  final _expired = StreamController<void>.broadcast();
  final _replaced = StreamController<void>.broadcast();

  Stream<void> get onExpired => _expired.stream;
  Stream<void> get onReplaced => _replaced.stream;

  void notifyExpired() {
    if (!_expired.isClosed) _expired.add(null);
  }

  void notifyReplaced() {
    if (!_replaced.isClosed) _replaced.add(null);
  }

  void dispose() {
    _expired.close();
    _replaced.close();
  }
}

final tokenRefresherProvider = Provider<TokenRefresher>((ref) {
  return TokenRefresher(
    store: ref.watch(secureStorageProvider),
    events: ref.watch(sessionEventsProvider),
  );
});

class TokenRefresher {
  TokenRefresher({
    required SecureStorageService store,
    required SessionEvents events,
  }) : _store = store,
       _events = events,
       _dio = Dio(
         BaseOptions(
           baseUrl: AppConfig.apiBaseUrl,
           connectTimeout: AppConfig.connectTimeout,
           receiveTimeout: AppConfig.receiveTimeout,
           headers: const {'Content-Type': 'application/json'},
         ),
       );

  final SecureStorageService _store;
  final SessionEvents _events;
  final Dio _dio;
  Future<bool>? _ongoing;

  Future<bool> refresh() {
    final existing = _ongoing;
    if (existing != null) return existing;
    final future = _refresh();
    _ongoing = future;
    return future.whenComplete(() {
      if (identical(_ongoing, future)) _ongoing = null;
    });
  }

  Future<bool> _refresh() async {
    final refreshToken = await _store.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await _store.clearSession();
      _events.notifyExpired();
      return false;
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiPaths.refresh,
        data: {'refresh_token': refreshToken},
      );
      final data = response.data;
      if (data == null) return false;
      final pair = TokenPairResponse.fromJson(data);
      await _store.saveSession(
        accessToken: pair.accessToken,
        refreshToken: pair.refreshToken,
        accessTokenExpiresAt: pair.accessTokenExpiresAt,
        refreshTokenExpiresAt: pair.refreshTokenExpiresAt,
        sessionId: pair.sessionId,
      );
      return true;
    } on DioException catch (error) {
      final failure = AppFailure.fromDio(error);
      if (isSessionReplacement(failure)) {
        await _store.clearSession();
        _events.notifyReplaced();
        return false;
      }
      if (failure.code == FailureCode.unauthorized ||
          failure.code == FailureCode.forbidden ||
          failure.code == FailureCode.notFound) {
        await _store.clearSession();
        _events.notifyExpired();
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      sendTimeout: AppConfig.sendTimeout,
      headers: const {'Content-Type': 'application/json'},
      responseType: ResponseType.json,
    ),
  );
  dio.interceptors.add(
    AuthInterceptor(
      dio: dio,
      store: ref.watch(secureStorageProvider),
      refresher: ref.watch(tokenRefresherProvider),
      events: ref.watch(sessionEventsProvider),
    ),
  );
  if (kDebugMode) {
    dio.interceptors.add(AppLogInterceptor());
  }
  ref.onDispose(dio.close);
  return dio;
});

abstract final class AccessTokenCache {
  static String? value;
}

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required Dio dio,
    required SecureStorageService store,
    required TokenRefresher refresher,
    required SessionEvents events,
  }) : _dio = dio,
       _store = store,
       _refresher = refresher,
       _events = events;

  final Dio _dio;
  final SecureStorageService _store;
  final TokenRefresher _refresher;
  final SessionEvents _events;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!ApiPaths.skipsAccessToken(options.path)) {
      final token = await _store.readAccessToken();
      AccessTokenCache.value = token;
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final status = err.response?.statusCode;
    final alreadyRetried = err.requestOptions.extra['retried'] == true;
    final failure = AppFailure.fromDio(err);
    if (isSessionReplacement(failure)) {
      await _store.clearSession();
      _events.notifyReplaced();
      handler.next(err);
      return;
    }
    final canRefresh =
        status == 401 &&
        !alreadyRetried &&
        err.requestOptions.data is! FormData &&
        !ApiPaths.skipsAccessToken(err.requestOptions.path) &&
        isAccessTokenRejection(failure);

    if (!canRefresh) {
      handler.next(err);
      return;
    }

    final refreshed = await _refresher.refresh();
    if (!refreshed) {
      handler.next(err);
      return;
    }

    final token = await _store.readAccessToken();
    final request = err.requestOptions;
    request.extra['retried'] = true;
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    try {
      final response = await _dio.fetch<dynamic>(request);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}

final _sharedRequests = <String, Future<Object?>>{};

/// Two screens asking for the same page at the same moment share one request.
Future<T> shareInFlight<T>(String key, Future<T> Function() run) {
  final current = _sharedRequests[key];
  if (current != null) return current as Future<T>;
  final task = run();
  _sharedRequests[key] = task;
  return task.whenComplete(() {
    if (identical(_sharedRequests[key], task)) _sharedRequests.remove(key);
  });
}

class AppLogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final query = options.uri.query;
    final path = query.isEmpty
        ? options.uri.path
        : '${options.uri.path}?$query';
    debugPrint('→ ${options.method} $path');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final answered = response.requestOptions.uri;
    final answeredPath = answered.query.isEmpty
        ? answered.path
        : '${answered.path}?${answered.query}';
    debugPrint('← ${response.statusCode} $answeredPath');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint(
      '× ${err.response?.statusCode ?? err.type.name} ${err.requestOptions.uri.path}',
    );
    handler.next(err);
  }
}

Future<T> guardApi<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on DioException catch (error) {
    throw AppFailure.fromDio(error);
  } on FormatException {
    throw const AppFailure(code: FailureCode.unknown);
  }
}
