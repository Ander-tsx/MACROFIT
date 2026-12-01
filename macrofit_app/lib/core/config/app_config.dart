import 'package:flutter/foundation.dart';

import 'app_environment.dart';

/// Configuración de la app que depende del ambiente.
///
/// Los valores se inyectan al compilar con un archivo por ambiente:
/// `flutter run --flavor develop --dart-define-from-file=config/env/develop.json`
/// (ver `docs/firma_y_empaquetado.md`). Los archivos reales están fuera de git;
/// `config/env/*.example.json` son las plantillas.
///
/// Sin `--dart-define` (p. ej. `flutter test` o `flutter run` a secas) se usa el
/// ambiente `develop` con el backend local: `10.0.2.2` en el emulador de
/// Android (es el `localhost` de la computadora) y `localhost` en lo demás.
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    this.environment = AppEnvironment.develop,
    this.apiKey = '',
  });

  factory AppConfig.fromEnvironment() {
    const env = String.fromEnvironment('APP_ENV', defaultValue: 'develop');
    const fromDefine = String.fromEnvironment('API_BASE_URL');
    const apiKey = String.fromEnvironment('API_KEY');
    final environment = AppEnvironment.parse(env);

    if (fromDefine.isNotEmpty) {
      return AppConfig(
        apiBaseUrl: fromDefine,
        environment: environment,
        apiKey: apiKey,
      );
    }

    final isAndroid =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final host = isAndroid ? '10.0.2.2' : 'localhost';
    return AppConfig(
      apiBaseUrl: 'http://$host:3000/api/v1',
      environment: environment,
      apiKey: apiKey,
    );
  }

  /// URL base de la API, incluido el prefijo `/api/v1`.
  final String apiBaseUrl;

  /// Ambiente en el que corre esta compilación.
  final AppEnvironment environment;

  /// Llave de la API propia del ambiente. Vacía si el backend no la exige.
  /// Nunca se registra en logs.
  final String apiKey;

  bool get isProd => environment == AppEnvironment.prod;
}
