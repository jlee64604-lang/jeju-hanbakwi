plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.goldmagnet.jeju_hanbakwi"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.goldmagnet.jeju_hanbakwi"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // 같은 코드로 두 앱: jeju(기존, 기본) · tamra(TAMRA JEJU 단독 앱).
    // 로그인 복귀 스킴 · 앱 이름은 manifest 자리표시자로 넘긴다.
    flavorDimensions += "app"
    productFlavors {
        create("jeju") {
            dimension = "app"
            manifestPlaceholders["appLabel"] = "jeju_hanbakwi"
            manifestPlaceholders["loginScheme"] = "com.goldmagnet.jejuhanbakwi"
        }
        create("tamra") {
            dimension = "app"
            applicationId = "com.goldmagnet.tamrajeju"
            manifestPlaceholders["appLabel"] = "TAMRA JEJU"
            manifestPlaceholders["loginScheme"] = "com.goldmagnet.tamrajeju"
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
