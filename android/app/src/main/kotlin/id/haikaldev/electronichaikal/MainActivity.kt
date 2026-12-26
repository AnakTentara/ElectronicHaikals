package id.haikaldev.electronichaikal

import android.Manifest
import android.app.AlarmManager
import android.app.AppOpsManager
import android.app.usage.UsageStatsManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Matrix
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.media.AudioAttributes
import android.media.ExifInterface
import android.media.MediaMetadataRetriever
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.os.Process
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.provider.Settings
import android.text.TextUtils
import android.util.Base64
import android.widget.Toast
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.UUID

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "id.haikaldev.electronichaikal/device"
        private const val REQ_NOTIF_PERM = 4091
        private const val REQ_PICK_IMAGES = 4092
        private const val REQ_PICK_BOARD_MEDIA = 4093
        private const val REQ_AUDIO_PERM = 4094
        private const val REQ_CAPTURE_PHOTO = 4095
        private const val REQ_VOICE_RECOGNITION = 4096
    }

    private var pendingAuthCallbackUri: String? = null
    private var methodChannel: MethodChannel? = null
    private var pendingNotifPermResult: MethodChannel.Result? = null
    private var pendingPickImagesResult: MethodChannel.Result? = null
    private var pendingBoardMediaResult: MethodChannel.Result? = null
    private var pendingBoardMediaType: String = "image"
    private var pendingAudioPermResult: MethodChannel.Result? = null
    private var pendingCameraResult: MethodChannel.Result? = null
    private var pendingCameraFile: File? = null
    private var pendingVoiceRecognitionResult: MethodChannel.Result? = null
    private var pendingHaikaruTrigger: Boolean = false

    private var audioRecorder: MediaRecorder? = null
    private var recordingFilePath: String? = null
    private var recordingStartMs: Long = 0L

    private var mediaPlayer: MediaPlayer? = null
    private var playingFilePath: String? = null
    private var isAudioPaused: Boolean = false

    override fun onCreate(savedInstanceState: Bundle?) {
        if (isClonedEnvironment()) {
            super.onCreate(savedInstanceState)
            Toast.makeText(
                this,
                "E-Haikal's! tidak diizinkan dijalankan dalam mode clone.",
                Toast.LENGTH_LONG
            ).show()
            finishAndRemoveTask()
            return
        }
        super.onCreate(savedInstanceState)
        captureDeepLink(intent)
        if (isHaikaruListenIntent(intent)) {
            if (methodChannel != null) methodChannel?.invokeMethod("onHaikaruTrigger", null) else pendingHaikaruTrigger = true
        }
    }

    private fun isClonedEnvironment(): Boolean {
        if (packageName != "id.haikaldev.electronichaikal") {
            return true
        }
        val dataPath = filesDir?.absolutePath?.lowercase(Locale.US) ?: ""
        val userMatch = Regex("/data/user/(\\d+)/").find(dataPath)
        if (userMatch != null && userMatch.groupValues[1] != "0") {
            return true
        }
        val handleStr = Process.myUserHandle().toString()
        val handleMatch = Regex("\\{(\\d+)\\}").find(handleStr)
        if (handleMatch != null && handleMatch.groupValues[1] != "0") {
            return true
        }
        if (dataPath.contains("dualapp") ||
            dataPath.contains("parallel") ||
            dataPath.contains("virtual") ||
            dataPath.contains("cloner")
        ) {
            return true
        }
        return false
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureDeepLink(intent)
        if (isHaikaruListenIntent(intent)) {
            if (methodChannel != null) methodChannel?.invokeMethod("onHaikaruTrigger", null) else pendingHaikaruTrigger = true
        }
        pendingAuthCallbackUri?.let { uri ->
            methodChannel?.invokeMethod("onAuthCallback", uri)
        }
    }

    private fun isHaikaruListenIntent(intent: Intent?): Boolean {
        val data = intent?.data
        return data?.scheme == "haikaru" && data.host == "listen"
            || intent?.getBooleanExtra("haikaru_listen", false) == true
    }

    private fun captureDeepLink(intent: Intent?) {
        val data: Uri? = intent?.data
        if (data != null && data.scheme == "ehaikal" && data.host == "callback") {
            pendingAuthCallbackUri = data.toString()
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel = channel
        if (pendingHaikaruTrigger) {
            pendingHaikaruTrigger = false
            channel.invokeMethod("onHaikaruTrigger", null)
        }

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getBatteryStats" -> result.success(readBatteryStats())
                "hasUsagePermission" -> result.success(hasUsageStatsPermission())
                "openUsageSettings" -> {
                    openSettingsScreen(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                    result.success(true)
                }
                "getAppUsageStats" -> {
                    val days = call.argument<Int>("days") ?: 1
                    result.success(readAppUsageStats(days))
                }
                "getInstalledApps" -> result.success(readInstalledApps())
                "launchApp" -> {
                    val packageName = call.argument<String>("packageName")
                    result.success(launchTargetApp(packageName))
                }
                "hasNotificationListenerPermission" -> result.success(hasNotificationListenerAccess())
                "openNotificationListenerSettings" -> {
                    openSettingsScreen(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                    result.success(true)
                }
                "getSpotifyLocalStats" -> result.success(readSpotifyLocalStats())
                "getPendingAuthCallback" -> result.success(pendingAuthCallbackUri)
                "clearPendingAuthCallback" -> {
                    pendingAuthCallbackUri = null
                    result.success(true)
                }
                "getAppVersionCode" -> result.success(readAppVersionCode())
                "canRequestPackageInstalls" -> result.success(canInstallPackages())
                "openInstallUnknownAppsSettings" -> {
                    openUnknownAppSourcesSettings()
                    result.success(true)
                }
                "installApk" -> {
                    val filePath = call.argument<String>("filePath")
                    result.success(launchApkInstaller(filePath))
                }
                "hasNotificationPermission" -> {
                    result.success(hasPostNotificationPermission())
                }
                "requestNotificationPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        if (hasPostNotificationPermission()) {
                            result.success(true)
                        } else {
                            pendingNotifPermResult = result
                            requestPermissions(
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                REQ_NOTIF_PERM
                            )
                        }
                    } else {
                        result.success(true)
                    }
                }
                "canScheduleExactAlarms" -> {
                    result.success(canExactAlarms())
                }
                "openExactAlarmSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        try {
                            val i = Intent(
                                Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                                Uri.parse("package:$packageName")
                            ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
                            startActivity(i)
                        } catch (_: Exception) {
                            openSettingsScreen(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                        }
                    }
                    result.success(true)
                }
                "scheduleReminderAlarm" -> {
                    val id = call.argument<String>("id") ?: System.currentTimeMillis().toString()
                    val title = call.argument<String>("title") ?: "Pengingat"
                    val body = call.argument<String>("body") ?: ""
                    val triggerAtMs = (call.argument<Number>("triggerAtMs"))?.toLong() ?: 0L
                    val repeatRule = call.argument<String>("repeatRule") ?: "none"
                    val isAlarm = call.argument<Boolean>("isAlarm") ?: false
                    val soundEnabled = call.argument<Boolean>("soundEnabled") ?: true
                    val ok = ReminderAlarmReceiver.schedule(
                        applicationContext,
                        id,
                        title,
                        body,
                        triggerAtMs,
                        repeatRule,
                        isAlarm,
                        soundEnabled
                    )
                    result.success(ok)
                }
                "cancelReminderAlarm" -> {
                    val id = call.argument<String>("id") ?: ""
                    if (id.isNotEmpty()) {
                        ReminderAlarmReceiver.cancel(applicationContext, id)
                    }
                    result.success(true)
                }
                "showInstantNotification" -> {
                    val id = call.argument<String>("id") ?: System.currentTimeMillis().toString()
                    val title = call.argument<String>("title") ?: "E-Haikal's!"
                    val body = call.argument<String>("body") ?: ""
                    val isAlarm = call.argument<Boolean>("isAlarm") ?: false
                    val notifId = id.hashCode() and 0x7FFFFFFF
                    ReminderAlarmReceiver.showNotification(
                        applicationContext,
                        notifId,
                        id,
                        title,
                        body,
                        isAlarm,
                        true
                    )
                    result.success(true)
                }
                "stopActiveAlarm" -> {
                    ReminderAlarmReceiver.stopAlarmAudio()
                    result.success(true)
                }
                "isScreenInteractive" -> {
                    val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
                    result.success(pm?.isInteractive ?: true)
                }
                "pickImages" -> {
                    if (pendingPickImagesResult != null) {
                        result.error("BUSY", "Pemilih gambar masih terbuka", null)
                    } else {
                        val maxCount = (call.argument<Int>("maxCount") ?: 8).coerceIn(1, 10)
                        pendingPickImagesResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "image/*"
                            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, maxCount > 1)
                        }
                        try {
                            startActivityForResult(intent, REQ_PICK_IMAGES)
                        } catch (e: Exception) {
                            pendingPickImagesResult = null
                            result.error("PICKER_ERROR", e.message ?: "Gagal membuka galeri", null)
                        }
                    }
                }
                "pickBoardMedia" -> {
                    if (pendingBoardMediaResult != null) {
                        result.error("BUSY", "Pemilih media masih terbuka", null)
                    } else {
                        val kind = call.argument<String>("kind") ?: "image"
                        pendingBoardMediaType = kind
                        pendingBoardMediaResult = result
                        val mime = when (kind) {
                            "video" -> "video/*"
                            "audio" -> "audio/*"
                            "file" -> "*/*"
                            else -> "image/*"
                        }
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = mime
                        }
                        try {
                            startActivityForResult(intent, REQ_PICK_BOARD_MEDIA)
                        } catch (e: Exception) {
                            pendingBoardMediaResult = null
                            result.error("PICKER_ERROR", e.message ?: "Gagal membuka pemilih file", null)
                        }
                    }
                }
                "hasAudioPermission" -> {
                    result.success(checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED)
                }
                "requestAudioPermission" -> {
                    if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                        result.success(true)
                    } else {
                        pendingAudioPermResult = result
                        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), REQ_AUDIO_PERM)
                    }
                }
                "startVoiceRecognition" -> {
                    if (pendingVoiceRecognitionResult != null) {
                        result.error("BUSY", "Pengenalan suara masih aktif", null)
                    } else if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                        result.success(mapOf("ok" to false, "error" to "Izin mikrofon belum diberikan"))
                    } else {
                        try {
                            pendingVoiceRecognitionResult = result
                            val intent = Intent(android.speech.RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                                putExtra(android.speech.RecognizerIntent.EXTRA_LANGUAGE_MODEL, android.speech.RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                                putExtra(android.speech.RecognizerIntent.EXTRA_LANGUAGE, "id-ID")
                                putExtra(android.speech.RecognizerIntent.EXTRA_PROMPT, "Katakan perintah untuk Haikaru")
                                putExtra(android.speech.RecognizerIntent.EXTRA_MAX_RESULTS, 3)
                            }
                            startActivityForResult(intent, REQ_VOICE_RECOGNITION)
                        } catch (e: Exception) {
                            pendingVoiceRecognitionResult = null
                            result.success(mapOf("ok" to false, "error" to (e.message ?: "Pengenalan suara tidak tersedia")))
                        }
                    }
                }
                "startAudioRecording" -> {
                    result.success(startVoiceNoteRecording())
                }
                "stopAudioRecording" -> {
                    result.success(stopVoiceNoteRecording(cancel = false))
                }
                "cancelAudioRecording" -> {
                    stopVoiceNoteRecording(cancel = true)
                    result.success(true)
                }
                "playAudioFile" -> {
                    val path = call.argument<String>("path") ?: ""
                    result.success(playBoardAudio(path))
                }
                "pauseAudio" -> {
                    pauseBoardAudio()
                    result.success(true)
                }
                "stopAudio" -> {
                    stopBoardAudio()
                    result.success(true)
                }
                "getAudioStatus" -> {
                    result.success(getBoardAudioStatus())
                }
                "seekAudio" -> {
                    val posMs = (call.argument<Number>("positionMs"))?.toInt() ?: 0
                    result.success(seekBoardAudio(posMs))
                }
                "capturePhoto" -> {
                    if (pendingCameraResult != null) {
                        result.error("BUSY", "Kamera masih terbuka", null)
                    } else {
                        try {
                            val file = File(boardMediaDir(), "cam_${UUID.randomUUID().toString().take(12)}.jpg")
                            val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
                            pendingCameraFile = file
                            pendingCameraResult = result
                            val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
                                putExtra(MediaStore.EXTRA_OUTPUT, uri)
                                addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivityForResult(intent, REQ_CAPTURE_PHOTO)
                        } catch (e: Exception) {
                            pendingCameraFile?.delete()
                            pendingCameraFile = null
                            pendingCameraResult = null
                            result.error("CAMERA_ERROR", e.message ?: "Gagal membuka kamera", null)
                        }
                    }
                }
                "openVideoPlayer" -> {
                    val path = call.argument<String>("path") ?: ""
                    result.success(openBoardVideo(path))
                }
                "compressImageToBase64" -> {
                    val path = call.argument<String>("path") ?: ""
                    val maxDim = (call.argument<Int>("maxDim") ?: 1440).coerceIn(320, 2048)
                    val quality = (call.argument<Int>("quality") ?: 82).coerceIn(40, 95)
                    Thread {
                        val out = try {
                            val f = File(path)
                            if (f.exists()) encodeResizedImage(Uri.fromFile(f), maxDim, quality) else null
                        } catch (_: Exception) {
                            null
                        }
                        runOnUiThread { result.success(out) }
                    }.start()
                }
                "openLocalFile" -> {
                    val path = call.argument<String>("path") ?: ""
                    val mime = call.argument<String>("mimeType") ?: ""
                    result.success(openLocalFileGeneric(path, mime))
                }
                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_VOICE_RECOGNITION) {
            val cb = pendingVoiceRecognitionResult ?: return
            pendingVoiceRecognitionResult = null
            if (resultCode != RESULT_OK || data == null) {
                cb.success(mapOf("ok" to false, "cancelled" to true))
                return
            }
            val matches = data.getStringArrayListExtra(android.speech.RecognizerIntent.EXTRA_RESULTS)
            val text = matches?.firstOrNull()?.trim().orEmpty()
            cb.success(mapOf("ok" to text.isNotEmpty(), "text" to text))
        } else if (requestCode == REQ_PICK_IMAGES) {
            val cb = pendingPickImagesResult ?: return
            pendingPickImagesResult = null
            if (resultCode != RESULT_OK || data == null) {
                cb.success(emptyList<Map<String, Any>>())
                return
            }
            val uris = mutableListOf<Uri>()
            val clip = data.clipData
            if (clip != null) {
                for (i in 0 until clip.itemCount.coerceAtMost(10)) {
                    clip.getItemAt(i)?.uri?.let { uris.add(it) }
                }
            } else {
                data.data?.let { uris.add(it) }
            }
            Thread {
                val outList = mutableListOf<Map<String, Any>>()
                for (uri in uris) {
                    try {
                        val payload = encodeResizedImage(uri, 1440, 82)
                        if (payload != null) outList.add(payload)
                    } catch (_: Exception) {
                        // Lewati gambar yang gagal dibaca
                    }
                }
                runOnUiThread { cb.success(outList) }
            }.start()
        } else if (requestCode == REQ_PICK_BOARD_MEDIA) {
            val cb = pendingBoardMediaResult ?: return
            val kind = pendingBoardMediaType
            pendingBoardMediaResult = null
            if (resultCode != RESULT_OK || data?.data == null) {
                cb.success(null)
                return
            }
            val uri = data.data!!
            Thread {
                val payload = importBoardMediaFile(uri, kind)
                runOnUiThread { cb.success(payload) }
            }.start()
        } else if (requestCode == REQ_CAPTURE_PHOTO) {
            val cb = pendingCameraResult ?: return
            val file = pendingCameraFile
            pendingCameraResult = null
            pendingCameraFile = null
            if (resultCode != RESULT_OK || file == null || !file.exists() || file.length() == 0L) {
                try { file?.delete() } catch (_: Exception) {}
                cb.success(null)
                return
            }
            Thread {
                val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeFile(file.absolutePath, bounds)
                val payload = mapOf(
                    "localPath" to file.absolutePath,
                    "fileName" to file.name,
                    "kind" to "image",
                    "mimeType" to "image/jpeg",
                    "width" to bounds.outWidth,
                    "height" to bounds.outHeight,
                    "durationMs" to 0L,
                    "thumbnailPath" to null
                )
                runOnUiThread { cb.success(payload) }
            }.start()
        }
    }

    private fun boardMediaDir(): File {
        val dir = File(filesDir, "board_media")
        if (!dir.exists()) dir.mkdirs()
        return dir
    }

    private fun queryDisplayName(uri: Uri, fallback: String): String {
        return try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
                if (c.moveToFirst()) c.getString(0) ?: fallback else fallback
            } ?: fallback
        } catch (_: Exception) {
            fallback
        }
    }

    private fun importBoardMediaFile(uri: Uri, kind: String): Map<String, Any?>? {
        return try {
            val rawName = queryDisplayName(uri, "${kind}_${System.currentTimeMillis()}")
            val ext = rawName.substringAfterLast('.', "").lowercase(Locale.US).ifEmpty {
                when (kind) {
                    "video" -> "mp4"
                    "audio" -> "m4a"
                    "file" -> "bin"
                    else -> "jpg"
                }
            }
            val dest = File(boardMediaDir(), "${kind}_${UUID.randomUUID().toString().take(12)}.$ext")
            contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(dest).use { output -> input.copyTo(output) }
            } ?: return null

            var width = 0
            var height = 0
            var durationMs = 0L
            var thumbnailPath: String? = null

            if (kind == "image") {
                val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeFile(dest.absolutePath, bounds)
                width = bounds.outWidth
                height = bounds.outHeight
            } else if (kind == "video") {
                val mmr = MediaMetadataRetriever()
                try {
                    mmr.setDataSource(dest.absolutePath)
                    durationMs = mmr.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0L
                    width = mmr.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)?.toIntOrNull() ?: 0
                    height = mmr.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)?.toIntOrNull() ?: 0
                    val frame = mmr.getFrameAtTime(0L, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
                    if (frame != null) {
                        val maxThumb = 480
                        val scale = if (maxOf(frame.width, frame.height) > maxThumb) {
                            maxThumb.toFloat() / maxOf(frame.width, frame.height).toFloat()
                        } else 1.0f
                        val scaled = if (scale < 1.0f) {
                            Bitmap.createScaledBitmap(
                                frame,
                                (frame.width * scale).toInt().coerceAtLeast(1),
                                (frame.height * scale).toInt().coerceAtLeast(1),
                                true
                            )
                        } else frame
                        val thumbFile = File(boardMediaDir(), "thumb_${UUID.randomUUID().toString().take(12)}.jpg")
                        FileOutputStream(thumbFile).use { fos ->
                            scaled.compress(Bitmap.CompressFormat.JPEG, 78, fos)
                        }
                        thumbnailPath = thumbFile.absolutePath
                    }
                } catch (_: Exception) {
                } finally {
                    try { mmr.release() } catch (_: Exception) {}
                }
            } else if (kind == "audio") {
                val mmr = MediaMetadataRetriever()
                try {
                    mmr.setDataSource(dest.absolutePath)
                    durationMs = mmr.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0L
                } catch (_: Exception) {
                } finally {
                    try { mmr.release() } catch (_: Exception) {}
                }
            }

            mapOf(
                "localPath" to dest.absolutePath,
                "fileName" to rawName,
                "kind" to kind,
                "mimeType" to (contentResolver.getType(uri) ?: ""),
                "width" to width,
                "height" to height,
                "durationMs" to durationMs,
                "thumbnailPath" to thumbnailPath
            )
        } catch (_: Exception) {
            null
        }
    }

    private fun startVoiceNoteRecording(): Map<String, Any?> {
        if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            return mapOf("ok" to false, "error" to "permission_denied")
        }
        return try {
            stopVoiceNoteRecording(cancel = true)
            val file = File(boardMediaDir(), "vn_${UUID.randomUUID().toString().take(12)}.m4a")
            val rec = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                MediaRecorder(this)
            } else {
                @Suppress("DEPRECATION")
                MediaRecorder()
            }
            rec.setAudioSource(MediaRecorder.AudioSource.MIC)
            rec.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            rec.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            rec.setAudioSamplingRate(44100)
            rec.setAudioEncodingBitRate(96000)
            rec.setOutputFile(file.absolutePath)
            rec.prepare()
            rec.start()
            audioRecorder = rec
            recordingFilePath = file.absolutePath
            recordingStartMs = System.currentTimeMillis()
            mapOf("ok" to true, "localPath" to file.absolutePath)
        } catch (e: Exception) {
            stopVoiceNoteRecording(cancel = true)
            mapOf("ok" to false, "error" to (e.message ?: "Gagal mulai rekam"))
        }
    }

    private fun stopVoiceNoteRecording(cancel: Boolean): Map<String, Any?>? {
        val rec = audioRecorder
        val path = recordingFilePath
        val dur = (System.currentTimeMillis() - recordingStartMs).coerceAtLeast(0L)
        audioRecorder = null
        recordingFilePath = null
        recordingStartMs = 0L
        if (rec != null) {
            try { rec.stop() } catch (_: Exception) {}
            try { rec.reset() } catch (_: Exception) {}
            try { rec.release() } catch (_: Exception) {}
        }
        if (cancel || path == null) {
            if (path != null) try { File(path).delete() } catch (_: Exception) {}
            return null
        }
        val f = File(path)
        if (!f.exists() || f.length() < 128L) {
            try { f.delete() } catch (_: Exception) {}
            return null
        }
        return mapOf(
            "localPath" to f.absolutePath,
            "fileName" to "Voice Note",
            "kind" to "audio",
            "durationMs" to dur
        )
    }

    private fun playBoardAudio(path: String): Boolean {
        return try {
            if (path.isEmpty()) return false
            val f = File(path)
            if (!f.exists()) return false
            if (playingFilePath == path && isAudioPaused && mediaPlayer != null) {
                mediaPlayer?.start()
                isAudioPaused = false
                return true
            }
            stopBoardAudio()
            val mp = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build()
                )
                setDataSource(f.absolutePath)
                setOnCompletionListener {
                    playingFilePath = null
                    isAudioPaused = false
                }
                prepare()
                start()
            }
            mediaPlayer = mp
            playingFilePath = path
            isAudioPaused = false
            true
        } catch (_: Exception) {
            stopBoardAudio()
            false
        }
    }

    private fun pauseBoardAudio() {
        try {
            if (mediaPlayer?.isPlaying == true) {
                mediaPlayer?.pause()
                isAudioPaused = true
            }
        } catch (_: Exception) {}
    }

    private fun stopBoardAudio() {
        try { mediaPlayer?.stop() } catch (_: Exception) {}
        try { mediaPlayer?.release() } catch (_: Exception) {}
        mediaPlayer = null
        playingFilePath = null
        isAudioPaused = false
    }

    private fun seekBoardAudio(positionMs: Int): Boolean {
        val mp = mediaPlayer ?: return false
        return try {
            val target = positionMs.coerceIn(0, (mp.duration).coerceAtLeast(0))
            mp.seekTo(target)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun getBoardAudioStatus(): Map<String, Any?> {
        val mp = mediaPlayer
        return try {
            mapOf(
                "playing" to (mp?.isPlaying == true),
                "paused" to isAudioPaused,
                "path" to (playingFilePath ?: ""),
                "positionMs" to (mp?.currentPosition ?: 0),
                "durationMs" to (mp?.duration ?: 0)
            )
        } catch (_: Exception) {
            mapOf("playing" to false, "paused" to false, "path" to "", "positionMs" to 0, "durationMs" to 0)
        }
    }

    private fun openLocalFileGeneric(path: String, mimeType: String): Boolean {
        return try {
            val f = File(path)
            if (!f.exists()) return false
            val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", f)
            val resolvedMime = mimeType.ifBlank {
                val ext = f.extension.lowercase(Locale.US)
                android.webkit.MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext) ?: "*/*"
            }
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, resolvedMime)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openBoardVideo(path: String): Boolean {
        return try {
            val f = File(path)
            if (!f.exists()) return false
            val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", f)
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "video/*")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    override fun onDestroy() {
        stopVoiceNoteRecording(cancel = true)
        stopBoardAudio()
        super.onDestroy()
    }

    private fun encodeResizedImage(uri: Uri, maxDim: Int, quality: Int): Map<String, Any>? {
        val rawBytes = contentResolver.openInputStream(uri)?.use { it.readBytes() } ?: return null
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(rawBytes, 0, rawBytes.size, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null

        var sample = 1
        val largest = maxOf(bounds.outWidth, bounds.outHeight)
        while (largest / sample > maxDim * 2) {
            sample *= 2
        }
        val opts = BitmapFactory.Options().apply { inSampleSize = sample }
        val decoded = BitmapFactory.decodeByteArray(rawBytes, 0, rawBytes.size, opts) ?: return null

        val exifOriented = applyExifOrientation(decoded, rawBytes)
        val w = exifOriented.width
        val h = exifOriented.height
        val scale = if (maxOf(w, h) > maxDim) maxDim.toFloat() / maxOf(w, h).toFloat() else 1.0f
        val bmp = if (scale < 1.0f) {
            Bitmap.createScaledBitmap(
                exifOriented,
                (w * scale).toInt().coerceAtLeast(1),
                (h * scale).toInt().coerceAtLeast(1),
                true
            )
        } else {
            exifOriented
        }
        val out = ByteArrayOutputStream()
        bmp.compress(Bitmap.CompressFormat.JPEG, quality, out)
        val jpeg = out.toByteArray()
        val name = uri.lastPathSegment?.substringAfterLast('/') ?: "wa_screenshot.jpg"
        return mapOf(
            "name" to name,
            "mimeType" to "image/jpeg",
            "width" to bmp.width,
            "height" to bmp.height,
            "sizeBytes" to jpeg.size,
            "base64" to Base64.encodeToString(jpeg, Base64.NO_WRAP)
        )
    }

    private fun applyExifOrientation(bitmap: Bitmap, rawBytes: ByteArray): Bitmap {
        return try {
            val exif = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                ExifInterface(ByteArrayInputStream(rawBytes))
            } else {
                return bitmap
            }
            val orientation = exif.getAttributeInt(
                ExifInterface.TAG_ORIENTATION,
                ExifInterface.ORIENTATION_NORMAL
            )
            val matrix = Matrix()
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
                else -> return bitmap
            }
            Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
        } catch (_: Exception) {
            bitmap
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_NOTIF_PERM) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotifPermResult?.success(granted)
            pendingNotifPermResult = null
        } else if (requestCode == REQ_AUDIO_PERM) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingAudioPermResult?.success(granted)
            pendingAudioPermResult = null
        }
    }

    private fun hasPostNotificationPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    private fun canExactAlarms(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            am.canScheduleExactAlarms()
        } else {
            true
        }
    }

    private fun readAppVersionCode(): Long {
        return try {
            val pInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(0L))
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                pInfo.longVersionCode
            } else {
                @Suppress("DEPRECATION")
                pInfo.versionCode.toLong()
            }
        } catch (_: Exception) {
            1L
        }
    }

    private fun canInstallPackages(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun openUnknownAppSourcesSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                val intent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:$packageName")
                ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
                startActivity(intent)
                return
            } catch (_: Exception) {}
        }
        openSettingsScreen(Settings.ACTION_SECURITY_SETTINGS)
    }

    private fun launchApkInstaller(filePath: String?): Boolean {
        if (filePath.isNullOrBlank()) return false
        val file = File(filePath)
        if (!file.exists()) return false
        return try {
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                file
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun openSettingsScreen(action: String) {
        try {
            val intent = Intent(action).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        } catch (_: Exception) {
            val fallback = Intent(Settings.ACTION_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(fallback)
        }
    }

    private fun readBatteryStats(): Map<String, Any?> {
        val filter = IntentFilter(Intent.ACTION_BATTERY_CHANGED)
        val batteryStatus = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(null, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(null, filter)
        }

        val levelRaw = batteryStatus?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = batteryStatus?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val pct = if (levelRaw >= 0 && scale > 0) (levelRaw * 100) / scale else -1

        val status = batteryStatus?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        val isCharging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
            status == BatteryManager.BATTERY_STATUS_FULL

        val statusLabel = when (status) {
            BatteryManager.BATTERY_STATUS_CHARGING -> "Mengisi Daya"
            BatteryManager.BATTERY_STATUS_DISCHARGING -> "Digunakan"
            BatteryManager.BATTERY_STATUS_FULL -> "Penuh"
            BatteryManager.BATTERY_STATUS_NOT_CHARGING -> "Tidak Mengisi"
            else -> "Tidak Diketahui"
        }

        val plugged = batteryStatus?.getIntExtra(BatteryManager.EXTRA_PLUGGED, -1) ?: -1
        val pluggedLabel = when (plugged) {
            BatteryManager.BATTERY_PLUGGED_AC -> "Charger AC"
            BatteryManager.BATTERY_PLUGGED_USB -> "USB"
            BatteryManager.BATTERY_PLUGGED_WIRELESS -> "Wireless"
            else -> "Baterai"
        }

        val health = batteryStatus?.getIntExtra(BatteryManager.EXTRA_HEALTH, -1) ?: -1
        val healthLabel = when (health) {
            BatteryManager.BATTERY_HEALTH_GOOD -> "Prima"
            BatteryManager.BATTERY_HEALTH_OVERHEAT -> "Panas Berlebih"
            BatteryManager.BATTERY_HEALTH_DEAD -> "Drop / Rusak"
            BatteryManager.BATTERY_HEALTH_OVER_VOLTAGE -> "Tegangan Tinggi"
            BatteryManager.BATTERY_HEALTH_COLD -> "Terlalu Dingin"
            else -> "Normal"
        }

        val tempTenths = batteryStatus?.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0) ?: 0
        val tempC = tempTenths / 10.0
        val voltageMv = batteryStatus?.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 0) ?: 0
        val technology = batteryStatus?.getStringExtra(BatteryManager.EXTRA_TECHNOLOGY) ?: "Li-ion"

        val bm = getSystemService(Context.BATTERY_SERVICE) as? BatteryManager
        val currentNowUa = bm?.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW) ?: 0

        return mapOf(
            "level" to pct,
            "isCharging" to isCharging,
            "statusLabel" to statusLabel,
            "pluggedLabel" to pluggedLabel,
            "healthLabel" to healthLabel,
            "temperatureC" to tempC,
            "voltageMv" to voltageMv,
            "currentMa" to (currentNowUa / 1000.0),
            "technology" to technology
        )
    }

    private fun hasUsageStatsPermission(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun readAppUsageStats(days: Int): Map<String, Any?> {
        if (!hasUsageStatsPermission()) {
            return mapOf(
                "granted" to false,
                "totalScreenTimeMs" to 0L,
                "apps" to emptyList<Map<String, Any?>>()
            )
        }

        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val endTime = System.currentTimeMillis()
        val cal = Calendar.getInstance()
        if (days <= 1) {
            cal.set(Calendar.HOUR_OF_DAY, 0)
            cal.set(Calendar.MINUTE, 0)
            cal.set(Calendar.SECOND, 0)
            cal.set(Calendar.MILLISECOND, 0)
        } else {
            cal.add(Calendar.DAY_OF_YEAR, -(days - 1))
            cal.set(Calendar.HOUR_OF_DAY, 0)
            cal.set(Calendar.MINUTE, 0)
            cal.set(Calendar.SECOND, 0)
            cal.set(Calendar.MILLISECOND, 0)
        }
        val startTime = cal.timeInMillis

        val stats = usm.queryAndAggregateUsageStats(startTime, endTime)
        val pm = packageManager
        val rows = mutableListOf<Map<String, Any?>>()
        var totalMs = 0L

        for ((pkg, usage) in stats) {
            val fgMs = usage.totalTimeInForeground
            if (fgMs < 10_000L) continue // ignore negligible noise (< 10s)
            if (pkg == "android" || pkg.contains("launcher")) continue

            val launchIntent = pm.getLaunchIntentForPackage(pkg)
            if (launchIntent == null && pkg != "com.spotify.music") continue

            val appName = try {
                val ai = pm.getApplicationInfo(pkg, 0)
                pm.getApplicationLabel(ai).toString()
            } catch (_: Exception) {
                pkg
            }

            val iconBase64 = getIconBase64(pm, pkg)
            totalMs += fgMs
            rows.add(
                mapOf(
                    "packageName" to pkg,
                    "appName" to appName,
                    "totalMs" to fgMs,
                    "lastUsedMs" to usage.lastTimeUsed,
                    "iconBase64" to iconBase64
                )
            )
        }

        rows.sortByDescending { (it["totalMs"] as? Long) ?: 0L }
        return mapOf(
            "granted" to true,
            "totalScreenTimeMs" to totalMs,
            "apps" to rows.take(25)
        )
    }

    private fun readInstalledApps(): List<Map<String, Any?>> {
        val pm = packageManager
        val intent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolveList = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0L))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(intent, 0)
        }

        val seen = HashSet<String>()
        val items = mutableListOf<Map<String, Any?>>()
        for (info in resolveList) {
            val pkg = info.activityInfo?.packageName ?: continue
            if (pkg == packageName || !seen.add(pkg)) continue
            val label = info.loadLabel(pm).toString()
            val iconB64 = try {
                drawableToBase64(info.loadIcon(pm))
            } catch (_: Exception) {
                null
            }
            items.add(
                mapOf(
                    "packageName" to pkg,
                    "appName" to label,
                    "iconBase64" to iconB64
                )
            )
        }

        items.sortBy { (it["appName"] as? String)?.lowercase(Locale.getDefault()) ?: "" }
        return items
    }

    private fun launchTargetApp(pkg: String?): Boolean {
        if (pkg.isNullOrBlank()) return false
        val intent = packageManager.getLaunchIntentForPackage(pkg) ?: return false
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun hasNotificationListenerAccess(): Boolean {
        val flat = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
        if (TextUtils.isEmpty(flat)) return false
        val names = flat.split(":")
        val target = ComponentName(this, SpotifyNotificationListener::class.java).flattenToString()
        return names.any { it.equals(target, ignoreCase = true) || it.contains(packageName) }
    }

    private fun readSpotifyLocalStats(): Map<String, Any?> {
        val prefs = getSharedPreferences(SpotifyNotificationListener.PREFS_NAME, Context.MODE_PRIVATE)
        val todayKey = "daily_" + SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val todaySeconds = prefs.getLong(todayKey, 0L)
        val totalSeconds = prefs.getLong("total_seconds", 0L)
        val currentTrack = prefs.getString("current_track", "") ?: ""
        val currentArtist = prefs.getString("current_artist", "") ?: ""
        val isPlaying = prefs.getBoolean("is_playing", false)
        val tracksRaw = prefs.getString("tracks_json", "{}") ?: "{}"

        val leaderboard = mutableListOf<Map<String, Any?>>()
        try {
            val json = JSONObject(tracksRaw)
            val keys = json.keys()
            while (keys.hasNext()) {
                val key = keys.next()
                val obj = json.optJSONObject(key) ?: continue
                leaderboard.add(
                    mapOf(
                        "key" to key,
                        "title" to obj.optString("title", "Unknown Track"),
                        "artist" to obj.optString("artist", "Unknown Artist"),
                        "seconds" to obj.optLong("seconds", 0L),
                        "plays" to obj.optInt("plays", 1),
                        "lastPlayedMs" to obj.optLong("lastPlayedMs", 0L)
                    )
                )
            }
        } catch (_: Exception) {
            // ignore malformed cache
        }
        leaderboard.sortByDescending { (it["seconds"] as? Long) ?: 0L }

        // Fallback Spotify app foreground time from UsageStats if available
        var spotifyAppMs = 0L
        if (hasUsageStatsPermission()) {
            val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val cal = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val map = usm.queryAndAggregateUsageStats(cal.timeInMillis, System.currentTimeMillis())
            spotifyAppMs = map["com.spotify.music"]?.totalTimeInForeground ?: 0L
        }

        return mapOf(
            "listenerGranted" to hasNotificationListenerAccess(),
            "todaySeconds" to todaySeconds,
            "totalSeconds" to totalSeconds,
            "spotifyAppMsToday" to spotifyAppMs,
            "currentTrack" to currentTrack,
            "currentArtist" to currentArtist,
            "isPlaying" to isPlaying,
            "leaderboard" to leaderboard.take(15)
        )
    }

    private fun getIconBase64(pm: PackageManager, pkg: String): String? {
        return try {
            val drawable = pm.getApplicationIcon(pkg)
            drawableToBase64(drawable)
        } catch (_: Exception) {
            null
        }
    }

    private fun drawableToBase64(drawable: Drawable): String? {
        val size = 72
        val bitmap = if (drawable is BitmapDrawable && drawable.bitmap != null) {
            Bitmap.createScaledBitmap(drawable.bitmap, size, size, true)
        } else {
            val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            bmp
        }
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 85, out)
        return Base64.encodeToString(out.toByteArray(), Base64.NO_WRAP)
    }
}
