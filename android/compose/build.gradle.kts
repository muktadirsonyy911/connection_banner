import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import org.jetbrains.kotlin.gradle.dsl.KotlinVersion

plugins {
    alias(libs.plugins.android.library)
    alias(libs.plugins.kotlin.compose)
    alias(libs.plugins.maven.publish)
}

android {
    namespace = "io.github.muktadirsonyy911.connectionbanner.compose"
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
    api(project(":android:banner"))
    api(platform(libs.compose.bom))
    api(libs.compose.foundation)
}

mavenPublishing {
    coordinates(artifactId = "connection-banner-compose")
    pom { name.set("Connection Banner for Jetpack Compose") }
}
