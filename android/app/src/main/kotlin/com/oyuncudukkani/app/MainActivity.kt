package com.oyuncudukkani.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Oyun Play'de 24 Kas 2026'ya kadar ücretliydi: o tarihten önce kuranlar
        // satın almış sayılır ve reklam görmez (bkz. ReklamServisi.eskiAliciAlgila).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "oyuncudukkani/kurulum")
            .setMethodCallHandler { call, result ->
                if (call.method == "ilkKurulumMs") {
                    try {
                        result.success(packageManager.getPackageInfo(packageName, 0).firstInstallTime)
                    } catch (e: Exception) {
                        result.success(null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
