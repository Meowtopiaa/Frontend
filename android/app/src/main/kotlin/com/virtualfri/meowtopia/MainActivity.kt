package com.virtualfri.meowtopia

import android.content.ClipData
import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    companion object {
        private const val SHARE_CHANNEL = "meowtopia/native_share"
        private const val PKG_WHATSAPP = "com.whatsapp"
        private const val PKG_WHATSAPP_BUSINESS = "com.whatsapp.w4b"
        private const val PKG_INSTAGRAM = "com.instagram.android"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SHARE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "shareImage" -> {
                        val filePath = call.argument<String>("filePath")
                        val text = call.argument<String>("text") ?: ""
                        val title = call.argument<String>("title") ?: "Bagikan dari Meowtopia"
                        val target = call.argument<String>("target")

                        if (filePath.isNullOrBlank()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }

                        result.success(handleShareImage(filePath, text, title, target))
                    }
                    "shareText" -> {
                        val text = call.argument<String>("text") ?: ""
                        val title = call.argument<String>("title") ?: "Bagikan dari Meowtopia"
                        val target = call.argument<String>("target")

                        if (text.isBlank()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }

                        result.success(handleShareText(text, title, target))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun isPackageInstalled(packageName: String): Boolean {
        return try {
            packageManager.getLaunchIntentForPackage(packageName) != null
        } catch (_: Exception) {
            false
        }
    }

    private fun resolveWhatsAppPackage(): String? {
        return when {
            isPackageInstalled(PKG_WHATSAPP) -> PKG_WHATSAPP
            isPackageInstalled(PKG_WHATSAPP_BUSINESS) -> PKG_WHATSAPP_BUSINESS
            else -> null
        }
    }

    private fun buildImageSendIntent(uri: Uri, text: String): Intent {
        return Intent(Intent.ACTION_SEND).apply {
            type = "image/png"
            putExtra(Intent.EXTRA_STREAM, uri)
            if (text.isNotBlank()) {
                putExtra(Intent.EXTRA_TEXT, text)
            }
            clipData = ClipData.newUri(contentResolver, "Meowtopia", uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
    }

    private fun handleShareImage(
        filePath: String,
        text: String,
        title: String,
        target: String?,
    ): Boolean {
        return try {
            val sourceFile = File(filePath)
            if (!sourceFile.exists()) return false

            val shareDir = File(cacheDir, "shared_images").apply { mkdirs() }
            val destFile = File(shareDir, "meowtopia_share.png")
            sourceFile.copyTo(destFile, overwrite = true)

            val uri = FileProvider.getUriForFile(
                this,
                "${applicationContext.packageName}.fileprovider",
                destFile
            )

            when (target) {
                "instagram_story" -> {
                    if (isPackageInstalled(PKG_INSTAGRAM)) {
                        val storyIntent = Intent("com.instagram.share.ADD_TO_STORY").apply {
                            setDataAndType(uri, "image/png")
                            setPackage(PKG_INSTAGRAM)
                            putExtra("top_background_color", "#FAF6F0")
                            putExtra("bottom_background_color", "#EFE1CF")
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        grantUriPermission(
                            PKG_INSTAGRAM,
                            uri,
                            Intent.FLAG_GRANT_READ_URI_PERMISSION
                        )
                        if (storyIntent.resolveActivity(packageManager) != null) {
                            startActivity(storyIntent)
                            return true
                        }
                        val igFallback = buildImageSendIntent(uri, text).apply {
                            setPackage(PKG_INSTAGRAM)
                        }
                        if (igFallback.resolveActivity(packageManager) != null) {
                            startActivity(igFallback)
                            return true
                        }
                    }
                    startActivity(Intent.createChooser(buildImageSendIntent(uri, text), title))
                    true
                }
                "instagram" -> {
                    if (isPackageInstalled(PKG_INSTAGRAM)) {
                        val igIntent = buildImageSendIntent(uri, text).apply {
                            setPackage(PKG_INSTAGRAM)
                        }
                        grantUriPermission(
                            PKG_INSTAGRAM,
                            uri,
                            Intent.FLAG_GRANT_READ_URI_PERMISSION
                        )
                        if (igIntent.resolveActivity(packageManager) != null) {
                            startActivity(igIntent)
                            return true
                        }
                    }
                    startActivity(Intent.createChooser(buildImageSendIntent(uri, text), title))
                    true
                }
                "whatsapp" -> {
                    val waPkg = resolveWhatsAppPackage()
                    if (waPkg != null) {
                        val waIntent = buildImageSendIntent(uri, text).apply {
                            setPackage(waPkg)
                        }
                        grantUriPermission(
                            waPkg,
                            uri,
                            Intent.FLAG_GRANT_READ_URI_PERMISSION
                        )
                        if (waIntent.resolveActivity(packageManager) != null) {
                            startActivity(waIntent)
                            return true
                        }
                    }
                    startActivity(Intent.createChooser(buildImageSendIntent(uri, text), title))
                    true
                }
                else -> {
                    startActivity(Intent.createChooser(buildImageSendIntent(uri, text), title))
                    true
                }
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun handleShareText(text: String, title: String, target: String?): Boolean {
        return try {
            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_TEXT, text)
                putExtra(Intent.EXTRA_SUBJECT, title)
            }
            if (target == "whatsapp") {
                val waPkg = resolveWhatsAppPackage()
                if (waPkg != null) {
                    sendIntent.setPackage(waPkg)
                    if (sendIntent.resolveActivity(packageManager) != null) {
                        startActivity(sendIntent)
                        return true
                    }
                    sendIntent.setPackage(null)
                }
            }
            startActivity(Intent.createChooser(sendIntent, title))
            true
        } catch (_: Exception) {
            false
        }
    }
}
