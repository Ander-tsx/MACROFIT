import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Logger de la app. Solo escribe en modo debug.
///
/// En `profile` y `release` `kDebugMode` es una constante `false`: el compilador
/// elimina el cuerpo y los textos de los mensajes no quedan en el binario, así
/// que no se pueden extraer con ingeniería inversa. Nunca registres tokens,
/// contraseñas ni datos personales; usa [redact] para cabeceras.
class AppLogger {
  const AppLogger._();

  static void debug(String message, {String name = 'MacroFit'}) {
    if (!kDebugMode) return;
    developer.log(message, name: name, level: 500);
  }

  static void info(String message, {String name = 'MacroFit'}) {
    if (!kDebugMode) return;
    developer.log(message, name: name, level: 800);
  }

  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String name = 'MacroFit',
  }) {
    if (!kDebugMode) return;
    developer.log(
      message,
      name: name,
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Oculta valores sensibles (`Authorization`, `Cookie`, `X-Api-Key`...).
  static String redact(String key, Object? value) {
    const sensitive = {'authorization', 'cookie', 'set-cookie', 'x-api-key'};
    return sensitive.contains(key.toLowerCase()) ? '***' : '$value';
  }
}
