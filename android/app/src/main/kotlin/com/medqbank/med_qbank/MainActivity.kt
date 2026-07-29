package com.medqbank.med_qbank

import android.graphics.Bitmap
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import androidx.annotation.NonNull
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * Offline OCR bridge for PDFs with broken/missing Unicode CMaps. PdfRenderer
 * draws what the user sees; ML Kit Latin OCR returns readable Unicode text.
 */
class MainActivity : FlutterActivity() {
    private val channelName = "com.medqbank/importer"
    private val executor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result -> handleCall(call, result) }
    }

    private fun handleCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "ocrPdf") {
            result.notImplemented()
            return
        }
        val path = call.argument<String>("path")
        if (path.isNullOrBlank()) {
            result.error("invalid_path", "A local PDF path is required.", null)
            return
        }
        executor.execute {
            try {
                val text = recognizePdf(File(path))
                runOnUiThread { result.success(text) }
            } catch (error: Exception) {
                runOnUiThread {
                    result.error("ocr_failed", error.message ?: "On-device PDF OCR failed.", error.stackTraceToString())
                }
            }
        }
    }

    private fun recognizePdf(file: File): String {
        require(file.exists() && file.canRead()) { "The selected PDF is not readable on this device." }
        val output = StringBuilder()
        val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY).use { descriptor ->
            PdfRenderer(descriptor).use { renderer ->
                for (index in 0 until renderer.pageCount) {
                    renderer.openPage(index).use { page ->
                        // 2x render preserves small option and explanation text.
                        val width = page.width * 2
                        val height = page.height * 2
                        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                        bitmap.eraseColor(android.graphics.Color.WHITE)
                        page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                        val pageText = Tasks.await(recognizer.process(InputImage.fromBitmap(bitmap, 0))).text
                        output.append(pageText).append('\n')
                        bitmap.recycle()
                    }
                }
            }
        }
        recognizer.close()
        return output.toString()
    }
}
