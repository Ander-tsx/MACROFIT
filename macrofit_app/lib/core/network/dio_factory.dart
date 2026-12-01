import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../errors/api_exception.dart';
import 'logging_interceptor.dart';

/// Crea un cliente HTTP apuntando a la API. Las respuestas que no son 2xx
/// lanzan `DioException`, que las fuentes de datos traducen con [guardApiCall].
Dio createDio(AppConfig config) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
      headers: {if (config.apiKey.isNotEmpty) 'X-Api-Key': config.apiKey},
    ),
  );
  // Solo en debug: en release no se registra nada de la red.
  if (kDebugMode) dio.interceptors.add(LoggingInterceptor());
  return dio;
}

/// Ejecuta una llamada HTTP y traduce cualquier `DioException` a [ApiException].
/// Todas las fuentes de datos remotas envuelven sus llamadas con esta función.
Future<T> guardApiCall<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (error) {
    throw ApiException.fromDio(error);
  }
}
