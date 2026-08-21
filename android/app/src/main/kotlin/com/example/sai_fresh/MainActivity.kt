package com.example.sai_online

import android.content.Intent
import android.content.pm.ApplicationInfo
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import android.os.Bundle

class MainActivity: FlutterActivity() {
    private val CHANNEL = "guru/apk_share"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getApkPath" -> {
                        try {
                            val pm = applicationContext.packageManager
                            val appInfo: ApplicationInfo = pm.getApplicationInfo(packageName, 0)
                            val apkPath = appInfo.publicSourceDir
                            result.success(apkPath)
                        } catch (e: Exception) {
                            result.error("ERROR", "Failed to get APK path: ${e.message}", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
