package com.example.vrtraining

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channel = "vrtraining/unity"
    private val requestCodeUnity = 61124
    private var pendingResult: MethodChannel.Result? = null
    private var pendingSessionId: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "launchUnity" -> {
                        if (pendingResult != null) {
                            result.error("BUSY", "Unity launch already in progress.", null)
                            return@setMethodCallHandler
                        }
                        val packageName = call.argument<String>("packageName") ?: ""
                        val sessionId = call.argument<String>("sessionId") ?: ""
                        val moduleId = call.argument<String>("moduleId") ?: ""
                        val userId = call.argument<String>("userId") ?: ""
                        if (packageName.isEmpty()) {
                            result.error("CONFIG", "Unity Android package not configured.", null)
                            return@setMethodCallHandler
                        }
                        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
                        if (launchIntent == null) {
                            result.error("NOT_FOUND", "Unity package not installed.", null)
                            return@setMethodCallHandler
                        }
                        launchIntent.putExtra("session_id", sessionId)
                        launchIntent.putExtra("module_id", moduleId)
                        launchIntent.putExtra("user_id", userId)
                        pendingResult = result
                        pendingSessionId = sessionId
                        @Suppress("DEPRECATION")
                        startActivityForResult(launchIntent, requestCodeUnity)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != requestCodeUnity) {
            return
        }
        val callback = pendingResult ?: return
        pendingResult = null
        if (resultCode != Activity.RESULT_OK || data == null) {
            callback.success(null)
            return
        }
        val payload = hashMapOf<String, Any?>()
        payload["session_id"] = data.getStringExtra("session_id") ?: pendingSessionId
        payload["result"] = data.getStringExtra("result") ?: "error"
        payload["score"] = if (data.hasExtra("score")) data.getIntExtra("score", 0) else null
        payload["completion_time_seconds"] =
            if (data.hasExtra("completion_time_seconds")) {
                data.getIntExtra("completion_time_seconds", 0)
            } else {
                null
            }
        callback.success(payload)
    }
}
