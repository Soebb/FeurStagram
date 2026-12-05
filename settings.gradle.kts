pluginManagement {
    includeBuild("build/morphe-sources/morphe-patches-gradle-plugin")
    repositories {
        gradlePluginPortal()
        google()
        mavenCentral()
    }
}

plugins {
    id("app.morphe.patches") version "1.3.2"
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
    repositories {
        google()
        mavenCentral()
        maven {
            url = uri("https://jitpack.io")
            content {
                includeGroup("com.github.MorpheApp.smali")
                includeGroup("com.github.MorpheApp")
                includeGroup("com.github.REAndroid")
            }
        }
    }
}

rootProject.name = "feurstagram-patches"

includeBuild("build/morphe-sources/morphe-patcher") {
    dependencySubstitution {
        substitute(module("app.morphe:morphe-patcher")).using(project(":"))
    }
}

includeBuild("build/morphe-sources/morphe-patches-library") {
    dependencySubstitution {
        substitute(module("app.morphe:morphe-patches-library")).using(project(":patch-library"))
    }
}
