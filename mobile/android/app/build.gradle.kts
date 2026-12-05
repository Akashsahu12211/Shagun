import java.net.URI
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseRequested = gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) }
val keyPropertiesFile = rootProject.file("key.properties")
val keyProperties = Properties().apply {
    if (keyPropertiesFile.exists()) keyPropertiesFile.inputStream().use { load(it) }
}
val dartDefines = (project.findProperty("dart-defines") as? String)
    ?.split(",")
    ?.mapNotNull { encoded -> runCatching { String(Base64.getDecoder().decode(encoded), Charsets.UTF_8) }.getOrNull() }
    ?: emptyList()
val releaseApiUrls = dartDefines.filter { it.startsWith("API_BASE_URL=") }.map { it.substringAfter('=') }
val releaseApiUrl = releaseApiUrls.singleOrNull()

if (releaseRequested) {
    val parsed = runCatching { URI(releaseApiUrl ?: "") }.getOrNull()
    require(parsed != null && parsed.scheme.equals("https", ignoreCase = true) && !parsed.host.isNullOrBlank() && parsed.userInfo == null) {
        "Release builds require --dart-define=API_BASE_URL=https://your-domain/api/v1"
    }
    require(keyPropertiesFile.isFile && listOf("storeFile", "storePassword", "keyAlias", "keyPassword").all { !keyProperties.getProperty(it).isNullOrBlank() }) {
        "Release signing requires android/key.properties. See android/key.properties.example."
    }
}

android {
    namespace = "com.shagun.shagun"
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
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.shagun.shagun"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (keyPropertiesFile.isFile) {
                storeFile = keyProperties.getProperty("storeFile")?.let { file(it) }
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
        }
    }
}

flutter {
    source = "../.."
}
