plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "kr.regionradio"
    compileSdk = 34

    defaultConfig {
        applicationId = "kr.regionradio"
        minSdk = 26
        targetSdk = 34
        // 빌드할 때마다 번호가 올라가야 기존 앱 위에 덮어 설치된다
        versionCode = 100 + (System.getenv("GITHUB_RUN_NUMBER")?.toIntOrNull() ?: 0)
        versionName = "0.7"
    }
    // 매번 같은 서명을 쓰도록 고정한다. 서명이 같아야 지우지 않고 덮어 설치할 수 있다.
    signingConfigs {
        getByName("debug") {
            storeFile = file("regionradio.keystore")
            storePassword = "regionradio"
            keyAlias = "regionradio"
            keyPassword = "regionradio"
            enableV1Signing = true
            enableV2Signing = true
        }
    }
    buildTypes {
        getByName("debug") {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.13.1")
    implementation("androidx.media3:media3-exoplayer:1.4.1")
    implementation("androidx.media3:media3-exoplayer-hls:1.4.1")
    implementation("androidx.media3:media3-session:1.4.1")
    implementation("com.google.guava:guava:33.2.1-android")
}
