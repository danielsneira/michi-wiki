package com.danielsneira.michi_wiki

import android.content.Context
import android.os.PowerManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // The one native bridge of the app: the device power-save state.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.danielsneira/michi_wiki"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isPowerSaveMode" -> {
                    val powerManager =
                        getSystemService(Context.POWER_SERVICE) as PowerManager
                    result.success(powerManager.isPowerSaveMode)
                }
                else -> result.notImplemented()
            }
        }
    }
}
