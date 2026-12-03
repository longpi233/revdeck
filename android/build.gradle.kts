allprojects {
    repositories {
        // Alibaba Cloud mirrors first; keep the official repositories as fallback.
        maven { url = uri("https://maven.aliyun.com/repository/google") }
        maven { url = uri("https://maven.aliyun.com/repository/public") }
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
}
subprojects {
    project.evaluationDependsOn(":app")
}

if (System.getProperty("os.name").startsWith("Windows", ignoreCase = true)) {
    gradle.projectsEvaluated {
        // API 24's DataStore path relies on File.renameTo replacing the target.
        // On a Windows JVM, Robolectric needs the API 26+ file-move path.
        val config = files("test-config/robolectric-windows")
        findProject(":shared_preferences_android")
            ?.tasks?.withType<Test>()?.configureEach {
                classpath = config + classpath
            }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
