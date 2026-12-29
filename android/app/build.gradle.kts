plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase remains optional until google-services.json is added.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

val noorKeystoreFile = file("noor-release.keystore")
val noorKeystorePassword = System.getenv("NOOR_KEYSTORE_PASSWORD")
val noorKeyPassword = System.getenv("NOOR_KEY_PASSWORD")
val hasCiReleaseKeystore =
    noorKeystoreFile.exists() &&
    !noorKeystorePassword.isNullOrBlank() &&
    !noorKeyPassword.isNullOrBlank()

android {
    namespace = "com.azmain.islamic_app"
    // Keep the Android toolchain aligned with the Google Play API 36 requirement.
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.azmain.islamic_app"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    signingConfigs {
        create("release") {
            if (hasCiReleaseKeystore) {
                storeFile = noorKeystoreFile
                storePassword = noorKeystorePassword!!
                keyAlias = "noor_release"
                keyPassword = noorKeyPassword!!
            }
        }
    }

    buildTypes {
        release {
            // Use the private Noor upload key. CI verifies its SHA fingerprints on every release build.
            signingConfig = if (hasCiReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

dependencies {
    implementation("com.android.installreferrer:installreferrer:2.2")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
