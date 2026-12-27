import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = when {
    rootProject.file("key.properties").exists() -> rootProject.file("key.properties")
    rootProject.file("keystore.properties").exists() -> rootProject.file("keystore.properties")
    file("key.properties").exists() -> file("key.properties")
    else -> rootProject.file("key.properties")
}
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { input ->
        keystoreProperties.load(input)
    }
}

android {
    namespace = "com.example.quantum_ide"
    // Поднимаем для совместимости с новыми плагинами (требование ошибки)
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    lint {
        checkReleaseBuilds = false
        abortOnError = false
        ignoreWarnings = true
        checkDependencies = false
    }

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.quantum_ide"
        // LiteRT-LM (.litertlm) требует Android 11 (API 30); libghostty — API 26.
        minSdk = 30
        targetSdk = 36 // Современный стандарт
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true

        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    androidResources {
        noCompress += listOf("bin", "gz")
    }

    packaging {
        jniLibs {
            useLegacyPackaging = true
            // llama.cpp armv9 (SVE2/SME) CPU variants abort on some phones
            // (e.g. Pixel 8); the runtime loader skips them, so don't package them.
            excludes += setOf("**/libggml-cpu-android_armv9*.so")
        }
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            val storeFilePath = keystoreProperties.getProperty("storeFile")
            if (storeFilePath != null) {
                val appDirFile = file(storeFilePath)
                val rootDirFile = rootProject.file(storeFilePath)
                storeFile = when {
                    appDirFile.exists() -> appDirFile
                    rootDirFile.exists() -> rootDirFile
                    else -> appDirFile
                }
            }
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

    buildTypes {
        release {
            val releaseSigningConfig = signingConfigs.getByName("release")
            if (releaseSigningConfig.storeFile?.exists() == true) {
                signingConfig = releaseSigningConfig
            } else {
                signingConfig = signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

// Profile-сборки подписываем тем же ключом, что и release: их можно ставить
// поверх установленного релиза (без потери данных) и профилировать на устройстве.
android.buildTypes.configureEach {
    if (name == "profile") {
        val releaseSigningConfig = android.signingConfigs.getByName("release")
        signingConfig = if (releaseSigningConfig.storeFile?.exists() == true) {
            releaseSigningConfig
        } else {
            android.signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("org.apache.commons:commons-compress:1.26.1")
    implementation("org.tukaani:xz:1.9")
    implementation("com.github.luben:zstd-jni:1.5.6-9@aar")
    implementation("dev.rikka.shizuku:api:13.1.5")
    implementation("dev.rikka.shizuku:provider:13.1.5")
}
