// SPDX-FileCopyrightText: 2026 The Atalaia contributors
// SPDX-License-Identifier: GPL-3.0-or-later

package org.atalaia.app

import android.Manifest
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.InputStream

/**
 * A replica's photo for the arsenal (lib/platform/channels.dart,
 * ChannelPhotoSource; decision PRF-6). No Google Play services (PD5):
 *
 * - "take": the phone's camera app through ACTION_IMAGE_CAPTURE, writing to
 *   `photos/` under the app's cache through the app's [FileProvider] (the
 *   same one as the replica labels). The manifest declares the camera
 *   permission for the QR scanner, so Android wants it granted before the
 *   camera app may be asked: it is asked here first.
 * - "pick": the system's document chooser (ACTION_OPEN_DOCUMENT, images
 *   only), so no storage permission is asked and the app sees only the
 *   picture the person picked.
 *
 * Either way the picture is decoded, turned upright from its EXIF
 * orientation, scaled to at most `max_side` pixels on its long side and
 * written again as a JPEG (quality 85): the original's metadata (the place,
 * the camera, the time) is left behind. The bytes go to Dart; the capture
 * file is deleted. Null for a cancel, a refused permission, no camera app,
 * or a file that is no picture. The decoding runs off the main thread.
 */
class PhotoPlugin(private val activity: Activity, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "org.atalaia.app/photo")
    private var pending: MethodChannel.Result? = null
    private var maxSide = DEFAULT_SIDE
    private var capture: File? = null

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "available" -> result.success(
                mapOf(
                    "camera" to activity.packageManager
                        .hasSystemFeature(PackageManager.FEATURE_CAMERA_ANY),
                    "gallery" to true,
                    // Background removal (RFC 0000 PRF-5): off until an open person-segmentation model
                    // is bundled and its licence checked (CUTOUT_MODEL_BUNDLED).
                    "cutout" to CUTOUT_MODEL_BUNDLED,
                ),
            )
            "cutout" -> result.success(null)
            "take", "pick" -> {
                finish(null) // a second call ends the first as cancelled
                pending = result
                maxSide = (call.argument<Int>("max_side") ?: DEFAULT_SIDE)
                    .coerceIn(MIN_SIDE, MAX_SIDE)
                if (call.method == "pick") {
                    pick()
                } else if (activity.checkSelfPermission(Manifest.permission.CAMERA) ==
                    PackageManager.PERMISSION_GRANTED
                ) {
                    take()
                } else {
                    activity.requestPermissions(arrayOf(Manifest.permission.CAMERA), PERMISSION)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun pick() {
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("image/*")
        start(intent, PICK)
    }

    private fun take() {
        try {
            val dir = File(activity.cacheDir, "photos")
            dir.deleteRecursively()
            dir.mkdirs()
            val file = File(dir, "capture.jpg")
            val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.labels", file)
            capture = file
            val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
                .putExtra(MediaStore.EXTRA_OUTPUT, uri)
                .addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
            intent.clipData = ClipData.newRawUri("", uri)
            start(intent, TAKE)
        } catch (e: Exception) {
            finish(null)
        }
    }

    private fun start(intent: Intent, request: Int) {
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, request)
        } catch (e: ActivityNotFoundException) {
            finish(null) // no camera app, or no chooser
        } catch (e: SecurityException) {
            finish(null)
        }
    }

    /** MainActivity forwards the permission answers here. */
    fun onPermissionsResult(requestCode: Int, grantResults: IntArray) {
        if (requestCode != PERMISSION || pending == null) return
        if (grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED }) {
            take()
        } else {
            finish(null)
        }
    }

    /** MainActivity forwards the camera's and the chooser's results here. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != TAKE && requestCode != PICK) return
        if (pending == null) return
        val side = maxSide
        if (resultCode != Activity.RESULT_OK) {
            dropCapture()
            finish(null)
            return
        }
        val file = capture
        val uri: Uri? = data?.data
        val open: () -> InputStream?
        if (requestCode == TAKE && file != null) {
            open = fun(): InputStream? = if (file.length() > 0) file.inputStream() else null
        } else if (requestCode == PICK && uri != null) {
            open = fun(): InputStream? = activity.contentResolver.openInputStream(uri)
        } else {
            dropCapture()
            finish(null)
            return
        }
        Thread {
            val bytes = redraw(open, side)
            activity.runOnUiThread {
                dropCapture()
                finish(bytes)
            }
        }.start()
    }

    private fun dropCapture() {
        capture?.parentFile?.deleteRecursively()
        capture = null
    }

    private fun finish(bytes: ByteArray?) {
        val result = pending ?: return
        pending = null
        result.success(bytes)
    }

    /** The picture [open] reads, upright, at most [side] pixels long, as a JPEG. */
    private fun redraw(open: () -> InputStream?, side: Int): ByteArray? {
        return try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            open()?.use { BitmapFactory.decodeStream(it, null, bounds) } ?: return null
            val w = bounds.outWidth
            val h = bounds.outHeight
            if (w <= 0 || h <= 0) return null
            var sample = 1
            while (maxOf(w, h) / (sample * 2) >= side) sample *= 2
            val options = BitmapFactory.Options().apply { inSampleSize = sample }
            val bitmap = open()?.use { BitmapFactory.decodeStream(it, null, options) } ?: return null
            val orientation = try {
                open()?.use {
                    ExifInterface(it).getAttributeInt(
                        ExifInterface.TAG_ORIENTATION,
                        ExifInterface.ORIENTATION_NORMAL,
                    )
                } ?: ExifInterface.ORIENTATION_NORMAL
            } catch (e: Exception) {
                ExifInterface.ORIENTATION_NORMAL
            }
            val scale = minOf(1f, side.toFloat() / maxOf(bitmap.width, bitmap.height))
            val matrix = Matrix()
            matrix.postScale(scale, scale)
            when (orientation) {
                ExifInterface.ORIENTATION_ROTATE_90 -> matrix.postRotate(90f)
                ExifInterface.ORIENTATION_ROTATE_180 -> matrix.postRotate(180f)
                ExifInterface.ORIENTATION_ROTATE_270 -> matrix.postRotate(270f)
                ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.postScale(-1f, 1f)
                ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.postScale(1f, -1f)
                ExifInterface.ORIENTATION_TRANSPOSE -> {
                    matrix.postRotate(90f)
                    matrix.postScale(-1f, 1f)
                }
                ExifInterface.ORIENTATION_TRANSVERSE -> {
                    matrix.postRotate(270f)
                    matrix.postScale(-1f, 1f)
                }
            }
            val upright = Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
            val out = ByteArrayOutputStream()
            upright.compress(Bitmap.CompressFormat.JPEG, QUALITY, out)
            if (upright !== bitmap) upright.recycle()
            bitmap.recycle()
            out.toByteArray()
        } catch (e: Exception) {
            null
        } catch (e: OutOfMemoryError) {
            null
        }
    }

    private companion object {
        const val TAKE = 7301
        const val PICK = 7302
        const val PERMISSION = 7303
        const val DEFAULT_SIDE = 1280
        const val MIN_SIDE = 256
        const val MAX_SIDE = 2048
        const val QUALITY = 85

        // The build flag for background removal on Android (RFC 0000 PRF-5): no model is bundled, so
        // false. Set it true only together with an open person-segmentation model (TFLite runtime, no
        // Google Play services, no ML Kit) whose licence is checked, and the "cutout" call below.
        const val CUTOUT_MODEL_BUNDLED = false
    }
}
