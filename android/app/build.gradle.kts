plugins {
    id("com.android.application")

    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "studio.lian.lianke"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {

        applicationId = "studio.lian.lianke"


        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (System.getenv("LIANKE_STORE") != null) {
            create("privateRelease") {
                storeFile = file(System.getenv("LIANKE_STORE"))
                storePassword = System.getenv("LIANKE_PASSWORD")
                keyAlias = "lianke"
                keyPassword = System.getenv("LIANKE_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("privateRelease") ?: signingConfigs.getByName("debug")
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
