import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // Firebase / Google Services — must come before the Flutter plugin.
    id("com.google.gms.google-services")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Kredensial upload key untuk Play Store. File `android/key.properties` sengaja
// di-gitignore — lihat docs/II.md Section 10.2. Bila belum ada, build release
// jatuh ke debug key supaya `flutter run --release` tetap jalan di mesin yang
// tidak memegang keystore.
val keystoreProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "id.garasin_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // Harus sama dengan package_name di google-services.json (Firebase garasin-a8825).
        applicationId = "id.garasin.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // Raised to 23 for local_auth + flutter_secure_storage (encrypted prefs).
        minSdk = maxOf(flutter.minSdkVersion, 23)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true

            signingConfig = if (keystoreProperties.isEmpty) {
                // Belum ada keystore: AAB hasil build ini AKAN DITOLAK Play Store.
                logger.warn(
                    "key.properties tidak ditemukan — build release memakai debug key. " +
                        "Jangan unggah artefak ini ke Play Store."
                )
                signingConfigs.getByName("debug")
            } else {
                signingConfigs.getByName("release")
            }
        }
    }
}

flutter {
    source = "../.."
}
