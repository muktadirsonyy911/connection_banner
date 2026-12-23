group = "io.github.muktadirsonyy911.connection_banner"
version = "1.0"

plugins {
    id("com.android.library")
}

// The core ships inside this package, so the app needs no extra repository.
val coreRepository = uri("$projectDir/maven")
rootProject.allprojects {
    repositories {
        google()
        mavenCentral()
        maven { url = coreRepository }
    }
}

// Java, so that it works whatever Kotlin version the app uses.
android {
    namespace = "io.github.muktadirsonyy911.connection_banner"
    compileSdk = 36
    defaultConfig { minSdk = 24 }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }
}

dependencies {
    implementation("io.github.muktadirsonyy911:connection-banner-core-android:0.1.0")
}
