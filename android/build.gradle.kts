// 1. Sab se pehle plugins define hote hain jo aapke settings.gradle se match karte hain
plugins {
    id("com.android.application") version "8.11.1" apply false
    id("com.google.gms.google-services") version "4.4.4" apply false
    id("org.jetbrains.kotlin.android") version "2.2.20" apply false
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// 2. Build directory ka setup (jo aapke code mein tha)
val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

// 3. Clean task ka setup
tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}