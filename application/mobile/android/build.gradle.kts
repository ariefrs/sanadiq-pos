allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

// Paksa semua modul Android (termasuk plugin seperti `jni`) memakai NDK yang
// benar-benar terpasang lengkap di host. `flutter.ndkVersion` (28.2.13676358)
// gagal di-unzip saat build dari WSL karena SDK berada di drive Windows.
// Blok ini WAJIB didaftarkan sebelum `evaluationDependsOn(":app")` di bawah,
// jika tidak Gradle melempar "project is already evaluated".
val pinnedNdkVersion = "27.0.12077973"

subprojects {
    afterEvaluate {
        extensions.findByName("android")?.let { androidExt ->
            runCatching {
                androidExt.javaClass
                    .getMethod("setNdkVersion", String::class.java)
                    .invoke(androidExt, pinnedNdkVersion)
            }
        }
    }
}

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
