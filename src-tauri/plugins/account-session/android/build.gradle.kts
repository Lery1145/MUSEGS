import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.library")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "id.lery1145.musegs.session"
    compileSdk = 36

    defaultConfig {
        minSdk = 29
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

}

kotlin {
    compilerOptions {
        jvmTarget = JvmTarget.JVM_17
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.appcompat:appcompat:1.7.0")
    implementation("androidx.activity:activity-ktx:1.9.3")
    implementation("androidx.browser:browser:1.8.0")
    implementation("androidx.webkit:webkit:1.18.0")
    implementation("com.journeyapps:zxing-android-embedded:4.3.0")
    implementation(project(":tauri-android"))
    // Mesin OpenVPN3 tertanam (Apache-2.0, Maven Central) untuk VPN
    // bawaan MUSEGS. Versi dipin sesuai artefak yang diverifikasi.
    implementation("io.github.tim06:openvpn:1.1.3")
    implementation("io.github.tim06:basevpnprotocols:1.1.1")
    implementation("io.github.tim06:vpnprotocolsnotification:1.1.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.6.4")
}
