import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firma de release. Las credenciales salen de android/key.properties (local, ignorado por git)
// o de variables de entorno (CI). Ver docs/firma_y_empaquetado.md.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

fun signingValue(propertyKey: String, envKey: String): String? =
    keystoreProperties.getProperty(propertyKey) ?: System.getenv(envKey)

android {
    namespace = "com.macrofit.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.macrofit.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val storePath = signingValue("storeFile", "MACROFIT_KEYSTORE_PATH")
            if (storePath != null) {
                storeFile = file(storePath)
                storePassword = signingValue("storePassword", "MACROFIT_KEYSTORE_PASSWORD")
                keyAlias = signingValue("keyAlias", "MACROFIT_KEY_ALIAS")
                keyPassword = signingValue("keyPassword", "MACROFIT_KEY_PASSWORD")
            }
        }
    }

    // Tres ambientes (develop, qa = "test", prod). Gradle prohíbe nombres de flavor que
    // empiecen con "test", por eso el ambiente de pruebas se llama `qa` en Android.
    // Cada uno instala una app distinta (applicationId propio) y se corresponde con
    // config/env/<ambiente>.json (ver lib/core/config/app_config.dart).
    flavorDimensions += "env"
    productFlavors {
        create("develop") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            manifestPlaceholders["appName"] = "MacroFit Dev"
        }
        create("qa") {
            dimension = "env"
            applicationIdSuffix = ".qa"
            versionNameSuffix = "-test"
            manifestPlaceholders["appName"] = "MacroFit Test"
        }
        create("prod") {
            dimension = "env"
            manifestPlaceholders["appName"] = "MacroFit"
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isDebuggable = false
            // R8: ofusca nombres, elimina código muerto y quita las llamadas a android.util.Log.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
