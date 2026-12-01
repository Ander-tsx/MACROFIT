# Reglas R8 para release (ver docs/firma_y_empaquetado.md).

# Quita los logs de Android en release (requiere proguard-android-optimize.txt).
-assumenosideeffects class android.util.Log {
    public static int v(...);
    public static int d(...);
    public static int i(...);
}

# Flutter referencia clases de Play Core (carga diferida) que la app no incluye.
-dontwarn com.google.android.play.core.**
