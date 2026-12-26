package id.haikaldev.electronichaikal

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import org.json.JSONObject
import java.util.Calendar

class ReminderAlarmReceiver : BroadcastReceiver() {

    companion object {
        const val PREFS_NAME = "ehaikal_reminders_alarms"
        const val CHANNEL_REMINDER = "ehaikal_reminders_v1"
        const val CHANNEL_ALARM = "ehaikal_alarms_v1"

        const val ACTION_FIRE = "id.haikaldev.electronichaikal.ACTION_FIRE_REMINDER"
        const val ACTION_DISMISS = "id.haikaldev.electronichaikal.ACTION_DISMISS_ALARM"
        const val ACTION_SNOOZE = "id.haikaldev.electronichaikal.ACTION_SNOOZE_ALARM"

        const val EXTRA_ID = "reminder_id"
        const val EXTRA_TITLE = "reminder_title"
        const val EXTRA_BODY = "reminder_body"
        const val EXTRA_IS_ALARM = "is_alarm"
        const val EXTRA_REPEAT = "repeat_rule"
        const val EXTRA_SOUND = "sound_enabled"

        @Volatile
        private var activeRingtone: Ringtone? = null
        private val mainHandler = Handler(Looper.getMainLooper())

        fun ensureChannels(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

            if (nm.getNotificationChannel(CHANNEL_REMINDER) == null) {
                val remChannel = NotificationChannel(
                    CHANNEL_REMINDER,
                    "Pengingat & To-Do E-Haikal's!",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Notifikasi push pengingat jadwal, tabungan, dan daftar tugas."
                    enableVibration(true)
                }
                nm.createNotificationChannel(remChannel)
            }

            if (nm.getNotificationChannel(CHANNEL_ALARM) == null) {
                val alarmSound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                val attrs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                val alarmChannel = NotificationChannel(
                    CHANNEL_ALARM,
                    "Alarm Penting E-Haikal's!",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Alarm berbunyi penuh untuk jadwal dan pengingat penting."
                    enableVibration(true)
                    setSound(alarmSound, attrs)
                }
                nm.createNotificationChannel(alarmChannel)
            }
        }

        fun stopAlarmAudio() {
            try {
                activeRingtone?.stop()
            } catch (_: Exception) {}
            activeRingtone = null
        }

        fun schedule(
            context: Context,
            id: String,
            title: String,
            body: String,
            triggerAtMs: Long,
            repeatRule: String,
            isAlarm: Boolean,
            soundEnabled: Boolean
        ): Boolean {
            ensureChannels(context)
            saveEntry(context, id, title, body, triggerAtMs, repeatRule, isAlarm, soundEnabled)

            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val reqCode = id.hashCode() and 0x7FFFFFFF
            val intent = Intent(context, ReminderAlarmReceiver::class.java).apply {
                action = ACTION_FIRE
                putExtra(EXTRA_ID, id)
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_BODY, body)
                putExtra(EXTRA_IS_ALARM, isAlarm)
                putExtra(EXTRA_REPEAT, repeatRule)
                putExtra(EXTRA_SOUND, soundEnabled)
            }
            val pi = PendingIntent.getBroadcast(
                context,
                reqCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            return try {
                if (isAlarm) {
                    val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
                        ?: Intent(context, MainActivity::class.java)
                    val showPi = PendingIntent.getActivity(
                        context,
                        reqCode + 1,
                        launchIntent,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    )
                    val clockInfo = AlarmManager.AlarmClockInfo(triggerAtMs, showPi)
                    am.setAlarmClock(clockInfo, pi)
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        am.canScheduleExactAlarms()
                    } else {
                        true
                    }
                    if (canExact) {
                        am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
                    } else {
                        am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
                    }
                } else {
                    am.setExact(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
                }
                true
            } catch (_: Exception) {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
                    } else {
                        am.set(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
                    }
                    true
                } catch (_: Exception) {
                    false
                }
            }
        }

        fun cancel(context: Context, id: String) {
            removeEntry(context, id)
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val reqCode = id.hashCode() and 0x7FFFFFFF
            val intent = Intent(context, ReminderAlarmReceiver::class.java).apply {
                action = ACTION_FIRE
            }
            val pi = PendingIntent.getBroadcast(
                context,
                reqCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            am.cancel(pi)
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.cancel(reqCode)
        }

        fun showNotification(
            context: Context,
            notifId: Int,
            id: String,
            title: String,
            body: String,
            isAlarm: Boolean,
            soundEnabled: Boolean
        ) {
            ensureChannels(context)
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

            val openIntent = (context.packageManager.getLaunchIntentForPackage(context.packageName)
                ?: Intent(context, MainActivity::class.java)).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra("open_tab", "essentials")
            }
            val openPi = PendingIntent.getActivity(
                context,
                notifId,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(context, if (isAlarm) CHANNEL_ALARM else CHANNEL_REMINDER)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
            }

            builder
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(if (title.isBlank()) "E-Haikal's! Pengingat" else title)
                .setContentText(if (body.isBlank()) "Waktunya cek daftar tugas & pengingatmu." else body)
                .setStyle(
                    Notification.BigTextStyle().bigText(
                        if (body.isBlank()) "Waktunya cek daftar tugas & pengingatmu." else body
                    )
                )
                .setContentIntent(openPi)
                .setAutoCancel(!isAlarm)
                .setOngoing(isAlarm)

            if (isAlarm) {
                val dismissIntent = Intent(context, ReminderAlarmReceiver::class.java).apply {
                    action = ACTION_DISMISS
                    putExtra(EXTRA_ID, id)
                }
                val dismissPi = PendingIntent.getBroadcast(
                    context,
                    notifId + 2,
                    dismissIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                val snoozeIntent = Intent(context, ReminderAlarmReceiver::class.java).apply {
                    action = ACTION_SNOOZE
                    putExtra(EXTRA_ID, id)
                    putExtra(EXTRA_TITLE, title)
                    putExtra(EXTRA_BODY, body)
                }
                val snoozePi = PendingIntent.getBroadcast(
                    context,
                    notifId + 3,
                    snoozeIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                @Suppress("DEPRECATION")
                builder.addAction(0, "Matikan", dismissPi)
                @Suppress("DEPRECATION")
                builder.addAction(0, "Tunda 5m", snoozePi)
            }

            nm.notify(notifId, builder.build())

            if (isAlarm && soundEnabled) {
                playAlarmAudio(context)
            }
        }

        private fun playAlarmAudio(context: Context) {
            try {
                stopAlarmAudio()
                val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                    ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                val rt = RingtoneManager.getRingtone(context.applicationContext, uri)
                if (rt != null) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                        rt.isLooping = true
                    }
                    rt.play()
                    activeRingtone = rt
                    mainHandler.postDelayed({ stopAlarmAudio() }, 45_000L)
                }
            } catch (_: Exception) {}

            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                    vm.defaultVibrator.vibrate(
                        VibrationEffect.createOneShot(900L, VibrationEffect.DEFAULT_AMPLITUDE)
                    )
                } else {
                    @Suppress("DEPRECATION")
                    val v = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        v.vibrate(VibrationEffect.createOneShot(900L, VibrationEffect.DEFAULT_AMPLITUDE))
                    } else {
                        @Suppress("DEPRECATION")
                        v.vibrate(900L)
                    }
                }
            } catch (_: Exception) {}
        }

        private fun saveEntry(
            context: Context,
            id: String,
            title: String,
            body: String,
            triggerAtMs: Long,
            repeatRule: String,
            isAlarm: Boolean,
            soundEnabled: Boolean
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val json = JSONObject(prefs.getString("items", "{}") ?: "{}")
            val obj = JSONObject().apply {
                put("title", title)
                put("body", body)
                put("triggerAtMs", triggerAtMs)
                put("repeatRule", repeatRule)
                put("isAlarm", isAlarm)
                put("soundEnabled", soundEnabled)
            }
            json.put(id, obj)
            prefs.edit().putString("items", json.toString()).apply()
        }

        private fun removeEntry(context: Context, id: String) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val json = JSONObject(prefs.getString("items", "{}") ?: "{}")
            if (json.has(id)) {
                json.remove(id)
                prefs.edit().putString("items", json.toString()).apply()
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        when (action) {
            ACTION_FIRE -> {
                val id = intent.getStringExtra(EXTRA_ID) ?: System.currentTimeMillis().toString()
                val title = intent.getStringExtra(EXTRA_TITLE) ?: "Pengingat E-Haikal's!"
                val body = intent.getStringExtra(EXTRA_BODY) ?: ""
                val isAlarm = intent.getBooleanExtra(EXTRA_IS_ALARM, false)
                val repeat = intent.getStringExtra(EXTRA_REPEAT) ?: "none"
                val sound = intent.getBooleanExtra(EXTRA_SOUND, true)
                val notifId = id.hashCode() and 0x7FFFFFFF

                showNotification(context, notifId, id, title, body, isAlarm, sound)

                if (repeat == "daily" || repeat == "weekdays") {
                    val cal = Calendar.getInstance().apply {
                        add(Calendar.DAY_OF_YEAR, 1)
                        if (repeat == "weekdays") {
                            while (get(Calendar.DAY_OF_WEEK) == Calendar.SATURDAY ||
                                get(Calendar.DAY_OF_WEEK) == Calendar.SUNDAY
                            ) {
                                add(Calendar.DAY_OF_YEAR, 1)
                            }
                        }
                    }
                    schedule(context, id, title, body, cal.timeInMillis, repeat, isAlarm, sound)
                } else {
                    removeEntry(context, id)
                }
            }

            ACTION_DISMISS -> {
                stopAlarmAudio()
                val id = intent.getStringExtra(EXTRA_ID) ?: return
                val notifId = id.hashCode() and 0x7FFFFFFF
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                nm.cancel(notifId)
            }

            ACTION_SNOOZE -> {
                stopAlarmAudio()
                val id = intent.getStringExtra(EXTRA_ID) ?: return
                val title = intent.getStringExtra(EXTRA_TITLE) ?: "Alarm E-Haikal's!"
                val body = intent.getStringExtra(EXTRA_BODY) ?: ""
                val notifId = id.hashCode() and 0x7FFFFFFF
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                nm.cancel(notifId)
                val nextMs = System.currentTimeMillis() + 5 * 60 * 1000L
                schedule(context, id, title, body, nextMs, "none", true, true)
            }

            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val json = JSONObject(prefs.getString("items", "{}") ?: "{}")
                val now = System.currentTimeMillis()
                val keys = json.keys()
                while (keys.hasNext()) {
                    val id = keys.next()
                    val obj = json.optJSONObject(id) ?: continue
                    val trigger = obj.optLong("triggerAtMs", 0L)
                    val repeat = obj.optString("repeatRule", "none")
                    val title = obj.optString("title", "Pengingat")
                    val body = obj.optString("body", "")
                    val isAlarm = obj.optBoolean("isAlarm", false)
                    val sound = obj.optBoolean("soundEnabled", true)
                    if (trigger > now) {
                        schedule(context, id, title, body, trigger, repeat, isAlarm, sound)
                    } else if (repeat == "daily" || repeat == "weekdays") {
                        val cal = Calendar.getInstance().apply {
                            timeInMillis = trigger
                            while (timeInMillis <= now) {
                                add(Calendar.DAY_OF_YEAR, 1)
                            }
                        }
                        schedule(context, id, title, body, cal.timeInMillis, repeat, isAlarm, sound)
                    }
                }
            }
        }
    }
}
