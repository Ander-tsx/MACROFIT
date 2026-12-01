# Guía de firma y empaquetado de MacroFit

**Proyecto:** MacroFit · App móvil (Flutter) · **Plataforma:** Android · **Versión de la app:** 6.7.10

Esta guía describe cómo se versiona, firma, configura por ambiente y empaqueta la app de MacroFit, y cómo generar,
verificar e instalar un release. Los comandos se ejecutan desde la carpeta `macrofit_app/`.

## Índice

1. Versionamiento
2. Keystore y firma SHA-256
3. Ambientes: develop, test y prod
4. Modos de compilación y protección contra ingeniería inversa
5. Comandos de referencia
6. APK vs AAB
7. Resguardo de credenciales
8. Instalación del release
9. Verificación

---

## 1. Versionamiento

La versión de la app vive en una sola línea de `pubspec.yaml`:

```yaml
version: 6.7.10
```

El formato es `MAYOR.MENOR.PARCHE+BUILD`. Flutter lo traduce a cada plataforma:

| Parte | Android | iOS |
|---|---|---|
| `6.7.10` | `versionName` | `CFBundleShortVersionString` |
| `+BUILD` | `versionCode` | `CFBundleVersion` |

El número de build es opcional en el `pubspec.yaml` (`version: 6.7.10+42`) y también puede indicarse al compilar con
`--build-number=42`. Cuando no se indica, el `versionCode` es `1`. Google Play exige que cada paquete subido tenga un
`versionCode` mayor que el anterior.

Los ambientes que no son de producción añaden un sufijo al `versionName` para distinguirlos: `6.7.10-dev` (develop) y
`6.7.10-test` (test).

![Versión definida en pubspec.yaml](img/01_pubspec.jpg)

![Información de la app en Android: versión 6.7.10 y paquete com.macrofit.app](img/phone_appinfo_app_bottom.jpg)

---

## 2. Keystore y firma SHA-256

Android exige que todo APK o AAB esté firmado. La firma identifica al autor de la app: una actualización solo se instala
si está firmada con la misma llave que la versión instalada. La huella SHA-256 del certificado permite comprobar que el
paquete que se descarga es el del equipo y no uno modificado.

### 2.1 Crear el keystore (una sola vez)

```bash
mkdir -p ~/.macrofit/signing && chmod 700 ~/.macrofit/signing
keytool -genkeypair -v \
  -keystore ~/.macrofit/signing/macrofit-upload.jks \
  -alias macrofit-upload \
  -keyalg RSA -keysize 4096 -validity 10000 \
  -dname "CN=MacroFit, OU=Mobile, O=MacroFit"
chmod 600 ~/.macrofit/signing/macrofit-upload.jks
```

`keytool` solicita la contraseña del almacén y la de la llave. Deben ser largas y únicas.

El keystore no forma parte del repositorio: `.gitignore` bloquea `*.jks`, `*.keystore` y `key.properties`. Se guarda en
`~/.macrofit/signing/`, con copia cifrada en el gestor de contraseñas del equipo (ver la sección 7).

### 2.2 Conectar el keystore con Gradle

Se crea `android/key.properties` (ignorado por git) con los datos del keystore:

```properties
storePassword=<contraseña del almacén>
keyPassword=<contraseña de la llave>
keyAlias=macrofit-upload
storeFile=/Users/<usuario>/.macrofit/signing/macrofit-upload.jks
```

`android/app/build.gradle.kts` lee ese archivo y crea el `signingConfig` `release`. En integración continua no existe el
archivo y se usan variables de entorno equivalentes:

| `key.properties` | Variable de entorno (CI) |
|---|---|
| `storeFile` | `MACROFIT_KEYSTORE_PATH` |
| `storePassword` | `MACROFIT_KEYSTORE_PASSWORD` |
| `keyAlias` | `MACROFIT_KEY_ALIAS` |
| `keyPassword` | `MACROFIT_KEY_PASSWORD` |

El build `release` se firma con esta llave. El build `debug` usa la llave de depuración de Android. Si falta la
configuración de firma, el build release falla en lugar de firmar con la llave de debug.

![Configuración de firma en build.gradle.kts: lectura de key.properties o variables de entorno](img/13_gradle_firma.jpg)

### 2.3 Obtener y verificar el SHA-256

Huella del keystore:

```bash
keytool -list -v -keystore ~/.macrofit/signing/macrofit-upload.jks -alias macrofit-upload | grep SHA256
```

Huella del APK ya compilado, que es la comprobación que debe hacer quien lo descargue:

```bash
$ANDROID_HOME/build-tools/<versión>/apksigner verify --print-certs -v app-prod-release.apk
```

Huella de la llave de subida `macrofit-upload`:

```
SHA-256: E3:85:69:B9:25:6B:CF:54:B6:6D:E9:26:03:51:08:87:BF:89:00:AF:30:E9:05:0B:BD:E7:E4:62:A2:2E:C9:BF
```

Esta huella se publica junto a cada descarga. Para verificar la integridad del archivo se publica también su hash:

```bash
shasum -a 256 app-prod-release.apk
```

![Huella SHA-256 del keystore](img/02_keystore_sha256.jpg)

![apksigner: la firma es válida y el SHA-256 del certificado coincide con el del keystore](img/04_apksigner.jpg)

### 2.4 Google Play

Si la app se distribuye por Google Play con Play App Signing, Google vuelve a firmar el paquete con su propia llave. La
huella de esa llave está en Play Console → Integridad de la app → Firma de la app y debe publicarse junto a la huella
de la llave de subida.

---

## 3. Ambientes: develop, test y prod

La app tiene tres ambientes. Cada uno cambia la URL del backend y la llave secreta del proyecto, y se instala como una
app distinta, de modo que pueden convivir en el mismo teléfono.

| Ambiente | `APP_ENV` | Flavor Android | `applicationId` | Nombre de la app | Archivo de configuración |
|---|---|---|---|---|---|
| Desarrollo | `develop` | `develop` | `com.macrofit.app.dev` | MacroFit Dev | `config/env/develop.json` |
| Pruebas | `test` | `qa` | `com.macrofit.app.qa` | MacroFit Test | `config/env/test.json` |
| Producción | `prod` | `prod` | `com.macrofit.app` | MacroFit | `config/env/prod.json` |

Gradle no admite nombres de *product flavor* que empiecen con `test`, por eso el ambiente de pruebas se llama `qa` en
Android. Dentro de la app sigue llamándose `test` (`APP_ENV=test`, `AppEnvironment.test`).

### 3.1 Cómo funciona

- Cada ambiente tiene un archivo JSON con sus valores: `APP_ENV`, `API_BASE_URL` y `API_KEY`.
- El archivo se inyecta al compilar con `--dart-define-from-file`. Los valores quedan fijos en el binario.
- `AppConfig.fromEnvironment()` (`lib/core/config/app_config.dart`) expone esos valores a la app. `createDio` envía
  `API_KEY` en la cabecera `X-Api-Key` solo cuando no está vacía.
- Los flavors de Gradle cambian el `applicationId`, el nombre visible y el sufijo de versión.
- Los archivos reales `config/env/*.json` no se versionan (`.gitignore`). Solo se versionan las plantillas
  `config/env/*.example.json`.
- Sin ningún `--dart-define` (por ejemplo en `flutter test`) la app usa `develop` contra el backend local.

![Flavors develop, qa y prod en build.gradle.kts](img/14_gradle_flavors.jpg)

### 3.2 Preparar los archivos de ambiente

```bash
cd config/env
cp develop.example.json develop.json
cp test.example.json    test.json
cp prod.example.json    prod.json
```

Cada archivo se edita con la URL y la llave reales de su ambiente:

```json
{
  "APP_ENV": "prod",
  "API_BASE_URL": "https://api.macrofit.example/api/v1",
  "API_KEY": "<llave del ambiente>"
}
```

En integración continua el archivo se genera desde un *secret* antes de compilar:

```bash
echo "$PROD_ENV_JSON" > config/env/prod.json
```

![Carpeta config/env con las plantillas y el contenido de prod.example.json](img/05_env.jpg)

### 3.3 Ejecutar y compilar por ambiente

```bash
# Desarrollo (hot reload, logs activos)
flutter run --flavor develop --dart-define-from-file=config/env/develop.json

# Pruebas
flutter run --flavor qa --dart-define-from-file=config/env/test.json

# Producción
flutter run --release --flavor prod --dart-define-from-file=config/env/prod.json
```

Cada flavor genera una app independiente, con su propio nombre, paquete y versión.

![MacroFit (prod)](img/phone_app_prod.jpg)

![MacroFit Test (qa)](img/phone_app_qa.jpg)

![Información de MacroFit Test: 6.7.10-test · com.macrofit.app.qa](img/phone_appinfo_app.qa_bottom.jpg)

Los paquetes generados para cada ambiente se identifican con `aapt`:

```bash
aapt dump badging build/app/outputs/flutter-apk/app-<flavor>-<modo>.apk | grep -E "package:|application-label:"
```

![Paquete, versión y nombre de cada ambiente](img/11_flavors.jpg)

---

## 4. Modos de compilación y protección contra ingeniería inversa

| Modo | Comando | Logs | Ofuscación y minificación | Firma |
|---|---|---|---|---|
| `debug` | `flutter run` | Sí (`AppLogger` y registro HTTP) | No | Llave de debug |
| `profile` | `flutter run --profile` | No | No | Llave de debug |
| `release` | `flutter build apk` o `flutter build appbundle` con `--release` | No | Sí (Dart y R8) | Keystore `release` |

### 4.1 Logs solo en debug

- `AppLogger` (`lib/core/logging/app_logger.dart`) escribe únicamente cuando `kDebugMode` es verdadero. En `profile` y
  `release` esa constante vale `false`, el compilador elimina el cuerpo de los métodos y los textos de los mensajes no
  quedan en el binario.
- `LoggingInterceptor` (`lib/core/network/logging_interceptor.dart`) registra método, URL y código de cada petición. Se
  agrega a Dio solo en debug, oculta `Authorization`, `Cookie` y `X-Api-Key`, y no registra cuerpos, porque podrían
  contener contraseñas o tokens.
- `main.dart` silencia `debugPrint` fuera de debug.
- No se usa `print`. Todo log pasa por `AppLogger`, y nunca se registran tokens, contraseñas ni datos personales.

Las pruebas automáticas cubren este comportamiento: ocultamiento de cabeceras sensibles, envío de `X-Api-Key` solo
cuando el ambiente la define, y registro de peticiones en debug.

![Pruebas del logger, la configuración de ambientes y el cliente HTTP](img/12_tests_logger.jpg)

En release, el log del proceso de la app solo contiene mensajes del sistema Android (ART, GPU, audio). No aparecen
mensajes de Dart, tokens ni cabeceras. Para revisarlo se filtra siempre por el proceso de la app, porque otras apps del
teléfono también escriben con el tag `flutter`:

```bash
adb logcat -d --pid=$(adb shell pidof com.macrofit.app)
```

![Log del proceso de la app en release](img/09_logcat_release.jpg)

### 4.2 Protección del binario en release

1. **Ofuscación de Dart** con `--obfuscate --split-debug-info=<carpeta>`: renombra clases, métodos y campos, y guarda
   los símbolos en archivos aparte.
2. **R8** (Android), configurado en `buildTypes.release`:
   - `isMinifyEnabled = true`: ofusca y elimina código muerto en la parte Java y Kotlin.
   - `isShrinkResources = true`: elimina recursos sin uso.
   - `android/app/proguard-rules.pro`: elimina las llamadas a `android.util.Log` (`v`, `d` e `i`).
3. `isDebuggable = false`: no se puede adjuntar un depurador al release.
4. `android:allowBackup="false"`: los datos de la app no se extraen con copias de seguridad por `adb`.
5. **HTTPS obligatorio:** el tráfico HTTP sin TLS solo se permite en `src/debug`. No hay *cleartext* en `main`.
6. **Tokens de sesión** solo en `flutter_secure_storage` (Keystore de Android), nunca en archivos ni en logs.
7. **Secretos fuera del código fuente:** llegan por `--dart-define-from-file` y no se versionan.

![Configuración del build release en build.gradle.kts: firma, R8 y recursos](img/15_gradle_release.jpg)

**Alcance de la ofuscación.** La ofuscación encarece la ingeniería inversa, pero no la impide. Un valor incluido con
`--dart-define`, como `API_KEY`, puede extraerse del binario con tiempo y herramientas. Por eso `API_KEY` identifica al
ambiente y no sustituye la autenticación del usuario: la seguridad de fondo está en el backend (JWT, permisos por rol y
límites de uso). Si una llave se filtra, se rota en el backend y se publica una versión nueva.

### 4.3 Símbolos de depuración

`--split-debug-info=build-symbols/<ambiente>` genera archivos `app.android-*.symbols`. Sin ellos no se pueden leer los
*stack traces* de un crash en producción, por lo que se conservan por versión (por ejemplo, adjuntos al release en
integración continua). La carpeta `build-symbols/` está en `.gitignore`.

Para leer un crash ofuscado:

```bash
flutter symbolize -i stacktrace.txt -d build-symbols/prod/app.android-arm64.symbols
```

![Símbolos de depuración generados y atributo debuggable del manifest](img/10_simbolos.jpg)

---

## 5. Comandos de referencia

```bash
# APK de producción firmado y ofuscado
flutter build apk --release --flavor prod \
  --dart-define-from-file=config/env/prod.json \
  --obfuscate --split-debug-info=build-symbols/prod

# AAB para Google Play
flutter build appbundle --release --flavor prod \
  --dart-define-from-file=config/env/prod.json \
  --obfuscate --split-debug-info=build-symbols/prod --build-number=42

# APK de pruebas (firmado con el keystore, sin logs)
flutter build apk --release --flavor qa \
  --dart-define-from-file=config/env/test.json \
  --obfuscate --split-debug-info=build-symbols/test

# APK de desarrollo (con logs)
flutter build apk --debug --flavor develop \
  --dart-define-from-file=config/env/develop.json
```

Los archivos se generan en `build/app/outputs/flutter-apk/app-<flavor>-<modo>.apk` y
`build/app/outputs/bundle/<flavor>Release/app-<flavor>-release.aab`.

![APK y AAB de producción con su tamaño y hash SHA-256](img/07_apk_aab.jpg)

---

## 6. APK vs AAB

| | APK | AAB (Android App Bundle) |
|---|---|---|
| Qué es | Paquete instalable directamente | Paquete de publicación; no se instala directamente |
| Uso | Entrega manual, pruebas internas, QA y descarga por enlace | Subida a Google Play |
| Tamaño para el usuario | Mayor: incluye todas las arquitecturas y densidades | Menor: Google genera un APK a la medida de cada dispositivo |
| Firma | Keystore `release` | Llave de subida; Play vuelve a firmar con su llave (Play App Signing) |
| Comando | `flutter build apk --release --flavor prod ...` | `flutter build appbundle --release --flavor prod ...` |

El AAB es el formato para publicar en Play Store, que lo exige para apps nuevas. El APK se usa para distribuir fuera de la
tienda (pruebas, QA, entrega directa) y para comprobar la firma SHA-256, porque se puede instalar y verificar con
`apksigner`.

Para reducir el peso de un APK compartido se puede dividir por arquitectura:

```bash
flutter build apk --release --flavor prod --split-per-abi \
  --dart-define-from-file=config/env/prod.json
```

Genera un APK por arquitectura. El de `arm64-v8a` corresponde a la mayoría de los teléfonos actuales.

---

## 7. Resguardo de credenciales

| Credencial | Dónde vive | Protección |
|---|---|---|
| Keystore `.jks` | `~/.macrofit/signing/` (fuera del repositorio) | Permisos `600`; copia cifrada en el gestor de contraseñas del equipo |
| Contraseñas del keystore | `android/key.properties` (local) o secrets del CI | Ignorado por git; nunca en el código |
| `API_BASE_URL` y `API_KEY` por ambiente | `config/env/*.json` (local) o secrets del CI | Ignorados por git; solo se versionan las plantillas `.example.json` |
| Tokens de sesión del usuario | `flutter_secure_storage` (Keystore de Android) | Nunca en archivos, logs ni SharedPreferences |

Reglas:

1. No se hace commit de `.jks`, `.keystore`, `key.properties` ni `config/env/*.json`. `.gitignore` los bloquea, y antes
   de cada commit se revisa `git status`.
2. El `.jks` tiene al menos dos copias cifradas en lugares distintos, con las contraseñas guardadas por separado. Sin
   el keystore no se pueden publicar actualizaciones con la misma identidad.
3. En CI los valores se guardan como *secrets* del repositorio (por ejemplo `MACROFIT_KEYSTORE_PASSWORD` y
   `PROD_ENV_JSON`) y el keystore como secret en base64. El pipeline lo reconstruye al compilar y lo elimina al terminar.
4. Si se filtra una credencial: con la contraseña o el keystore se solicita restablecer la llave de subida en Play
   Console; con `API_KEY` se rota la llave en el backend y se publica una versión nueva; con un token se revoca la sesión.
5. Solo el equipo responsable de publicar necesita el keystore de producción. El resto del equipo trabaja con `develop`.

![Reglas de .gitignore y git status sin archivos secretos en los cambios](img/06_gitignore.jpg)

---

## 8. Instalación del release

### 8.1 Por cable (adb)

Con la depuración USB activa en el teléfono:

```bash
adb devices
adb install -r build/app/outputs/flutter-apk/app-prod-release.apk
```

`-r` reinstala conservando los datos. Si la app instalada está firmada con otra llave (por ejemplo, una compilación
debug anterior), Android rechaza la instalación con `INSTALL_FAILED_UPDATE_INCOMPATIBLE`. En ese caso se desinstala
primero la versión anterior:

```bash
adb uninstall com.macrofit.app
```

La desinstalación elimina los datos locales de esa app, incluida la sesión guardada.

![adb install finalizado con Success y versión 6.7.10](img/08_adb_install.jpg)

### 8.2 Descarga directa en el teléfono

1. Se entrega el `.apk` por enlace o archivo, junto con su `shasum -a 256` y la huella SHA-256 del certificado.
2. En el teléfono se abre el archivo y se permite «Instalar apps desconocidas» para el navegador o el gestor de archivos
   que lo abre.
3. Antes de instalar se compara el hash del archivo con el publicado.

### 8.3 Comprobar que es el release

- La app aparece como **MacroFit**. Los ambientes `Dev` y `Test` tienen otro nombre y se instalan por separado.
- En Información de la app, la versión es `6.7.10`.
- No genera logs de la app en `adb logcat`.
- Se conecta a la URL de producción y la sesión persiste al reabrir.

![MacroFit (prod) instalada y abierta en la pantalla de inicio de sesión](img/phone_app_prod.jpg)

### 8.4 Google Play

El `.aab` se sube a una pista de **pruebas internas** en Play Console, se agregan los testers y se instala desde el enlace
de prueba. El paso a producción se hace después de validar esa instalación.

---

## 9. Verificación

Después de compilar un release de producción:

```bash
APK=build/app/outputs/flutter-apk/app-prod-release.apk
apksigner verify --print-certs -v $APK
aapt dump badging $APK | grep -E "package|versionName|application-label"
aapt dump xmltree $APK AndroidManifest.xml | grep -c debuggable
```

| Comprobación | Resultado |
|---|---|
| Firma del APK | `Verifies` (esquema v2) |
| SHA-256 del certificado | `e38569b9…a22ec9bf`, igual al del keystore |
| Paquete y versión | `com.macrofit.app`, `versionName 6.7.10` |
| Atributo `debuggable` en el manifest | Ausente |
| Nombres de clases Dart en `libapp.so` (`AuthRepository`, `restoreSession`) | 0 coincidencias (ofuscado) |
| Instalación en un teléfono Android 16 | `Success`; la app abre en el inicio de sesión |
| Instalación sobre una app firmada con otra llave | `INSTALL_FAILED_UPDATE_INCOMPATIBLE` |
| Log del proceso de la app en release | 0 mensajes de Dart; 0 tokens o cabeceras |
| Flavors `develop`, `qa` y `prod` | Compilan y se instalan como apps independientes |

Antes de entregar un release se ejecutan además:

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```
