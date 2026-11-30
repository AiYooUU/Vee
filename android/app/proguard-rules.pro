# Flutter / Android release R8 rules (legitimate shrinking, not packing).
# Keep what the engine and common plugins need; strip unused app code.

## Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**

## Keep native methods
-keepclasseswithmembernames class * {
    native <methods>;
}

## SharedPreferences async Pigeon API resolves coroutine types at runtime.
-keep class kotlin.coroutines.** { *; }
-keep class kotlin.Result { *; }
-keep class kotlin.Result$* { *; }

## Gson / freezed / json models sometimes referenced reflectively via plugins
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable

## FileProvider / install update
-keep class androidx.core.content.FileProvider { *; }

## better_native_video_player / ExoPlayer related (conservative)
-keep class androidx.media3.** { *; }
-dontwarn androidx.media3.**

## local_auth
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**
