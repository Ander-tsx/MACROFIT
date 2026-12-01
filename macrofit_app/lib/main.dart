import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/dependencies.dart';
import 'core/config/app_config.dart';
import 'core/logging/app_logger.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Fuera de debug se silencia debugPrint: nada de la app llega a logcat/consola.
  if (!kDebugMode) debugPrint = (String? message, {int? wrapWidth}) {};

  final config = AppConfig.fromEnvironment();
  AppLogger.info('Ambiente: ${config.environment.name} · ${config.apiBaseUrl}');
  final dependencies = AppDependencies.create(config);
  // Mientras tanto el router muestra la carga inicial.
  unawaited(() async {
    // HU-06: primero la foto que se perdió si Android cerró la app con la
    // cámara abierta, para que el router ya la vea al decidir la pantalla.
    await dependencies.mealPhotoRepository.recoverLostPhoto();
    // Lee la sesión guardada.
    await dependencies.authRepository.restoreSession();
  }());

  runApp(MacroFitApp(dependencies: dependencies));
}
