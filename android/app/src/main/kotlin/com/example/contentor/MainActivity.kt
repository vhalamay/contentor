package com.example.contentor

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private var directoryPicker: MethodChannel.Result? = null
    private val directoryRequest = 6071
    private var imagePicker: MethodChannel.Result? = null
    private val imageRequest = 6072

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "contentor/export_directory")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickDirectory" -> pickDirectory(result)
                    "pickImage" -> pickImage(call.arguments as? String, result)
                    "writeImage" -> {
                        val directory = call.argument<String>("directory")
                        val name = call.argument<String>("name")
                        val bytes = call.argument<ByteArray>("bytes")
                        if (directory == null || name == null || bytes == null) {
                            result.error("invalid_arguments", "Missing export data.", null)
                        } else {
                            thread {
                                try {
                                    writeImage(Uri.parse(directory), name, bytes)
                                    result.success(null)
                                } catch (error: Exception) {
                                    result.error("export_failed", error.message, null)
                                }
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun pickImage(initialUri: String?, result: MethodChannel.Result) {
        if (imagePicker != null) {
            result.error("picker_busy", "The image picker is already open.", null)
            return
        }
        imagePicker = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "image/*"
            putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("image/png", "image/jpeg", "image/webp"))
            if (initialUri != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                putExtra(DocumentsContract.EXTRA_INITIAL_URI, Uri.parse(initialUri))
            }
        }
        try {
            startActivityForResult(intent, imageRequest)
        } catch (error: Exception) {
            imagePicker = null
            result.error("picker_failed", error.message, null)
        }
    }

    @Suppress("DEPRECATION")
    private fun pickDirectory(result: MethodChannel.Result) {
        if (directoryPicker != null) {
            result.error("picker_busy", "The export folder picker is already open.", null)
            return
        }
        directoryPicker = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
        )
        try {
            startActivityForResult(intent, directoryRequest)
        } catch (error: Exception) {
            directoryPicker = null
            result.error("picker_failed", error.message, null)
        }
    }

    @Deprecated("Uses the activity result API provided by FlutterActivity.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == imageRequest) {
            val result = imagePicker ?: return
            imagePicker = null
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null) {
                result.success(null)
                return
            }
            thread {
                try {
                    result.success(readPickedImage(uri))
                } catch (error: Exception) {
                    result.error("read_failed", error.message, null)
                }
            }
            return
        }
        if (requestCode != directoryRequest) return
        val result = directoryPicker ?: return
        directoryPicker = null
        if (resultCode != Activity.RESULT_OK || data == null) {
            result.success(null)
            return
        }
        val tree = data.data
        if (tree == null) {
            result.success(null)
            return
        }
        try {
            val flags = data.flags and
                (Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            contentResolver.takePersistableUriPermission(tree, flags)
            result.success(tree.toString())
        } catch (error: Exception) {
            result.error("permission_failed", error.message, null)
        }
    }

    private fun readPickedImage(uri: Uri): Map<String, Any?> {
        val name = contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null }
            ?: throw IOException("Could not read the image name.")
        val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
            ?: throw IOException("Could not open the selected image.")
        return mapOf("name" to name, "bytes" to bytes, "directory" to imageParent(uri))
    }

    private fun imageParent(uri: Uri): String? {
        val authority = uri.authority ?: return null
        if (authority != "com.android.externalstorage.documents" &&
            authority != "com.android.providers.downloads.documents"
        ) return null
        if (!DocumentsContract.isDocumentUri(this, uri)) return null
        val id = DocumentsContract.getDocumentId(uri)
        val rootSeparator = id.indexOf(':')
        if (rootSeparator < 0) return null
        if (authority == "com.android.providers.downloads.documents" &&
            !id.startsWith("raw:/")
        ) return null
        val slash = id.lastIndexOf('/')
        if (authority == "com.android.providers.downloads.documents" && slash <= rootSeparator + 1) {
            return null
        }
        val parentEnd = if (slash > rootSeparator) slash else rootSeparator + 1
        return DocumentsContract.buildDocumentUri(authority, id.substring(0, parentEnd)).toString()
    }

    private fun writeImage(tree: Uri, name: String, bytes: ByteArray) {
        val folder = DocumentsContract.buildDocumentUriUsingTree(
            tree, DocumentsContract.getTreeDocumentId(tree)
        )
        val image = DocumentsContract.createDocument(contentResolver, folder, "image/png", name)
            ?: throw IOException("Could not create an image in the export folder.")
        try {
            val stream = contentResolver.openOutputStream(image)
                ?: throw IOException("Could not open the exported image.")
            stream.use { it.write(bytes) }
        } catch (error: Exception) {
            runCatching { DocumentsContract.deleteDocument(contentResolver, image) }
            throw error
        }
    }
}
