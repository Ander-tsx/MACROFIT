import 'package:flutter_test/flutter_test.dart';
import 'package:macrofit_app/core/config/app_config.dart';
import 'package:macrofit_app/core/config/app_environment.dart';

void main() {
  group('AppEnvironment', () {
    test('interpreta develop, test y prod', () {
      expect(AppEnvironment.parse('develop'), AppEnvironment.develop);
      expect(AppEnvironment.parse('test'), AppEnvironment.test);
      expect(AppEnvironment.parse('prod'), AppEnvironment.prod);
    });

    test('un valor desconocido cae en develop', () {
      expect(AppEnvironment.parse('otro'), AppEnvironment.develop);
      expect(AppEnvironment.parse(''), AppEnvironment.develop);
    });
  });

  group('AppConfig', () {
    test('sin --dart-define usa develop contra el backend local', () {
      final config = AppConfig.fromEnvironment();

      expect(config.environment, AppEnvironment.develop);
      expect(config.apiBaseUrl, endsWith(':3000/api/v1'));
      expect(config.apiKey, isEmpty);
      expect(config.isProd, isFalse);
    });

    test('isProd solo es verdadero en producción', () {
      const prod = AppConfig(
        apiBaseUrl: 'https://api.example.com/api/v1',
        environment: AppEnvironment.prod,
      );
      const test = AppConfig(
        apiBaseUrl: 'https://test.example.com/api/v1',
        environment: AppEnvironment.test,
      );

      expect(prod.isProd, isTrue);
      expect(test.isProd, isFalse);
    });
  });
}
