import 'package:flutter_test/flutter_test.dart';
import 'package:macrofit_app/core/config/app_config.dart';
import 'package:macrofit_app/core/network/dio_factory.dart';
import 'package:macrofit_app/core/network/logging_interceptor.dart';

void main() {
  test('envía X-Api-Key solo cuando el ambiente define una llave', () {
    final withKey = createDio(
      const AppConfig(apiBaseUrl: 'https://api.example.com', apiKey: 'k-123'),
    );
    final withoutKey = createDio(
      const AppConfig(apiBaseUrl: 'https://api.example.com'),
    );

    expect(withKey.options.headers['X-Api-Key'], 'k-123');
    expect(withoutKey.options.headers.containsKey('X-Api-Key'), isFalse);
  });

  test('en debug registra las peticiones con LoggingInterceptor', () {
    final dio = createDio(
      const AppConfig(apiBaseUrl: 'https://api.example.com'),
    );

    expect(dio.interceptors.whereType<LoggingInterceptor>(), isNotEmpty);
  });
}
