import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// written by tools/variant.mjs: the name and the id of the build at hand
val variant = Properties().apply { rootProject.file("variant.properties").inputStream().use { load(it) } }

android {
    namespace = "com.pathya.pathya"
    // the reminders need 37; Flutter still says 36
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // the reminders use a newer clock than old phones have
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.pathya.app"
        applicationIdSuffix = variant.getProperty("appIdSuffix")
        manifestPlaceholders["appName"] = variant.getProperty("appName")
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // the debug key until there is a store account; a store refuses it
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
