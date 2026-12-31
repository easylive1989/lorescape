import java.io.FileInputStream
import java.util.Properties
import java.util.Base64

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Load keystore properties
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("keystore.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// Helper function to get property from keystore.properties or environment
fun getSigningProperty(key: String): String? {
    return keystoreProperties[key] as String? ?: System.getenv(key.toUpperCase())
}

android {
    namespace = "com.paulchwu.instantexplore"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        // flutter_local_notifications 需要。
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.paulchwu.instantexplore"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        
        val dartEnvironmentVariables = mutableMapOf<String, String>()
        if (project.hasProperty("dart-defines")) {
            val dartDefines = project.property("dart-defines") as String
            dartDefines.split(",").forEach { entry ->
                val decodedEntry = String(Base64.getDecoder().decode(entry))
                val pair = decodedEntry.split("=")
                if (pair.size >= 2) {
                    dartEnvironmentVariables[pair[0]] = pair[1]
                }
            }
        }

        // Patrol configuration for E2E testing
        testInstrumentationRunner = "pl.leancode.patrol.PatrolJUnitRunner"
        testInstrumentationRunnerArguments["clearPackageData"] = "true"
    }

    signingConfigs {
        getByName("debug") {
            keyAlias = getSigningProperty("debugKeyAlias") ?: "androiddebugkey"
            keyPassword = getSigningProperty("debugKeyPassword") ?: "android"
            storeFile = file(getSigningProperty("debugStoreFile") ?: "../debug.keystore")
            storePassword = getSigningProperty("debugStorePassword") ?: "android"
        }
        
        // Only create release signing config if we have the required properties
        val releaseKeyAlias = getSigningProperty("releaseKeyAlias")
        val releaseKeyPassword = getSigningProperty("releaseKeyPassword")
        val releaseStoreFile = getSigningProperty("releaseStoreFile")
        val releaseStorePassword = getSigningProperty("releaseStorePassword")
        
        if (releaseKeyAlias != null && releaseKeyPassword != null && 
            releaseStoreFile != null && releaseStorePassword != null) {
            create("release") {
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
                storeFile = file(releaseStoreFile)
                storePassword = releaseStorePassword
            }
        }
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("debug")
        }
        release {
            // Use release signing config if available, otherwise fall back to debug for CI
            signingConfig = if (signingConfigs.names.contains("release")) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }

    testOptions {
        execution = "ANDROIDX_TEST_ORCHESTRATOR"
        animationsDisabled = true
    }

    packagingOptions {
        jniLibs {
            useLegacyPackaging = true
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    androidTestImplementation("androidx.test.ext:junit:1.1.5")
    androidTestImplementation("androidx.test.espresso:espresso-core:3.5.0")
    androidTestUtil("androidx.test:orchestrator:1.4.2")
}
