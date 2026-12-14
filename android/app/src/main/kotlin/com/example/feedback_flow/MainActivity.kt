package com.example.feedback_flow

import android.content.ContentValues
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class MainActivity : FlutterFragmentActivity() {
    private val mediaExecutor: ExecutorService = Executors.newSingleThreadExecutor()
    private var mediaChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        mediaChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            MEDIA_CHANNEL,
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "storeFile" -> handleStoreFile(call, result)
                    "deleteFile" -> handleDeleteFile(call, result)
                    "storeCsv" -> handleStoreCsv(call, result)
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        mediaChannel?.setMethodCallHandler(null)
        mediaChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        mediaExecutor.shutdown()
        super.onDestroy()
    }

    private fun handleStoreFile(call: MethodCall, result: MethodChannel.Result) {
        val sourcePath = call.argument<String>("sourcePath")
        val fileName = call.argument<String>("fileName")
        val mimeType = call.argument<String>("mimeType")
        if (sourcePath.isNullOrBlank() || fileName.isNullOrBlank() || mimeType.isNullOrBlank()) {
            result.error(
                "invalid_arguments",
                "sourcePath, fileName, and mimeType are required.",
                null,
            )
            return
        }

        runMediaOperation(result) {
            storeFile(sourcePath, fileName, mimeType)
        }
    }

    private fun handleStoreCsv(call: MethodCall, result: MethodChannel.Result) {
        val fileName = call.argument<String>("fileName")
        val content = call.argument<ByteArray>("content")
        if (fileName.isNullOrBlank() || content == null) {
            result.error(
                "invalid_arguments",
                "fileName and content are required.",
                null,
            )
            return
        }

        runMediaOperation(result) {
            storeCsv(fileName, content)
        }
    }

    private fun handleDeleteFile(call: MethodCall, result: MethodChannel.Result) {
        val uri = call.argument<String>("uri")
        val location = call.argument<String>("location")
        if (uri.isNullOrBlank() || location.isNullOrBlank()) {
            result.error("invalid_arguments", "uri and location are required.", null)
            return
        }

        runMediaOperation(result) {
            deleteFile(uri, location)
            true
        }
    }

    private fun runMediaOperation(
        result: MethodChannel.Result,
        operation: () -> Any?,
    ) {
        mediaExecutor.execute {
            try {
                val response = operation()
                runOnUiThread { result.success(response) }
            } catch (error: Exception) {
                val details = if (error is ExportCleanupException) {
                    mapOf("cleanupFailed" to true)
                } else {
                    null
                }
                runOnUiThread {
                    result.error(
                        "media_store_error",
                        error.message ?: "The media file operation failed.",
                        details,
                    )
                }
            }
        }
    }

    private fun storeFile(
        sourcePath: String,
        fileName: String,
        mimeType: String,
    ): Map<String, Any?> {
        validateFileName(fileName)
        validateMimeType(mimeType)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                return storeInMediaStore(sourcePath, fileName, mimeType)
            } catch (mediaStoreError: Exception) {
                try {
                    return storeInAppStorage(sourcePath, fileName, mimeType)
                } catch (fallbackError: Exception) {
                    fallbackError.addSuppressed(mediaStoreError)
                    throw fallbackError
                }
            }
        }

        return storeInAppStorage(sourcePath, fileName, mimeType)
    }

    private fun storeInMediaStore(
        sourcePath: String,
        fileName: String,
        mimeType: String,
    ): Map<String, Any?> {
        val resolver = applicationContext.contentResolver
        val collection = MediaStore.Downloads.getContentUri(
            MediaStore.VOLUME_EXTERNAL_PRIMARY,
        )
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
            put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
            put(
                MediaStore.MediaColumns.RELATIVE_PATH,
                "${Environment.DIRECTORY_DOWNLOADS}/$MEDIA_RELATIVE_PATH",
            )
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }

        val uri = resolver.insert(collection, values)
            ?: throw IOException("The Android media store could not create a file.")
        try {
            openSource(sourcePath).use { source ->
                val target = resolver.openOutputStream(uri, "w")
                    ?: throw IOException("The Android media store could not open the new file.")
                target.use {
                    source.copyTo(it)
                    it.flush()
                }
            }

            val publishValues = ContentValues().apply {
                put(MediaStore.MediaColumns.IS_PENDING, 0)
            }
            if (resolver.update(uri, publishValues, null, null) <= 0) {
                throw IOException("The Android media store could not finalize the new file.")
            }

            return mapOf(
                "uri" to uri.toString(),
                "fileName" to (queryDisplayName(uri) ?: fileName),
                "mimeType" to mimeType,
                "location" to "mediaStoreDownloads",
            )
        } catch (error: Exception) {
            runCatching { resolver.delete(uri, null, null) }
            throw error
        }
    }

    private fun storeInAppStorage(
        sourcePath: String,
        fileName: String,
        mimeType: String,
    ): Map<String, Any?> {
        val directory = File(filesDir, MEDIA_PRIVATE_DIRECTORY)
        if (!directory.exists() && !directory.mkdirs()) {
            throw IOException("The app-private media directory could not be created.")
        }

        val target = File(directory, fileName)
        if (target.exists()) {
            throw IOException("A media file with this name already exists.")
        }
        val partial = File(directory, ".$fileName.part")
        if (partial.exists()) {
            partial.delete()
        }

        try {
            openSource(sourcePath).use { source ->
                FileOutputStream(partial).use { output ->
                    source.copyTo(output)
                    output.flush()
                }
            }
            if (!partial.renameTo(target)) {
                throw IOException("The media file could not be finalized.")
            }

            return mapOf(
                "uri" to Uri.fromFile(target).toString(),
                "fileName" to fileName,
                "mimeType" to mimeType,
                "location" to "appPrivate",
            )
        } catch (error: Exception) {
            partial.delete()
            target.delete()
            throw error
        }
    }

    private fun storeCsv(fileName: String, content: ByteArray): Map<String, Any?> {
        validateFileName(fileName)
        validateCsvFileName(fileName)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                return storeCsvInMediaStore(fileName, content)
            } catch (cleanupError: ExportCleanupException) {
                throw cleanupError
            } catch (mediaStoreError: Exception) {
                try {
                    return storeCsvInAppStorage(fileName, content)
                } catch (fallbackError: Exception) {
                    fallbackError.addSuppressed(mediaStoreError)
                    throw fallbackError
                }
            }
        }

        return storeCsvInAppStorage(fileName, content)
    }

    private fun storeCsvInMediaStore(
        fileName: String,
        content: ByteArray,
    ): Map<String, Any?> {
        val resolver = applicationContext.contentResolver
        val collection = MediaStore.Downloads.getContentUri(
            MediaStore.VOLUME_EXTERNAL_PRIMARY,
        )
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
            put(MediaStore.MediaColumns.MIME_TYPE, CSV_MIME_TYPE)
            put(
                MediaStore.MediaColumns.RELATIVE_PATH,
                "${Environment.DIRECTORY_DOWNLOADS}/$EXPORT_RELATIVE_PATH",
            )
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }

        val uri = resolver.insert(collection, values)
            ?: throw IOException("The Android media store could not create the export file.")
        try {
            resolver.openOutputStream(uri, "w")?.use { output ->
                output.write(content)
                output.flush()
            } ?: throw IOException("The Android media store could not open the export file.")

            val publishValues = ContentValues().apply {
                put(MediaStore.MediaColumns.IS_PENDING, 0)
            }
            if (resolver.update(uri, publishValues, null, null) <= 0) {
                throw IOException("The Android media store could not finalize the export file.")
            }

            return mapOf(
                "uri" to uri.toString(),
                "fileName" to (queryDisplayName(uri) ?: fileName),
                "location" to "mediaStoreDownloads",
            )
        } catch (error: Exception) {
            val cleanupSucceeded = try {
                resolver.delete(uri, null, null)
                true
            } catch (_: Exception) {
                false
            }
            if (!cleanupSucceeded) {
                throw ExportCleanupException(
                    "The export failed and the incomplete Downloads file could not be removed.",
                    error,
                )
            }
            throw error
        }
    }

    private fun storeCsvInAppStorage(
        fileName: String,
        content: ByteArray,
    ): Map<String, Any?> {
        val directory = File(filesDir, EXPORT_PRIVATE_DIRECTORY)
        if (!directory.exists() && !directory.mkdirs()) {
            throw IOException("The app-private export directory could not be created.")
        }

        val target = File(directory, fileName)
        if (target.exists()) {
            throw IOException("An export file with this name already exists.")
        }
        val partial = File(directory, ".$fileName.part")
        if (partial.exists()) {
            partial.delete()
        }

        try {
            FileOutputStream(partial).use { output ->
                output.write(content)
                output.flush()
            }
            if (!partial.renameTo(target)) {
                throw IOException("The export file could not be finalized.")
            }

            return mapOf(
                "uri" to Uri.fromFile(target).toString(),
                "fileName" to fileName,
                "location" to "appPrivate",
            )
        } catch (error: Exception) {
            val partialRemoved = !partial.exists() || partial.delete()
            val targetRemoved = !target.exists() || target.delete()
            if (!partialRemoved || !targetRemoved) {
                throw ExportCleanupException(
                    "The export failed and the incomplete app-private file could not be removed.",
                    error,
                )
            }
            throw error
        }
    }

    private fun deleteFile(uriString: String, location: String) {
        when (location) {
            "mediaStoreDownloads" -> {
                val uri = Uri.parse(uriString)
                if (uri.scheme != "content") {
                    throw IllegalArgumentException("The media URI is not a content URI.")
                }
                applicationContext.contentResolver.delete(uri, null, null)
            }

            "appPrivate" -> {
                val uri = Uri.parse(uriString)
                val path = uri.path
                    ?: throw IllegalArgumentException("The app-private media URI has no path.")
                val allowedDirectory = File(filesDir, MEDIA_PRIVATE_DIRECTORY).canonicalFile
                val target = File(path).canonicalFile
                if (target.parentFile != allowedDirectory) {
                    throw SecurityException("The media file is outside app-private storage.")
                }
                if (target.exists() && !target.delete()) {
                    throw IOException("The app-private media file could not be deleted.")
                }
            }

            else -> throw IllegalArgumentException("Unknown media storage location.")
        }
    }

    private fun openSource(sourcePath: String): InputStream {
        val uri = Uri.parse(sourcePath)
        return when (uri.scheme) {
            "content" -> applicationContext.contentResolver.openInputStream(uri)
                ?: throw IOException("The selected media file could not be opened.")

            "file" -> {
                val path = uri.path
                    ?: throw IOException("The selected media file has no path.")
                FileInputStream(File(path))
            }

            else -> FileInputStream(File(sourcePath))
        }
    }

    private fun queryDisplayName(uri: Uri): String? {
        return try {
            applicationContext.contentResolver.query(
                uri,
                arrayOf(OpenableColumns.DISPLAY_NAME),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    cursor.getString(0)
                } else {
                    null
                }
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun validateFileName(fileName: String) {
        if (
            fileName.isBlank() ||
            fileName == "." ||
            fileName == ".." ||
            fileName.contains('/') ||
            fileName.contains('\\')
        ) {
            throw IllegalArgumentException("The media file name is invalid.")
        }
    }

    private fun validateMimeType(mimeType: String) {
        if (!mimeType.startsWith("image/") && !mimeType.startsWith("video/")) {
            throw IllegalArgumentException("The media MIME type is invalid.")
        }
    }

    private fun validateCsvFileName(fileName: String) {
        if (!fileName.lowercase().endsWith(".csv")) {
            throw IllegalArgumentException("The export file name must end with .csv.")
        }
    }

    private class ExportCleanupException(
        message: String,
        cause: Throwable? = null,
    ) : IOException(message, cause)

    companion object {
        private const val MEDIA_CHANNEL = "feedback_flow/media_store"
        private const val MEDIA_RELATIVE_PATH = "FeedbackFlow/Media"
        private const val MEDIA_PRIVATE_DIRECTORY = "feedback_media"
        private const val EXPORT_RELATIVE_PATH = "FeedbackFlow/Exports"
        private const val EXPORT_PRIVATE_DIRECTORY = "feedback_exports"
        private const val CSV_MIME_TYPE = "text/csv"
    }
}
