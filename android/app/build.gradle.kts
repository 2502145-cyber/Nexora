// 2026-12-20: imports for reading key.properties
import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 2026-12-20: the release signing details live in android/key.properties (never in git)
val keystoreProperties = Properties()
val keystoreFile = rootProject.file("key.properties")
if (keystoreFile.exists()) keystoreProperties.load(FileInputStream(keystoreFile))

android {
    namespace = "com.example.nexora" // 2026-12-20: left as is on purpose, so no files need moving
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true // 2026-12-20: needed by flutter_local_notifications
    }

    defaultConfig {
        applicationId = "com.asnaf.nexora" // 2026-12-20: was com.example.nexora
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // 2026-12-20: only exists once key.properties is there
    signingConfigs {
        if (keystoreFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // 2026-12-20: signed with your own key. Falls back to debug keys if key.properties is missing.
            signingConfig = if (keystoreFile.exists()) signingConfigs.getByName("release")
                            else signingConfigs.getByName("debug")
            // 2026-12-22: the notifications plugin breaks when R8 shrinks the code (scheduled alerts crash).
            // So shrinking is off, whatever flags are used to build. Rules below are a second safety net.
            isMinifyEnabled = false
            isShrinkResources = false
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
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

// 2026-12-20: needed by flutter_local_notifications
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
// 2026-12-30: after a release build, also save a copy named nexora.apk
val apkDir = layout.buildDirectory.dir("outputs/flutter-apk")
tasks.register("copyNexoraApk") {
    doLast {
        val apk = apkDir.get().asFile.resolve("app-release.apk")
        if (apk.exists()) apk.copyTo(apk.resolveSibling("nexora.apk"), overwrite = true)
    }
}
tasks.matching { it.name == "assembleRelease" }.configureEach { finalizedBy("copyNexoraApk") }