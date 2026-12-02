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

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)

    // file_picker 11.x skips org.jetbrains.kotlin.android and kotlinOptions on
    // AGP 9+, assuming android.builtInKotlin=true. When builtInKotlin=false is
    // required by other plugins, ensure Kotlin + JVM 17 target are applied.
    plugins.withId("com.android.library") {
        if (name == "file_picker" &&
            !plugins.hasPlugin("org.jetbrains.kotlin.android") &&
            !plugins.hasPlugin("com.android.built-in-kotlin")
        ) {
            apply(plugin = "org.jetbrains.kotlin.android")
            tasks.withType(org.jetbrains.kotlin.gradle.tasks.KotlinJvmCompile::class.java)
                .configureEach {
                    compilerOptions {
                        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
                    }
                }
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
