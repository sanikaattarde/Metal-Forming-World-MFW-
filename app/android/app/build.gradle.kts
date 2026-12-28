import java.util.Base64
import java.util.Properties
import java.util.zip.ZipFile

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The upload key (AND-04): a key.properties file with storeFile, storePassword, keyAlias and keyPassword,
// never committed. It is android/key.properties, or the file named by MFW_ANDROID_KEY_PROPERTIES, so the
// key can stay in MFW's own storage. A relative storeFile starts at the folder of that file.
val uploadKeyFile: File =
    System.getenv("MFW_ANDROID_KEY_PROPERTIES")?.takeIf { it.isNotBlank() }?.let { File(it) }
        ?: rootProject.file("key.properties")
val uploadKey: Properties? =
    if (uploadKeyFile.isFile) Properties().apply { uploadKeyFile.inputStream().use { load(it) } } else null

fun uploadKeyValue(name: String): String =
    uploadKey?.getProperty(name)?.takeIf { it.isNotBlank() }
        ?: throw GradleException("The upload key file has no $name (app/README.md, Android release signing).")

android {
    namespace = "com.metalformingworld.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // CFG-15: the Android app registered in MFW's Firebase project on 16 December 2026 (working
        // position, OQ-42). Permanent once the app is in Google Play.
        applicationId = "com.metalformingworld.app"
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
        if (uploadKey != null) {
            create("upload") {
                storeFile = uploadKeyFile.absoluteFile.parentFile.resolve(uploadKeyValue("storeFile"))
                storePassword = uploadKeyValue("storePassword")
                keyAlias = uploadKeyValue("keyAlias")
                keyPassword = uploadKeyValue("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without the upload key an APK is signed with the debug keys, so `flutter run --release`
            // works on a developer's machine. The bundle for Google Play is refused below.
            signingConfig = signingConfigs.getByName(if (uploadKey != null) "upload" else "debug")
        }
    }
}

// The app's build-time settings, which Flutter hands over as comma-separated base64 KEY=value entries.
val dartDefines: Map<String, String> =
    (findProperty("dart-defines") as String?).orEmpty()
        .split(",")
        .filter { it.isNotBlank() }
        .map { String(Base64.getDecoder().decode(it)) }
        .associate { it.substringBefore("=") to it.substringAfter("=", "").trim() }

// The settings a prod build stops at start-up without (AppConfig and FirebaseSettings in lib/core/config).
val storeHttpsSettings = listOf("CFG_03_WORDPRESS_SITE_URL", "CFG_07_PRIVACY_POLICY_URL", "CFG_07_TERMS_OF_USE_URL")
val storeSettings =
    listOf(
        "CFG_04_WORDPRESS_CATEGORIES",
        "CFG_01_BACKEND_PROJECT_ID",
        "FIREBASE_MESSAGING_SENDER_ID",
        "FIREBASE_ANDROID_API_KEY",
        "FIREBASE_ANDROID_APP_ID",
        "FIREBASE_IOS_API_KEY",
        "FIREBASE_IOS_APP_ID",
    )

// A bundle is only made for Google Play, so it needs the upload key and the settings of a prod build
// (T-12.2). Checked before any work starts.
gradle.taskGraph.whenReady {
    if (!hasTask(":app:bundleRelease")) return@whenReady
    val problems = mutableListOf<String>()
    if (uploadKey == null) {
        problems += "there is no upload key"
    } else if (!android.signingConfigs.getByName("upload").storeFile!!.isFile) {
        problems += "the storeFile of the upload key does not exist"
    }
    if (dartDefines["MFW_ENV"] != "prod") problems += "MFW_ENV is not prod"
    for (key in storeSettings + storeHttpsSettings) {
        val value = dartDefines[key].orEmpty()
        when {
            value.isEmpty() || value == "replace-me" -> problems += "$key is not set"
            key in storeHttpsSettings && !value.startsWith("https://") -> problems += "$key is not an HTTPS address"
        }
    }
    if (problems.isNotEmpty()) {
        throw GradleException(
            "No bundle for Google Play: ${problems.joinToString("; ")} (app/README.md, Android release signing).",
        )
    }
}

// Flutter compiles the address of its generated plugin registrant into the app, by default with this
// computer's folder path. A release build gives it an address without one first (DEF-07).
tasks.matching { it.name == "compileFlutterBuildRelease" }.configureEach {
    doFirst {
        val flutterSdk =
            Properties().apply { rootProject.file("local.properties").inputStream().use { load(it) } }
                .getProperty("flutter.sdk")
        val dart = if (System.getProperty("os.name").startsWith("Windows")) "dart.exe" else "dart"
        val result =
            ProcessBuilder("$flutterSdk/bin/cache/dart-sdk/bin/$dart", "tool/registrant_address.dart", ".")
                .directory(rootProject.file(".."))
                .redirectErrorStream(true)
                .start()
        val output = result.inputStream.bufferedReader().readText()
        if (result.waitFor() != 0) throw GradleException("tool/registrant_address.dart failed: $output")
    }
}

// The bundle's resource table would otherwise list the full path of every resource file on this computer.
androidComponents {
    onVariants(selector().withBuildType("release")) { variant ->
        variant.androidResources.aaptAdditionalParameters.add("--exclude-sources")
    }
}

// No file of the bundle for Google Play may hold the home folder of the computer that built it, and so a
// user name (DEF-07, SEC-CHK-09).
tasks.matching { it.name == "bundleRelease" }.configureEach {
    doLast {
        val bundle = layout.buildDirectory.file("outputs/bundle/release/app-release.aab").get().asFile
        val home = File(System.getProperty("user.home"))
        val spellings =
            setOf(home.path, home.invariantSeparatorsPath, home.toURI().rawPath.trimEnd('/'))
                .map { String(it.toByteArray(), Charsets.ISO_8859_1) }
        val holders =
            ZipFile(bundle).use { zip ->
                zip.entries().asSequence().filter { entry ->
                    val content = zip.getInputStream(entry).use { String(it.readBytes(), Charsets.ISO_8859_1) }
                    spellings.any { it in content }
                }.map { it.name }.toList()
            }
        if (holders.isNotEmpty()) {
            bundle.delete()
            throw GradleException(
                "No bundle for Google Play: this computer's home folder is in ${holders.joinToString(", ")} " +
                    "(app/README.md, Android release signing).",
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
