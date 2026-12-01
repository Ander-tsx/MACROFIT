import 'package:dio/dio.dart';

import '../logging/app_logger.dart';

/// Registra peticiones y respuestas HTTP con [AppLogger] (solo en debug).
/// Cabeceras sensibles ocultas; no registra cuerpos para no filtrar datos
/// personales ni credenciales.
class LoggingInterceptor extends Interceptor {
  static const _name = 'HTTP';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    AppLogger.debug(
      '→ ${options.method} ${options.uri} ${_headers(options.headers)}',
      name: _name,
    );
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    AppLogger.debug(
      '← ${response.statusCode} ${response.requestOptions.method} ${response.requestOptions.uri}',
      name: _name,
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    AppLogger.error(
      '✗ ${err.response?.statusCode ?? err.type.name} ${err.requestOptions.method} ${err.requestOptions.uri}',
      name: _name,
    );
    handler.next(err);
  }

  String _headers(Map<String, dynamic> headers) => headers.entries
      .map((e) => '${e.key}: ${AppLogger.redact(e.key, e.value)}')
      .join(', ');
}
