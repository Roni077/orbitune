buildscript {
    extra.set("kotlin_version", "2.3.20")
    repositories {
        google()
        mavenCentral()
    }

    dependencies {
        classpath("com.android.tools.build:gradle:9.0.1")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:2.3.20")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

allprojects {
    layout.buildDirectory.set(rootDir.resolve("../build/${project.name}"))
}
subprojects {
    if (name != "app") {
        afterEvaluate {
            when (val ext = extensions.findByName("android")) {
                is com.android.build.api.dsl.LibraryExtension -> ext.ndkVersion = "29.0.14206865"
                is com.android.build.gradle.BaseExtension -> ext.ndkVersion = "29.0.14206865"
            }
        }
    }
    project.evaluationDependsOn(":app")
}

tasks.register("clean", Delete::class) {
    delete(rootProject.layout.buildDirectory)
}