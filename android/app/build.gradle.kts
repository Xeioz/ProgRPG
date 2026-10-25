import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val signingPropertiesPath = System.getenv("PROGRPG_SIGNING_PROPERTIES")
val releaseKeys = Properties()
if (signingPropertiesPath != null) {
    file(signingPropertiesPath).inputStream().use { releaseKeys.load(it) }
}

android {
    namespace = "com.example.progress_tracker"
    compileSdk = flutter.compileSdkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.progress_tracker"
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

    signingConfigs {
        if (signingPropertiesPath != null) {
            create("stableRelease") {
                storeFile = file(releaseKeys.getProperty("storeFile"))
                storePassword = releaseKeys.getProperty("storePassword")
                keyAlias = releaseKeys.getProperty("keyAlias")
                keyPassword = releaseKeys.getProperty("keyPassword")
            }
        }
    }
    buildTypes {
        release {
            // Keep the installed application's signing identity across machines.
            signingConfig = if (signingPropertiesPath != null)
                signingConfigs.getByName("stableRelease") else null
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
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

dependencies {
    testImplementation("junit:junit:4.12")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

// An interrupted `flutter pub get` can leave this file missing while Gradle
// still builds an APK. Such an APK cannot open SQLite or shared preferences.
val verifyPluginRegistration by tasks.registering {
    val registrant = layout.projectDirectory.file(
        "src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java"
    )
    doLast {
        val source = registrant.asFile.takeIf { it.exists() }?.readText().orEmpty()
        check(source.contains("com.tekartik.sqflite.SqflitePlugin") &&
            source.contains("io.flutter.plugins.sharedpreferences.SharedPreferencesPlugin")) {
            "Android storage plugin registration is missing. Run flutter pub get successfully before building. " +
                "For Android-only builds on Windows, set FLUTTER_WINDOWS=false for that command."
        }
    }
}
tasks.named("preBuild") {
    dependsOn(verifyPluginRegistration)
}

tasks.register("verifyReleaseSigning") {
    doLast {
        check(signingPropertiesPath != null) {
            "Set PROGRPG_SIGNING_PROPERTIES to your private signing configuration. Never generate a replacement key for an existing installation."
        }
    }
}
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    dependsOn("verifyReleaseSigning")
}
