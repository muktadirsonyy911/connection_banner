pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "connection-banner"

include(":core")
include(":android:banner")
include(":android:okhttp")
include(":android:compose")
include(":android:sample")
