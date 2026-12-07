package com.zero.vee

import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.Settings
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup
import androidx.annotation.NonNull
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val CHANNEL = "install_channel"
        private const val GALLERY_CHANNEL = "com.zero.vee/gallery"
        private const val FORM_CHANNEL = "com.zero.vee/form"
    }

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler {
            call, result -> when (call.method) {
                "installApk" -> {
                    val apkPath: String? = call.argument("path")
                    val showPermissionRequest: Boolean? = call.argument("showPermissionRequest")
                    if (apkPath != null) {
                        installApk(apkPath, showPermissionRequest ?: true, result)
                    } else {
                        result.error("PATH_INVALID", "Apk path is null", null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            GALLERY_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "saveVideo" -> {
                    val path: String? = call.argument("path")
                    val name: String? = call.argument("name")
                    if (path.isNullOrBlank()) {
                        result.error("PATH_INVALID", "视频路径为空", null)
                    } else {
                        saveVideoToGallery(path, name ?: "video.mp4", result)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            FORM_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isTelevision" -> result.success(isTelevisionDevice())
                else -> result.notImplemented()
            }
        }
    }

    override fun onResume() {
        super.onResume()
        if (isTelevisionDevice()) {
            window.decorView.post { ensureFlutterKeyFocus() }
        }
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus && isTelevisionDevice()) {
            window.decorView.post { ensureFlutterKeyFocus() }
        }
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (isTelevisionDevice()) ensureFlutterKeyFocus()
        return super.dispatchKeyEvent(event)
    }

    /// 电视没有触摸时，FlutterView 不在焦点上，方向键会被系统吃掉。
    private fun ensureFlutterKeyFocus() {
        val flutterView = findFlutterView(window.decorView) ?: return
        flutterView.isFocusable = true
        flutterView.isFocusableInTouchMode = false
        flutterView.isClickable = true
        if (!flutterView.hasFocus()) {
            flutterView.requestFocus()
        }
    }

    private fun findFlutterView(view: View): FlutterView? {
        if (view is FlutterView) return view
        if (view is ViewGroup) {
            for (i in 0 until view.childCount) {
                findFlutterView(view.getChildAt(i))?.let { return it }
            }
        }
        return null
    }

    private val television: Boolean by lazy { detectTelevision() }

    private fun isTelevisionDevice(): Boolean = television

    private fun detectTelevision(): Boolean {
        val uiMode = resources.configuration.uiMode and Configuration.UI_MODE_TYPE_MASK
        val television = uiMode == Configuration.UI_MODE_TYPE_TELEVISION
        val leanback = packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK) ||
            packageManager.hasSystemFeature("android.software.leanback_only")
        val touch = packageManager.hasSystemFeature(PackageManager.FEATURE_TOUCHSCREEN)
        val brand = "${Build.MANUFACTURER} ${Build.BRAND} ${Build.MODEL}".lowercase()
        val projectorBrand = listOf(
            "xgimi", "zimi", "dangbei", "formovie", "jmgo", "wanbo",
        ).any { brand.contains(it) }
        return television || leanback || !touch || projectorBrand
    }

    private fun saveVideoToGallery(
        path: String,
        displayName: String,
        result: MethodChannel.Result,
    ) {
        Thread {
            val outcome = try {
                writeVideoToGallery(path, displayName)
            } catch (error: Exception) {
                GalleryWrite("SAVE_FAILED", error.message ?: "写入相册失败")
            }
            runOnUiThread {
                if (outcome == null) {
                    result.success(true)
                } else {
                    result.error(outcome.code, outcome.message, null)
                }
            }
        }.start()
    }

    private fun writeVideoToGallery(path: String, displayName: String): GalleryWrite? {
        val source = File(path)
        if (!source.exists() || source.length() == 0L) {
            return GalleryWrite("FILE_NOT_FOUND", "视频文件不存在")
        }
        val safeName = displayName.replace(Regex("[\\\\/:*?\"<>|\\n\\r]"), " ").trim()
            .ifBlank { "video.mp4" }
            .let { if (it.endsWith(".mp4", ignoreCase = true)) it else "$it.mp4" }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Video.Media.DISPLAY_NAME, safeName)
                    put(MediaStore.Video.Media.MIME_TYPE, "video/mp4")
                    put(
                        MediaStore.Video.Media.RELATIVE_PATH,
                        "${Environment.DIRECTORY_MOVIES}/Vee",
                    )
                    put(MediaStore.Video.Media.IS_PENDING, 1)
                }
                val collection = MediaStore.Video.Media.getContentUri(
                    MediaStore.VOLUME_EXTERNAL_PRIMARY,
                )
            val uri = contentResolver.insert(collection, values)
            if (uri == null) return GalleryWrite("INSERT_FAILED", "系统没有接受这个视频")
            contentResolver.openOutputStream(uri)?.use { output ->
                source.inputStream().use { input -> input.copyTo(output) }
            } ?: run {
                contentResolver.delete(uri, null, null)
                return GalleryWrite("WRITE_FAILED", "写入相册失败")
            }
            val ready = ContentValues().apply {
                put(MediaStore.Video.Media.IS_PENDING, 0)
            }
            contentResolver.update(uri, ready, null, null)
        } else {
            val granted = checkSelfPermission(
                android.Manifest.permission.WRITE_EXTERNAL_STORAGE,
            ) == android.content.pm.PackageManager.PERMISSION_GRANTED
            if (!granted) return GalleryWrite("NEED_PERMISSION", "需要存储权限才能放入相册")
            val dir = File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MOVIES),
                "Vee",
            )
            if (!dir.exists() && !dir.mkdirs()) {
                return GalleryWrite("WRITE_FAILED", "无法创建相册目录")
            }
            val dest = File(dir, safeName)
            source.copyTo(dest, overwrite = true)
            MediaScannerConnection.scanFile(
                this,
                arrayOf(dest.absolutePath),
                arrayOf("video/mp4"),
                null,
            )
        }
        return null
    }

    private fun installApk(apkPath: String, showPermissionRequest: Boolean, result: MethodChannel.Result) {
        try {
            val apkFile = File(apkPath)

            // 检查文件是否存在
            if (!apkFile.exists()) {
                result.error("FILE_NOT_FOUND", "APK file not found at the specified path", null)
                return
            }

            // Android 8.0+ 需要安装权限
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                if (!packageManager.canRequestPackageInstalls()) {
                    if (showPermissionRequest) {
                        result.error("NEED_INSTALL_PERMISSION", "Require install permission", null)
                        return
                    } else {
                        // 引导用户到设置页面
                        val intent = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES).apply {
                            data = Uri.parse("package:$packageName")
                        }
                        startActivity(intent)
                        result.success(false)
                        return
                    }
                }
            }

            // 获取应用包名并构建 authority
            val authority = "${applicationContext.packageName}.fileprovider"
            
            // 创建安装Intent
            val apkUri = FileProvider.getUriForFile(
                this,
                authority,
                apkFile
            )

            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(apkUri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
            }
            
            // 启动安装Activity
            startActivity(installIntent)
            result.success(true)
        } catch (e: Exception) {
            result.error("INSTALL_FAILED", "Install failed: ${e.message}", null)
        }
    }
}

private data class GalleryWrite(val code: String, val message: String)
