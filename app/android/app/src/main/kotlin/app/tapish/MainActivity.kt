package app.tapish

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var shared: String? = null
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        keep(intent)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tapish/share").apply {
            setMethodCallHandler { call, result ->
                if (call.method == "take") {
                    result.success(shared)
                    shared = null
                } else {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        keep(intent)
        if (shared != null) channel?.invokeMethod("shared", null)
    }

    private fun keep(from: Intent?) {
        // Opened again from the list of recent apps: that text was taken before.
        if (from == null || from.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        val text = from.getStringExtra(TEXT) ?: return
        // Not again when the screen is made anew.
        from.removeExtra(TEXT)
        shared = text
    }

    companion object {
        const val TEXT = "app.tapish.shared"
    }
}
