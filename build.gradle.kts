plugins {
    alias(libs.plugins.kotlin.multiplatform) apply false
    alias(libs.plugins.kotlin.compose) apply false
    alias(libs.plugins.android.kmp.library) apply false
    alias(libs.plugins.android.library) apply false
    alias(libs.plugins.android.application) apply false
    alias(libs.plugins.maven.publish) apply false
}

/** Set in ~/.gradle/gradle.properties (see RELEASING.md); without it the build works unsigned. */
val signed = providers.gradleProperty("signingInMemoryKey").isPresent

subprojects {
    group = property("GROUP") as String
    version = property("VERSION_NAME") as String

    // Every published module also goes to build/localMaven, which
    // scripts/sync-binaries.sh copies into the Flutter and React Native packages.
    plugins.withId("maven-publish") {
        extensions.configure<PublishingExtension> {
            repositories {
                maven {
                    name = "bundle"
                    url = uri(rootProject.layout.buildDirectory.dir("localMaven"))
                }
            }
        }
    }

    plugins.withId("com.vanniktech.maven.publish") {
        extensions.configure<com.vanniktech.maven.publish.MavenPublishBaseExtension> {
            publishToMavenCentral()
            if (signed) signAllPublications()
        }
    }
}
