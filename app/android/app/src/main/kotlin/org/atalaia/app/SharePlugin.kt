// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

package org.atalaia.app

import android.content.ClipData
import android.content.Context
import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Hands a game's share card (PNG) and exports (GPX, CSV) to Android's share
 * sheet (lib/platform/channels.dart, ChannelSessionSharer; draft RFC "player
 * profile, game session and after-action", increments 7 and 8; decisions
 * PRF-19, PRF-20, SHR-*). The bytes come from Dart and are written under the
 * app's cache (`shares/`, emptied at every share and by "clear") and shared
 * as a content:// link of the [FileProvider] named in the manifest, so no
 * storage permission is needed and nothing stays public. Android is not told
 * when the other app is done with the file, so Dart calls "clear" when the
 * share screen closes; the cache is also Android's to empty.
 *
 * Channel `org.atalaia.app/sharesheet`:
 *   "available" -> true
 *   "share" {name, bytes, mime, title} -> true once the sheet is open, false
 *       for anything it refuses: a name that is not a plain file name ending
 *       in the extension of its mime (`.png` image/png, `.gpx`
 *       application/gpx+xml, `.csv` text/csv), no bytes, more than 8 MB.
 *   "clear" -> null
 */
class SharePlugin(private val context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "org.atalaia.app/sharesheet")

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "available" -> result.success(true)
            "clear" -> {
                File(context.cacheDir, DIR).deleteRecursively()
                result.success(null)
            }
            "share" -> {
                val name = call.argument<String>("name")
                val bytes = call.argument<ByteArray>("bytes")
                val mime = call.argument<String>("mime")
                val title = call.argument<String>("title") ?: ""
                result.success(share(name, bytes, mime, title))
            }
            else -> result.notImplemented()
        }
    }

    private fun share(name: String?, bytes: ByteArray?, mime: String?, title: String): Boolean {
        // Only a plain file name: nothing from Dart picks a folder.
        if (name == null || bytes == null || mime == null) return false
        if (name.isEmpty() || name != File(name).name || name.startsWith(".")) return false
        if (EXTENSIONS[mime] != name.substringAfterLast('.', "")) return false
        if (bytes.isEmpty() || bytes.size > MAX_BYTES) return false
        return try {
            val dir = File(context.cacheDir, DIR)
            dir.deleteRecursively()
            dir.mkdirs()
            val file = File(dir, name)
            file.writeBytes(bytes)
            val uri = FileProvider.getUriForFile(context, "${context.packageName}.labels", file)
            val send = Intent(Intent.ACTION_SEND)
                .setType(mime)
                .putExtra(Intent.EXTRA_STREAM, uri)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            if (title.isNotEmpty()) send.putExtra(Intent.EXTRA_TITLE, title)
            send.clipData = ClipData.newRawUri("", uri)
            val chooser = Intent.createChooser(send, title.ifEmpty { null })
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(chooser)
            true
        } catch (e: Exception) {
            false
        }
    }

    private companion object {
        const val DIR = "shares"
        const val MAX_BYTES = 8 * 1024 * 1024
        val EXTENSIONS = mapOf(
            "image/png" to "png",
            "application/gpx+xml" to "gpx",
            "text/csv" to "csv",
        )
    }
}
