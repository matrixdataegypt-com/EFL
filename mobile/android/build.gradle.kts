allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val customBuildDir = System.getenv("EFL_BUILD_DIR")
val newBuildDir: Directory =
    if (customBuildDir != null && customBuildDir.isNotEmpty())
        rootProject.layout.projectDirectory.dir(customBuildDir)
    else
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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
