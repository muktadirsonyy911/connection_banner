import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import org.jetbrains.kotlin.gradle.dsl.KotlinVersion

plugins {
    alias(libs.plugins.android.library)
    alias(libs.plugins.maven.publish)
}

android {
    namespace = "io.github.muktadirsonyy911.connectionbanner.okhttp"
    compileSdk = libs.versions.compileSdk.get().toInt()
    defaultConfig {
        minSdk = libs.versions.minSdk.get().toInt()
        // Else it is our compileSdk, and apps on an older one don't build.
        aarMetadata { minCompileSdk = libs.versions.minSdk.get().toInt() }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }
}

kotlin {
    explicitApi()
    coreLibrariesVersion = libs.versions.kotlinStdlib.get()
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_11)
        val language = KotlinVersion.fromVersion(libs.versions.kotlinLanguage.get())
        languageVersion.set(language)
        apiVersion.set(language)
    }
}

dependencies {
    api(project(":core"))
    api(libs.okhttp)
    testImplementation(libs.junit)
    testImplementation(libs.okhttp.mockwebserver)
}

mavenPublishing {
    coordinates(artifactId = "connection-banner-okhttp")
    pom { name.set("Connection Banner for OkHttp") }
}
