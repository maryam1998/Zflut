plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

// شماره‌ی نسخه از VERSION_CODE (ورک‌فلو: شماره‌ی اجرا)؛ اگه نبود، از pubspec
val envVersionCode: Int? = System.getenv("VERSION_CODE")?.toIntOrNull()
// ✅ versionCode همیشه صعودی (دقیقه از 1970) تا آپدیت روی نسخه‌ی نصب‌شده هیچ‌وقت به‌خاطر «versionCode پایین‌تر» رد نشود.
//    (قبلاً فقط شماره‌ی اجرای ورک‌فلو بود؛ اگر ریپو/ورک‌فلو عوض می‌شد شماره کوچک‌تر می‌شد و نصبِ آپدیت شکست می‌خورد.)
val timeVersionCode: Int = (System.currentTimeMillis() / 60000L).toInt()
val appVersionCode: Int = maxOf(envVersionCode ?: 0, timeVersionCode)

android {
    namespace = "com.linglearn.app"
    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.linglearn.app"
        minSdk = 29
        targetSdk = 36
        versionCode = appVersionCode
        versionName = "1.0.$appVersionCode"

        // 🔤 مدل‌های OCR از Release همین ریپو دانلود می‌شوند (GITHUB_REPOSITORY را Actions خودش می‌دهد)
        buildConfigField("String", "OCR_MODEL_BASE",
            "\"https://github.com/shmra/modow/releases/download/ocr-models-v1/\"")

        // 🌐 آدرسِ جایگزینِ بک‌اند (خالی = پیش‌فرضِ BackendConfig.java). همان متغیری که به --dart-define داده می‌شود.
        val backendOverride = System.getenv("BACKEND_BASE_URL")?.trim().orEmpty()
        require(backendOverride.isEmpty() || Regex("https://[A-Za-z0-9.-]+").matches(backendOverride)) {
            "BACKEND_BASE_URL باید به شکلِ https://host و بدونِ / آخر باشد"
        }
        buildConfigField("String", "BACKEND_BASE_URL", "\"$backendOverride\"")

        // 🛒 پلاگین‌های myket_iap و flutter_poolakey در همه‌ی flavorها کامپایل می‌شوند؛
        //    placeholderهای مایکت باید همیشه مقدار داشته باشند (پیش‌فرض = مایکت). bazaar آن‌ها را override می‌کند.
        manifestPlaceholders.putAll(
            mapOf(
                "marketApplicationId" to "ir.mservices.market",
                "marketBindAddress" to "ir.mservices.market.InAppBillingService.BIND",
                "marketPermission" to "ir.mservices.market.BILLING"
            )
        )

        // معماری‌ها: دستیِ abiFilters نداریم؛ از روشِ استانداردِ Flutter استفاده می‌شه:
        //   flutter build ... --target-platform android-arm64   (ورک‌فلو: build-apk.yml)
    }

    buildFeatures {
        buildConfig = true
    }

    testOptions {
        // تست‌های JVM (مثلاً LiveTranslatorMultiTest): Log.d و مشابه‌ها به‌جای خطا مقدارِ پیش‌فرض برگردانند
        unitTests.isReturnDefaultValues = true
    }

    // store = گوگل‌پلی (بدون فروشِ درون‌برنامه‌ای) | bazaar = کافه‌بازار | myket = مایکت
    flavorDimensions += "dist"
    productFlavors {
        create("store") { dimension = "dist" }
        create("bazaar") {
            dimension = "dist"
            manifestPlaceholders.putAll(
                mapOf(
                    "marketApplicationId" to "com.farsitel.bazaar",
                    "marketBindAddress" to "ir.cafebazaar.pardakht.InAppBillingService.BIND",
                    "marketPermission" to "com.farsitel.bazaar.permission.PAY_THROUGH_BAZAAR"
                )
            )
        }
        create("myket") {
            dimension = "dist"
            manifestPlaceholders.putAll(
                mapOf(
                    "marketApplicationId" to "ir.mservices.market",
                    "marketBindAddress" to "ir.mservices.market.InAppBillingService.BIND",
                    "marketPermission" to "ir.mservices.market.BILLING"
                )
            )
        }
    }

    // امضا با کلید اختصاصی؛ اگه فایل کلید نبود (بیلد لوکال) با debug امضا می‌شه
    val keystoreFile = file("release-key.jks")
    signingConfigs {
        if (keystoreFile.exists()) {
            create("release") {
                storeFile = keystoreFile
                storePassword = System.getenv("KEYSTORE_PASSWORD")
                keyAlias = System.getenv("KEY_ALIAS")
                keyPassword = System.getenv("KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // ✅ در CI اگر کلید نبود، بیلد شکست بخورد؛ نه اینکه با کلیدِ debugِ تصادفی امضا شود
            //    (کلیدِ debug در هر اجرا فرق می‌کند و باعث می‌شد «آپدیت» نصب نشود و مجبور شوی حذف کنی).
            if (!keystoreFile.exists() && System.getenv("CI") != null) {
                throw GradleException("release-key.jks پیدا نشد؛ KEYSTORE_BASE64 را در Secrets بررسی کن.")
            }
            signingConfig = if (keystoreFile.exists()) signingConfigs.getByName("release")
                            else signingConfigs.getByName("debug")
            // R8: حذفِ کدِ بلااستفاده + حذفِ منابعِ بلااستفاده
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    packaging {
        // فقط وقتی با فلگِ استانداردِ Flutter «--target-platform android-arm64» بیلد می‌شه:
        // .so های ۳۲بیتی/x86 که کتابخانه‌های دیگر (Sherpa AAR، ML Kit) با خودشون میارن هم حذف می‌شن.
        // (بیلدِ دیباگ/امولاتور بدونِ این فلگ دست‌نخورده می‌مونه.)
        val targetPlatform = (project.findProperty("target-platform") as String?) ?: ""
        if (targetPlatform == "android-arm64") {
            jniLibs {
                excludes += listOf(
                    "lib/armeabi-v7a/**", "lib/x86/**", "lib/x86_64/**"
                )
            }
        }
        // Sherpa و Vosk هر دو ممکنه libc++_shared.so بیاورند؛ اولی برداشته شود تا بیلد روی تکراری نشکند
        jniLibs {
            // libonnxruntime.so هم در Sherpa 1.13.4 است و هم در onnxruntime-android (هر دو 1.27.0): فقط یکی بماند.
            // ⚠️ pickFirsts بر excludes اولویت دارد؛ پس در بیلدِ arm64 فقط مسیرِ arm64 را بگیرد،
            //    وگرنه نسخه‌های armeabi-v7a و x86_64 هم داخلِ خروجی می‌مانند.
            val abiGlob = if (targetPlatform == "android-arm64") "lib/arm64-v8a" else "**"
            pickFirsts += listOf("$abiGlob/libc++_shared.so", "$abiGlob/libonnxruntime.so")
        }
        resources {
            excludes += listOf(
                "META-INF/DEPENDENCIES", "META-INF/LICENSE", "META-INF/LICENSE.txt",
                "META-INF/NOTICE", "META-INF/NOTICE.txt",
                "META-INF/versions/9/OSGI-INF/MANIFEST.MF"
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Sherpa-ONNX (فایل AAR توسط ورک‌فلو داخل android/app/libs دانلود می‌شه)
    implementation(fileTree(mapOf("dir" to "libs", "include" to listOf("*.jar", "*.aar"))))

    implementation("androidx.core:core:1.13.1")
    implementation("com.squareup.okhttp3:okhttp:4.12.0")
    // باز کردنِ آرشیوِ tar.bz2 مدلِ Lip Sync
    implementation("org.apache.commons:commons-compress:1.21")
    // Vosk (Apache-2.0): موتورِ «سرعت بالا» برای فرانسوی/آلمانی/اسپانیایی (بسته‌ی مدل داخل APK نیست؛ کاربر دانلود می‌کند)
    implementation("com.alphacephei:vosk-android:0.3.75")
    implementation("com.google.mlkit:translate:17.0.3")
    implementation("com.google.mlkit:text-recognition:16.0.1")             // OCR لاتین
    implementation("com.google.mlkit:text-recognition-devanagari:16.0.1")  // OCR هندی

    // PaddleOCR (فارسی/عربی/کردی/چینی/ژاپنی/کره‌ای). نسخه باید با ONNX Runtimeِ داخلِ Sherpa یکی بماند.
    implementation("com.microsoft.onnxruntime:onnxruntime-android:1.27.0")

    // تست‌های JVM
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20231013")   // org.json واقعی (نسخه‌ی stub اندروید در JVM کار نمی‌کند)
}

// 🛒 مایکت (ir.myket:billing) و Poolakey هر دو کلاسِ com.android.vending.billing.IInAppBillingService را دارند
//    → «Duplicate class» در R8. هر flavor فقط کتابخانه‌ی مارکتِ خودش را نگه می‌دارد:
//    bazaar = Poolakey | myket و store = مایکت (پیش‌فرض)
configurations.configureEach {
    val n = name.lowercase()
    if (n.startsWith("bazaar")) {
        exclude(group = "ir.myket", module = "billing")
    } else if (n.startsWith("myket") || n.startsWith("store")) {
        exclude(group = "com.github.cafebazaar.Poolakey", module = "poolakey")
    }
}
