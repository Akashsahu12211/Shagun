package com.shagun.shagun

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var saveResult: MethodChannel.Result? = null
    private var imageBytes: ByteArray? = null
    private val saveRequest = 4071

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "shagun/qr_card").setMethodCallHandler { call, result ->
            if (call.method != "save") {
                result.notImplemented()
            } else if (saveResult != null) {
                result.error("busy", "A save is already in progress", null)
            } else {
                val bytes = call.argument<ByteArray>("bytes")
                if (bytes == null || bytes.isEmpty()) {
                    result.error("invalid_image", "The image is empty", null)
                } else {
                    imageBytes = bytes
                    saveResult = result
                    try {
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "image/png"
                            putExtra(Intent.EXTRA_TITLE, call.argument<String>("filename") ?: "Shagun-QR.png")
                        }
                        startActivityForResult(intent, saveRequest)
                    } catch (e: Exception) {
                        imageBytes = null
                        saveResult = null
                        result.error("save_unavailable", "Unable to open the save dialog", null)
                    }
                }
            }
        }
    }

    @Deprecated("Used for the Android document picker")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != saveRequest) return
        val result = saveResult ?: return
        val bytes = imageBytes
        saveResult = null
        imageBytes = null
        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            result.success(false)
            return
        }
        try {
            val stream = contentResolver.openOutputStream(data.data!!)
                ?: throw IllegalStateException("Could not open the selected file")
            stream.use { it.write(bytes ?: throw IllegalStateException("Image unavailable")) }
            result.success(true)
        } catch (e: Exception) {
            result.error("save_failed", "Unable to save the image", null)
        }
    }
}
