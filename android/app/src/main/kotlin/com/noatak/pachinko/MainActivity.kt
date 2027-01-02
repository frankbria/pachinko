package com.noatak.pachinko

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The other side is lib/services/link_opener.dart
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.noatak.pachinko/links")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "open" -> result.success(openLink(call.arguments as String))
                    else -> result.notImplemented()
                }
            }
    }

    /** Hands a web address to the phone's browser. False when nothing opens it. */
    private fun openLink(address: String): Boolean =
        try {
            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(address)))
            true
        } catch (e: ActivityNotFoundException) {
            false
        }
}
