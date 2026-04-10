// Top-level build file where you can add configuration options common to all sub-projects/modules.

plugins {
    id "com.android.application" version "8.1.0" apply false
    id "com.android.library" version "8.1.0" apply false
    id "dev.flutter.flutter-gradle-plugin" version "1.0.0" apply false
    id "org.jetbrains.kotlin.android" version "1.8.22" apply false
}

// ✅ SOLUCIÓN: Task global para configurar Kotlin correctamente
subprojects {
    afterEvaluate { project ->
        if (project.plugins.hasPlugin('org.jetbrains.kotlin.android') ||
            project.plugins.hasPlugin('kotlin-android') ||
            project.name == 'app') {
            
            project.extensions.findByName('kotlin')?.sourceSets {
                main.kotlin.srcDirs += 'src/main/kotlin'
            }
        }
    }
}

// ✅ Configuración de compilador Kotlin a nivel global
tasks.withType(org.jetbrains.kotlin.gradle.tasks.KotlinCompile).configureEach {
    kotlinOptions {
        jvmTarget = "11"  // Compatible con Flutter actual
    }
}