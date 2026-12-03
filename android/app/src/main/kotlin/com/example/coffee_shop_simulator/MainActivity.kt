package com.example.coffee_shop_simulator

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val updateChannel = "coffee_shop_simulator/updater"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            updateChannel
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getCacheDirectory" -> result.success(cacheDir.absolutePath)
                "installApk" -> installApk(call.argument<String>("path"), result)
                else -> result.notImplemented()
            }
        }
    }

    private fun installApk(path: String?, result: MethodChannel.Result) {
        if (path.isNullOrBlank()) {
            result.error("invalid_path", "APK path is missing.", null)
            return
        }
        try {
            val apk = File(path).canonicalFile
            val allowedDirectory = File(cacheDir, "updates").canonicalFile
            if (!apk.isFile || !apk.path.startsWith(allowedDirectory.path + File.separator)) {
                result.error("invalid_path", "APK must be inside the app update cache.", null)
                return
            }

            val archiveInfo = packageManager.getPackageArchiveInfo(apk.absolutePath, 0)
            if (archiveInfo?.packageName != packageName) {
                result.error("invalid_apk", "APK package does not match this app.", null)
                return
            }

            if (
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                !packageManager.canRequestPackageInstalls()
            ) {
                startActivity(
                    Intent(
                        Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                        Uri.parse("package:$packageName")
                    )
                )
                result.success("permission_required")
                return
            }

            val apkUri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                apk
            )
            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(apkUri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(installIntent)
            result.success("installer_opened")
        } catch (error: Exception) {
            result.error("install_failed", error.message, null)
        }
    }
}
