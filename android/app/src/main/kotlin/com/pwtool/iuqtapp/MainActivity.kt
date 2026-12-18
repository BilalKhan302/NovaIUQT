package com.pwtool.iuqtapp

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CALL_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "arm" -> {
                        val url = call.argument<String>("url")
                        val token = call.argument<String>("token")
                        if (!url.isNullOrEmpty() && !token.isNullOrEmpty()) {
                            startService(
                                Intent(this, CallEndService::class.java).apply {
                                    putExtra(CallEndService.EXTRA_URL, url)
                                    putExtra(CallEndService.EXTRA_TOKEN, token)
                                },
                            )
                        }
                        result.success(null)
                    }
                    "disarm" -> {
                        stopService(Intent(this, CallEndService::class.java))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    companion object {
        private const val CALL_CHANNEL = "com.pwtool.iuqtapp/call_end"
    }
}
