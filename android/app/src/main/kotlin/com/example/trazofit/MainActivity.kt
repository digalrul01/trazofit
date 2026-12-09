package com.example.trazofit

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import java.nio.charset.CodingErrorAction

class MainActivity : FlutterActivity() {
    companion object {
        private const val INCOMING_CSV_CHANNEL = "com.example.trazofit/incoming_csv"
        private const val SUPABASE_AUTH_SCHEME = "io.supabase.trazofit"
    }

    private var csvChannel: MethodChannel? = null
    private var pendingCsvPayload: Map<String, String>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        extractCsvFromIntent(intent)?.let { pendingCsvPayload = it }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        if (pendingCsvPayload == null) {
            pendingCsvPayload = extractCsvFromIntent(intent)
        }

        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            INCOMING_CSV_CHANNEL
        )
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumeInitialCsv" -> {
                    val payload = pendingCsvPayload
                    pendingCsvPayload = null
                    result.success(payload)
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
        pendingCsvPayload = payload
        val channel = csvChannel ?: return
        channel.invokeMethod(
            "onIncomingCsv",
            payload,
            object : MethodChannel.Result {
                override fun success(result: Any?) {
                    pendingCsvPayload = null
                }

                override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                    // Retain pendingCsvPayload so Flutter can still consume it via consumeInitialCsv.
                }

                override fun notImplemented() {
                    // Retain pendingCsvPayload until handler is ready.
                }
            }
        )
    }

    private fun extractCsvFromIntent(intent: Intent?): Map<String, String>? {
        if (intent == null) return null
        return when (intent.action) {
            Intent.ACTION_SEND -> {
                val streamUri = @Suppress("DEPRECATION")
                intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
                    ?: intent.clipData?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.uri
                if (streamUri != null) {
                    readUriAsCsv(streamUri)
                } else {
                    val sharedText = intent.getStringExtra(Intent.EXTRA_TEXT)?.trim()
                    if (sharedText.isNullOrEmpty()) {
                        null
                    } else if (sharedText.startsWith("content://") || sharedText.startsWith("file://")) {
                        readUriAsCsv(Uri.parse(sharedText))
                    } else {
                        mapOf("csv" to sharedText, "filename" to "")
                    }
                }
            }
            Intent.ACTION_SEND_MULTIPLE -> {
                val streamList = @Suppress("DEPRECATION")
                intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)
                val firstUri = streamList?.firstOrNull()
                    ?: intent.clipData?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.uri
                firstUri?.let { readUriAsCsv(it) }
            }
            Intent.ACTION_VIEW -> {
                val dataUri = intent.data
                    ?: intent.clipData?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.uri
                    ?: return null
                if (dataUri.scheme == SUPABASE_AUTH_SCHEME) return null
                readUriAsCsv(dataUri)
            }
            else -> null
        }
    }

    private fun readUriAsCsv(uri: Uri): Map<String, String>? {
        return try {
            val rawBytes = when (uri.scheme) {
                "file" -> uri.path?.let { File(it).readBytes() }
                else -> contentResolver.openInputStream(uri)?.use { it.readBytes() }
            } ?: return null

            if (rawBytes.isEmpty()) return null
            val text = when {
                rawBytes.size >= 2 &&
                    rawBytes[0] == 0xFF.toByte() &&
                    rawBytes[1] == 0xFE.toByte() -> {
                    String(rawBytes.copyOfRange(2, rawBytes.size), Charsets.UTF_16LE)
                }
                rawBytes.size >= 2 &&
                    rawBytes[0] == 0xFE.toByte() &&
                    rawBytes[1] == 0xFF.toByte() -> {
                    String(rawBytes.copyOfRange(2, rawBytes.size), Charsets.UTF_16BE)
                }
                else -> {
                    val bytes = if (rawBytes.size >= 3 &&
                        rawBytes[0] == 0xEF.toByte() &&
                        rawBytes[1] == 0xBB.toByte() &&
                        rawBytes[2] == 0xBF.toByte()
                    ) {
                        rawBytes.copyOfRange(3, rawBytes.size)
                    } else {
                        rawBytes
                    }

                    try {
                        Charsets.UTF_8.newDecoder()
                            .onMalformedInput(CodingErrorAction.REPORT)
                            .onUnmappableCharacter(CodingErrorAction.REPORT)
                            .decode(ByteBuffer.wrap(bytes))
                            .toString()
                    } catch (_: Exception) {
                        String(bytes, Charsets.ISO_8859_1)
                    }
                }
            }.replace("\u0000", "")
            if (text.isBlank()) return null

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
