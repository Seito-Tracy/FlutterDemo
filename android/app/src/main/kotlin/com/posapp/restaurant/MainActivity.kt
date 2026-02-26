package com.posapp.restaurant

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.io.InputStream

class MainActivity : FlutterActivity() {
    private val CHANNEL = "file_manager_service"
    private val FILE_PICKER_REQUEST = 1001
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "pickAndCopyFile" -> {
                    pendingResult = result
                    try {
                        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                            type = "*/*"
                            addCategory(Intent.CATEGORY_OPENABLE)
                            putExtra(Intent.EXTRA_MIME_TYPES, arrayOf(
                                "application/x-sqlite3",
                                "application/vnd.sqlite3",
                                "application/octet-stream",
                                "*/*"
                            ))
                        }
                        startActivityForResult(Intent.createChooser(intent, "选择SQLite数据库文件"), FILE_PICKER_REQUEST)
                    } catch (e: Exception) {
                        pendingResult?.error("ERROR", "无法打开文件选择器: ${e.message}", null)
                        pendingResult = null
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        
        if (requestCode == FILE_PICKER_REQUEST) {
            if (resultCode == Activity.RESULT_OK && data != null) {
                val uri = data.data
                if (uri != null) {
                    try {
                        val copiedPath = copyFileToAppDirectory(uri)
                        pendingResult?.success(copiedPath)
                    } catch (e: Exception) {
                        pendingResult?.error("COPY_ERROR", "复制文件失败: ${e.message}", null)
                    }
                } else {
                    pendingResult?.error("NO_FILE", "未选择文件", null)
                }
            } else {
                pendingResult?.success(null) // 用户取消选择
            }
            pendingResult = null
        }
    }

    private fun copyFileToAppDirectory(uri: Uri): String {
        val contentResolver = contentResolver
        val cursor = contentResolver.query(uri, null, null, null, null)
        
        var fileName = "database_${System.currentTimeMillis()}.db"
        cursor?.use {
            if (it.moveToFirst()) {
                val nameIndex = it.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (nameIndex != -1) {
                    fileName = it.getString(nameIndex) ?: fileName
                }
            }
        }

        // 创建应用数据库目录
        val dbDir = File(filesDir, "databases")
        if (!dbDir.exists()) {
            dbDir.mkdirs()
        }

        // 生成唯一文件名
        val timestamp = System.currentTimeMillis()
        val fileExtension = fileName.substringAfterLast(".", "db")
        val baseName = fileName.substringBeforeLast(".")
        val uniqueFileName = "${baseName}_${timestamp}.${fileExtension}"
        
        val targetFile = File(dbDir, uniqueFileName)

        // 复制文件
        contentResolver.openInputStream(uri)?.use { inputStream ->
            FileOutputStream(targetFile).use { outputStream ->
                inputStream.copyTo(outputStream)
            }
        }

        return targetFile.absolutePath
    }
}
