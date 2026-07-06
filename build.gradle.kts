plugins {
    kotlin("jvm") version "2.4.0"
    kotlin("plugin.serialization") version "2.4.0"
}

repositories {
    mavenCentral()
}

dependencies {
    implementation("org.jetbrains.kotlin:kotlin-stdlib:2.4.0")
    implementation("org.jetbrains.kotlin:kotlin-reflect:2.4.0")
    
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-core:1.11.0")
    implementation("org.jetbrains.kotlinx:kotlinx-datetime:0.8.0")
    
    implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:1.11.0")
    
    implementation("io.ktor:ktor-client-core:3.5.1")
    implementation("io.ktor:ktor-server-core:3.5.1")
    
    implementation("org.slf4j:slf4j-nop:2.0.18")
}

tasks.register<Copy>("copyAllJars") {
    doFirst {
        delete(layout.projectDirectory.dir("archives/jars"))
    }
    from(configurations.runtimeClasspath)
    into(layout.projectDirectory.dir("archives/jars"))
}