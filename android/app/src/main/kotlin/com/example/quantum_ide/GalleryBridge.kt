package com.example.quantum_ide

import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.util.Log
import android.webkit.MimeTypeMap
import androidx.core.content.FileProvider
import java.io.File

/**
 * Native Android bridge for the `com.pocketstrike.app/gallery` channel:
 * - Saves generated / downloaded images into MediaStore (`Pictures/PocketStrike`)
 * - Triggers MediaScanner for manually written files
 * - Shares images via FileProvider + system chooser
 */
object GalleryBridge {
    private const val TAG = "QuantumGalleryBridge"
    private const val ALBUM_NAME = "PocketStrike"

    private fun mimeTypeFor(fileName: String): String {
        val ext = fileName.substringAfterLast('.', "").lowercase()
        return when (ext) {
            "png" -> "image/png"
            "webp" -> "image/webp"
            "gif" -> "image/gif"
            else -> MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext) ?: "image/jpeg"
        }
    }

    @JvmStatic
    fun saveImageToGallery(context: Context, bytes: ByteArray, fileName: String): String? {
        if (bytes.isEmpty()) return null
        val safeName = fileName.replace(Regex("""[^\w.\-]"""), "_").ifBlank {
            "QuantumIDE_${System.currentTimeMillis()}.jpg"
        }
        val mime = mimeTypeFor(safeName)

        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = context.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, safeName)
                put(MediaStore.Images.Media.MIME_TYPE, mime)
                put(
                    MediaStore.Images.Media.RELATIVE_PATH,
                    "${Environment.DIRECTORY_PICTURES}/$ALBUM_NAME",
                )
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
            val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                ?: return null
            try {
                resolver.openOutputStream(uri)?.use { out ->
                    out.write(bytes)
                    out.flush()
                } ?: run {
                    resolver.delete(uri, null, null)
                    return null
                }
                values.clear()
                values.put(MediaStore.Images.Media.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
                uri.toString()
            } catch (e: Exception) {
                Log.e(TAG, "MediaStore save failed for $safeName", e)
                runCatching { resolver.delete(uri, null, null) }
                null
            }
        } else {
            @Suppress("DEPRECATION")
            val picturesDir = Environment.getExternalStoragePublicDirectory(
                Environment.DIRECTORY_PICTURES,
            )
            val albumDir = File(picturesDir, ALBUM_NAME)
            if (!albumDir.exists()) albumDir.mkdirs()
            val outFile = File(albumDir, safeName)
            outFile.writeBytes(bytes)
            MediaScannerConnection.scanFile(
                context,
                arrayOf(outFile.absolutePath),
                arrayOf(mime),
                null,
            )
            outFile.absolutePath
        }
    }

    @JvmStatic
    fun scanFilePath(context: Context, filePath: String): Boolean {
        val file = File(filePath)
        if (!file.exists()) return false
        MediaScannerConnection.scanFile(
            context,
            arrayOf(file.absolutePath),
            arrayOf(mimeTypeFor(file.name)),
            null,
        )
        return true
    }

    @JvmStatic
    fun shareImage(context: Context, filePath: String, text: String?): Boolean {
        val file = File(filePath)
        if (!file.exists()) return false
        val uri = FileProvider.getUriForFile(
            context,
            "${context.packageName}.fileprovider",
            file,
        )
        val shareIntent = Intent(Intent.ACTION_SEND).apply {
            type = mimeTypeFor(file.name)
            putExtra(Intent.EXTRA_STREAM, uri)
            if (!text.isNullOrBlank()) {
                putExtra(Intent.EXTRA_TEXT, text)
            }
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        val chooser = Intent.createChooser(shareIntent, "Поделиться изображением").apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(chooser)
        return true
    }
}
