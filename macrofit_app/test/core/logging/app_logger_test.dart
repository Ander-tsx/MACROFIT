import 'package:flutter_test/flutter_test.dart';
import 'package:macrofit_app/core/logging/app_logger.dart';

void main() {
  group('AppLogger.redact', () {
    test('oculta las cabeceras sensibles sin importar mayúsculas', () {
      expect(AppLogger.redact('Authorization', 'Bearer abc'), '***');
      expect(AppLogger.redact('authorization', 'Bearer abc'), '***');
      expect(AppLogger.redact('Cookie', 'sid=1'), '***');
      expect(AppLogger.redact('Set-Cookie', 'sid=1'), '***');
      expect(AppLogger.redact('X-Api-Key', 'secreto'), '***');
    });

    test('deja intactas las demás cabeceras', () {
      expect(
        AppLogger.redact('Content-Type', 'application/json'),
        'application/json',
      );
    });
  });

  test('los métodos de log no lanzan en debug', () {
    expect(() {
      AppLogger.debug('mensaje');
      AppLogger.info('mensaje');
      AppLogger.error('mensaje', error: Exception('x'));
    }, returnsNormally);
  });
}
