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

# Keep plugins relying on JNI callbacks or background service reflection
-keep class com.write4me.llama_flutter_android.** { *; }
-keepclassmembers class com.write4me.llama_flutter_android.** { *; }
-dontwarn com.write4me.llama_flutter_android.**
-keep interface kotlin.jvm.functions.Function0 {
    public java.lang.Object invoke();
}
-keep interface kotlin.jvm.functions.Function1 {
    public java.lang.Object invoke(java.lang.Object);
}
-keep interface kotlin.jvm.functions.Function2 {
    public java.lang.Object invoke(java.lang.Object, java.lang.Object);
}
-keep class * implements kotlin.jvm.functions.Function1 {
    public java.lang.Object invoke(java.lang.Object);
}
-keepclassmembers class * implements kotlin.jvm.functions.Function1 {
    public java.lang.Object invoke(java.lang.Object);
}
-keepclasseswithmembernames,includedescriptorclasses class * {
    native <methods>;
}
-keep class id.flutter.flutter_background_service.** { *; }
-dontwarn id.flutter.flutter_background_service.**

# Optional / provided dependencies referenced by commons-compress, zstd-jni, and Flutter deferred components
-dontwarn org.brotli.dec.**
-dontwarn org.objectweb.asm.**
-dontwarn org.osgi.**
-dontwarn com.google.android.play.core.**
-dontwarn javax.naming.**
-dontwarn java.lang.management.**
-dontwarn java.beans.**


