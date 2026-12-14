import com.google.firebase.crashlytics.buildtools.gradle.CrashlyticsExtension
import java.util.Base64

plugins {
    id("com.android.application")
    id("com.google.gms.google-services") apply false
    id("com.google.firebase.crashlytics")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// --dart-define=USE_EMULATORS=true builds a separate app for the local demo.
val demo = (findProperty("dart-defines") as String?)
    ?.split(",")
    ?.any { String(Base64.getDecoder().decode(it)) == "USE_EMULATORS=true" } == true

if (demo) {
    check(gradle.startParameter.taskNames.none { it.contains("Release") }) {
        "The emulator demo is for debug builds only."
    }
} else {
    apply(plugin = "com.google.gms.google-services")
}

android {
    namespace = "com.vibzcheck.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.vibzcheck.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        if (demo) {
            // Placeholder values for a project that exists only in the emulators.
            applicationIdSuffix = ".demo"
            resValue("string", "google_app_id", "1:000000000000:android:0000000000000000")
            resValue("string", "google_api_key", "A" + "0".repeat(38))
            resValue("string", "gcm_defaultSenderId", "000000000000")
            resValue("string", "project_id", "demo-vibzcheck")
            resValue("string", "google_storage_bucket", "demo-vibzcheck.appspot.com")
        }
    }

    buildFeatures {
        resValues = true
    }

    buildTypes {
        release {
            // Debug signing keeps release builds runnable until a real keystore exists.
            signingConfig = signingConfigs.getByName("debug")
            if (demo) {
                // The upload task cannot be created without google-services.
                configure<CrashlyticsExtension> { mappingFileUploadEnabled = false }
            }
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
