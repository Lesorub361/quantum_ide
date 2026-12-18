-keep class com.pichillilorenzo.flutter_inappwebview_android.** { *; }
-dontwarn com.pichillilorenzo.flutter_inappwebview_android.**

# Keep compression libraries, Shizuku Binder/reflection, and app native bridges
-keep class com.github.luben.zstd.** { *; }
-dontwarn com.github.luben.zstd.**
-keep class org.apache.commons.compress.** { *; }
-dontwarn org.apache.commons.compress.**
-keep class org.tukaani.xz.** { *; }
-dontwarn org.tukaani.xz.**
-keep class rikka.shizuku.** { *; }
-dontwarn rikka.shizuku.**
-keep class com.example.quantum_ide.** { *; }
-dontwarn com.example.quantum_ide.**
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.**


