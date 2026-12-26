package id.haikaldev.electronichaikal

import android.app.Notification
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class SpotifyNotificationListener : NotificationListenerService() {

    companion object {
        const val PREFS_NAME = "ehaikal_spotify_stats"
        private const val SPOTIFY_PKG = "com.spotify.music"
    }

    private val handler = Handler(Looper.getMainLooper())
    private var activeTitle: String = ""
    private var activeArtist: String = ""
    private var isPlaying: Boolean = false
    private var lastTickMs: Long = 0L

    private val ticker = object : Runnable {
        override fun run() {
            if (isPlaying && activeTitle.isNotBlank()) {
                val now = System.currentTimeMillis()
                val elapsedSec = ((now - lastTickMs) / 1000L).coerceIn(1L, 15L)
                lastTickMs = now
                recordPlaybackSeconds(activeTitle, activeArtist, elapsedSec, incrementPlay = false)
                handler.postDelayed(this, 5000L)
            }
        }
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        syncActiveNotifications()
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn?.packageName != SPOTIFY_PKG) return
        handleSpotifyNotification(sbn)
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        if (sbn?.packageName != SPOTIFY_PKG) return
        stopTracking()
    }

    override fun onDestroy() {
        handler.removeCallbacks(ticker)
        super.onDestroy()
    }

    private fun syncActiveNotifications() {
        try {
            val active = activeNotifications ?: return
            val spotify = active.firstOrNull { it.packageName == SPOTIFY_PKG }
            if (spotify != null) {
                handleSpotifyNotification(spotify)
            }
        } catch (_: Exception) {
            // ignore
        }
    }

    private fun handleSpotifyNotification(sbn: StatusBarNotification) {
        val extras = sbn.notification.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim() ?: ""
        val artist = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim() ?: ""
        if (title.isBlank()) return

        val ongoing = (sbn.notification.flags and Notification.FLAG_ONGOING_EVENT) != 0
        val trackChanged = title != activeTitle || artist != activeArtist

        activeTitle = title
        activeArtist = artist
        isPlaying = ongoing

        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit()
            .putString("current_track", title)
            .putString("current_artist", artist)
            .putBoolean("is_playing", ongoing)
            .apply()

        if (trackChanged) {
            recordPlaybackSeconds(title, artist, 1L, incrementPlay = true)
        }

        handler.removeCallbacks(ticker)
        if (ongoing) {
            lastTickMs = System.currentTimeMillis()
            handler.postDelayed(ticker, 5000L)
        }
    }

    private fun stopTracking() {
        isPlaying = false
        handler.removeCallbacks(ticker)
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean("is_playing", false)
            .apply()
    }

    private fun recordPlaybackSeconds(
        title: String,
        artist: String,
        seconds: Long,
        incrementPlay: Boolean
    ) {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val todayKey = "daily_" + SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val currentToday = prefs.getLong(todayKey, 0L)
        val currentTotal = prefs.getLong("total_seconds", 0L)
        val rawTracks = prefs.getString("tracks_json", "{}") ?: "{}"

        val json = try {
            JSONObject(rawTracks)
        } catch (_: Exception) {
            JSONObject()
        }

        val trackKey = if (artist.isNotBlank()) "$artist - $title" else title
        val entry = json.optJSONObject(trackKey) ?: JSONObject()
        val prevSec = entry.optLong("seconds", 0L)
        val prevPlays = entry.optInt("plays", 0)

        entry.put("title", title)
        entry.put("artist", artist)
        entry.put("seconds", prevSec + seconds)
        entry.put("plays", if (incrementPlay) prevPlays + 1 else if (prevPlays == 0) 1 else prevPlays)
        entry.put("lastPlayedMs", System.currentTimeMillis())
        json.put(trackKey, entry)

        prefs.edit()
            .putLong(todayKey, currentToday + seconds)
            .putLong("total_seconds", currentTotal + seconds)
            .putString("tracks_json", json.toString())
            .apply()
    }
}
