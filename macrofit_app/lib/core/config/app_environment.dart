/// Ambiente de ejecución de la app. Se elige al compilar con
/// `--dart-define-from-file=config/env/<ambiente>.json` (clave `APP_ENV`).
enum AppEnvironment {
  develop,
  test,
  prod;

  static AppEnvironment parse(String value) {
    return AppEnvironment.values.firstWhere(
      (env) => env.name == value,
      orElse: () => AppEnvironment.develop,
    );
  }
}
