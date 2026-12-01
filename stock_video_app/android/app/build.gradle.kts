import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.radonshadow.freestockvideo"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures { resValues = true }
    flavorDimensions += "app"
    productFlavors {
        create("stock") {
            dimension = "app"
                resValue("string", "app_name", "Free Stock Video")
            manifestPlaceholders["admobAppId"] = "ca-app-pub-3940256099942544~3347511713" // TEST id: replace
        }
        create("gym") {
            dimension = "app"
            applicationId = "com.radonshadow.gymmotivationvideos"
            resValue("string", "app_name", "Gym Motivation Videos")
            manifestPlaceholders["admobAppId"] = "ca-app-pub-3940256099942544~3347511713" // TEST id: replace
        }
        create("holiday") {
            dimension = "app"
            applicationId = "com.radonshadow.holidaybackgrounds"
            resValue("string", "app_name", "Holiday Video Backgrounds")
            manifestPlaceholders["admobAppId"] = "ca-app-pub-3940256099942544~3347511713" // TEST id: replace
        }
    }

    defaultConfig {
        applicationId = "com.radonshadow.freestockvideo"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Release signing: create android/key.properties (see ../README.md). Falls back to
    // the debug key when it is absent so `flutter run --release` still works locally.
    val keyProps = Properties()
    val keyFile = rootProject.file("key.properties")
    if (keyFile.exists()) keyFile.inputStream().use { keyProps.load(it) }

    signingConfigs {
        if (keyFile.exists()) {
            create("release") {
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
                storeFile = file(keyProps.getProperty("storeFile"))
                storePassword = keyProps.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keyFile.exists()) signingConfigs.getByName("release")
                            else signingConfigs.getByName("debug")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

dependencies {
    implementation("androidx.media3:media3-transformer:1.5.1")
    implementation("androidx.media3:media3-effect:1.5.1")
    implementation("androidx.media3:media3-common:1.5.1")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

// Firebase plugins are applied only when google-services.json is present,
// so the app still builds before Firebase is configured.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
    apply(plugin = "com.google.firebase.crashlytics")
}
