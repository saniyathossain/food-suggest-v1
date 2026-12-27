package com.pathya.pathya

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var guard: Guard? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        guard = Guard(this, flutterEngine.dartExecutor.binaryMessenger)
        // lib/infra/awake.dart: the screen stays on in cook mode
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pathya/awake").setMethodCallHandler { call, answer ->
            val screen = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
            if (call.arguments == true) window.addFlags(screen) else window.clearFlags(screen)
            answer.success(null)
        }
        // lib/infra/opener.dart: only web pages, and only over https
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pathya/opener").setMethodCallHandler { call, answer ->
            val address = (call.arguments as? String)?.let(Uri::parse)
            if (call.method != "open" || address?.scheme != "https") {
                answer.success(false)
            } else {
                answer.success(show(address))
            }
        }
    }

    /**
     * The list of open apps keeps a picture of the last screen, and a plan shows somebody's health. Newer phones leave the picture out when asked; on
     * older ones the window is secret while nobody looks at it, so that a person can still take a picture of their own plan.
     */
    override fun onCreate(saved: Bundle?) {
        super.onCreate(saved)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) setRecentsScreenshotEnabled(false)
    }

    override fun onPause() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    @Deprecated("the only way an older phone tells the answer to its own question")
    override fun onActivityResult(asked: Int, result: Int, about: Intent?) {
        if (asked == Guard.ASKED) guard?.finish(result == RESULT_OK) else @Suppress("DEPRECATION") super.onActivityResult(asked, result, about)
    }

    private fun show(address: Uri): Boolean = try {
        startActivity(Intent(Intent.ACTION_VIEW, address))
        true
    } catch (_: ActivityNotFoundException) {
        false
    }
}
