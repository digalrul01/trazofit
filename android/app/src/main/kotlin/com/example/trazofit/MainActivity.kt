package com.example.trazofit

import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val INCOMING_CSV_CHANNEL = "com.example.trazofit/incoming_csv"
        private const val SUPABASE_AUTH_SCHEME = "io.supabase.trazofit"
    }

    private var csvChannel: MethodChannel? = null
    private var pendingCsvPayload: Map<String, String>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingCsvPayload = extractCsvFromIntent(intent)

        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            INCOMING_CSV_CHANNEL
        )
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumeInitialCsv" -> {
                    result.success(pendingCsvPayload)
                    pendingCsvPayload = null
                }
                else -> result.notImplemented()
            }
        }
        csvChannel = channel
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val payload = extractCsvFromIntent(intent) ?: return
        val channel = csvChannel
        if (channel != null) {
            channel.invokeMethod("onIncomingCsv", payload)
        } else {
            pendingCsvPayload = payload
        }
    }

    private fun extractCsvFromIntent(intent: Intent?): Map<String, String>? {
        if (intent == null) return null
        return when (intent.action) {
            Intent.ACTION_SEND -> {
                val streamUri = @Suppress("DEPRECATION")
                intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
                if (streamUri != null) {
                    readUriAsCsv(streamUri)
                } else {
                    val sharedText = intent.getStringExtra(Intent.EXTRA_TEXT)
                    if (!sharedText.isNullOrBlank()) {
                        mapOf("csv" to sharedText, "filename" to "")
                    } else {
                        null
                    }
                }
            }
            Intent.ACTION_VIEW -> {
                val dataUri = intent.data ?: return null
                if (dataUri.scheme == SUPABASE_AUTH_SCHEME) return null
                readUriAsCsv(dataUri)
            }
            else -> null
        }
    }

    private fun readUriAsCsv(uri: Uri): Map<String, String>? {
        return try {
            val bytes = when (uri.scheme) {
                "file" -> uri.path?.let { File(it).readBytes() }
                else -> contentResolver.openInputStream(uri)?.use { it.readBytes() }
            } ?: return null

            if (bytes.isEmpty()) return null
            // Preserve leading UTF-8 BOM or raw text; Dart side strips BOM and normalizes CRLF.
            val text = bytes.toString(Charsets.UTF_8)
            val filename = resolveDisplayName(uri)
            mapOf("csv" to text, "filename" to filename)
        } catch (_: Exception) {
            null
        }
    }

    private fun resolveDisplayName(uri: Uri): String {
        if (uri.scheme == "file") {
            return uri.lastPathSegment ?: ""
        }
        return try {
            contentResolver.query(
                uri,
                arrayOf(OpenableColumns.DISPLAY_NAME),
                null,
                null,
                null
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (idx >= 0) cursor.getString(idx) ?: "" else ""
                } else {
                    ""
                }
            } ?: (uri.lastPathSegment ?: "")
        } catch (_: Exception) {
            uri.lastPathSegment ?: ""
        }
    }
}
