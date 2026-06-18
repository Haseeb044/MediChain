plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.hospital_management_system"
    
    // Align with installed SDK
    compileSdk = 36
    // Let AGP choose appropriate Build Tools version
    ndkVersion = flutter.ndkVersion
    
    defaultConfig {
        applicationId = "com.example.hospital_management_system"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }
    
    // Use Java 17 which matches Flutter's bundled JDK and AGP requirements
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    
    // Align Kotlin JVM target with Java 17
    kotlinOptions {
        jvmTarget = "17"
    }
    
    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}