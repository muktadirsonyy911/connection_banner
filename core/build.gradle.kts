import org.jetbrains.kotlin.gradle.dsl.KotlinVersion
import org.jetbrains.kotlin.gradle.plugin.mpp.apple.XCFramework

plugins {
    alias(libs.plugins.kotlin.multiplatform)
    alias(libs.plugins.android.kmp.library)
    alias(libs.plugins.maven.publish)
}

/** Puts the JSON files of spec/ into the tests as string constants, for every target. */
val generateSpec = tasks.register("generateSpec") {
    val specs = rootProject.layout.projectDirectory.dir("spec")
    val out = layout.buildDirectory.dir("generated/spec")
    inputs.dir(specs)
    outputs.dir(out)
    doLast {
        fun literal(name: String) = "\"\"\"" +
            specs.file(name).asFile.readText().replace("$", "\${'$'}") + "\"\"\""
        out.get().file("Spec.kt").asFile.writeText(
            "package io.github.muktadirsonyy911.connectionbanner.core\n\n" +
                "internal val SCENARIOS_JSON = ${literal("scenarios.json")}\n\n" +
                "internal val BANNER_JSON = ${literal("banner.json")}\n",
        )
    }
}

kotlin {
    explicitApi()
    // Built so that apps on older Kotlin versions can use it too.
    coreLibrariesVersion = libs.versions.kotlinStdlib.get()
    compilerOptions {
        val language = KotlinVersion.fromVersion(libs.versions.kotlinLanguage.get())
        languageVersion.set(language)
        apiVersion.set(language)
        // Keeps the paths of the machine that builds it out of the binaries.
        freeCompilerArgs.add("-Xklib-relative-path-base=$rootDir")
    }

    android {
        namespace = "io.github.muktadirsonyy911.connectionbanner.core"
        compileSdk = libs.versions.compileSdk.get().toInt()
        minSdk = libs.versions.minSdk.get().toInt()
        // Else it is our compileSdk, and apps on an older one don't build.
        aarMetadata { minCompileSdk = libs.versions.minSdk.get().toInt() }
        compilerOptions { jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11) }
        withHostTest {}
    }

    val xcframework = XCFramework("ConnectionCore")
    listOf(iosArm64(), iosSimulatorArm64(), iosX64()).forEach { target ->
        target.binaries.framework {
            baseName = "ConnectionCore"
            binaryOption("bundleId", "io.github.muktadirsonyy911.connectionbanner.core")
            isStatic = true
            xcframework.add(this)
        }
    }

    sourceSets {
        commonTest {
            kotlin.srcDir(generateSpec)
            dependencies {
                implementation(kotlin("test"))
                implementation(libs.serialization.json)
            }
        }
    }
}

mavenPublishing {
    coordinates(artifactId = "connection-banner-core")
    pom { name.set("Connection Banner core") }
}
