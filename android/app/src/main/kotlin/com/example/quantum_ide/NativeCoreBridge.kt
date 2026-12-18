package com.example.quantum_ide

import android.content.Context
import android.os.Build

/**
 * Strongly-typed JNIgen-ready facade for lightweight, high-frequency Android
 * platform queries. Methods are annotated with `@JvmStatic` so `jnigen` can
 * bind them directly without MethodChannel JSON/StandardMessageCodec overhead.
 */
object NativeCoreBridge {
    @JvmStatic
    fun getArch(): String = ArchUtils.getArch()

    @JvmStatic
    fun getAbi(): String = ArchUtils.getAbiDir()

    @JvmStatic
    fun getDeviceModel(): String {
        val manufacturer = Build.MANUFACTURER ?: ""
        val model = Build.MODEL ?: ""
        return "$manufacturer $model".trim()
    }

    @JvmStatic
    fun getFilesDir(context: Context): String = context.filesDir.absolutePath

    @JvmStatic
    fun getNativeLibDir(context: Context): String = context.applicationInfo.nativeLibraryDir

    @JvmStatic
    fun isBootstrapComplete(context: Context): Boolean {
        val filesDir = context.filesDir.absolutePath
        val nativeLibDir = context.applicationInfo.nativeLibraryDir
        return BootstrapManager(context.applicationContext, filesDir, nativeLibDir)
            .isBootstrapComplete()
    }

    @JvmStatic
    fun getBootstrapStatus(context: Context): Map<String, Any> {
        val filesDir = context.filesDir.absolutePath
        val nativeLibDir = context.applicationInfo.nativeLibraryDir
        return BootstrapManager(context.applicationContext, filesDir, nativeLibDir)
            .getBootstrapStatus()
    }
}
