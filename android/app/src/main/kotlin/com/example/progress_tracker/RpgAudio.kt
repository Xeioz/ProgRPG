package com.example.progress_tracker

import android.content.Context
import android.app.Activity
import android.app.NotificationManager
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.plugin.common.MethodChannel

/** Short, original bundled effects. Never changes system volume, ringer or DND. */
class RpgAudio(private val activity: Activity) {
    private data class Spec(val resource: Int, val priority: Int, val duration: Long, val gain: Float)
    private val specs = mapOf(
        "click" to Spec(R.raw.ui_click, 0, 70, .45f),
        "quest" to Spec(R.raw.quest_complete, 1, 480, .7f),
        "focus" to Spec(R.raw.focus_complete, 2, 900, .75f),
        "level" to Spec(R.raw.level_up, 3, 1250, .75f),
        "reminder" to Spec(R.raw.reminder_chime, 4, 1250, .75f)
    )
    private val handler = Handler(Looper.getMainLooper())
    private val ids = mutableMapOf<String, Int>()
    private val loaded = mutableSetOf<Int>()
    private val failed = mutableSetOf<Int>()
    private var foreground = false
    private var released = false
    private var stream = 0
    private var priority = -1
    private var playingUntil = 0L
    private var startedAt = 0L
    private data class Pending(val name: String, val result: MethodChannel.Result, val timeout: Runnable)
    private var pending: Pending? = null
    private val pool = SoundPool.Builder().setMaxStreams(2).setAudioAttributes(
        AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()).build()

    init {
        pool.setOnLoadCompleteListener { _, sample, status ->
            handler.post {
                if (!released) {
                    if (status == 0) loaded.add(sample) else failed.add(sample)
                    pending?.takeIf { ids[it.name] == sample }?.let { waiting ->
                        handler.removeCallbacks(waiting.timeout)
                        pending = null
                        if (status == 0) start(waiting.name, waiting.result)
                        else waiting.result.error("AUDIO_LOAD", "Could not load the bundled effect.", null)
                    }
                }
            }
        }
        specs.forEach { (name, spec) -> ids[name] = pool.load(activity, spec.resource, 1) }
    }

    fun setForeground(visible: Boolean) {
        foreground = visible
        if (!visible) {
            cancelPending()
            if (stream != 0) pool.stop(stream)
            stream = 0
            playingUntil = 0
        }
    }

    private fun allowed(): Boolean {
      return try {
        if (released || !foreground || !activity.hasWindowFocus()) return false
        val manager = activity.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (manager.ringerMode != AudioManager.RINGER_MODE_NORMAL || manager.getStreamVolume(AudioManager.STREAM_MUSIC) == 0) return false
        val notifications = activity.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val filter = notifications.currentInterruptionFilter
        filter == NotificationManager.INTERRUPTION_FILTER_ALL || filter == NotificationManager.INTERRUPTION_FILTER_UNKNOWN
      } catch (_: RuntimeException) { false }
    }

    fun play(name: String, result: MethodChannel.Result) {
        if (name !in specs) { result.error("AUDIO_CUE", "Unknown sound.", null); return }
        if (!allowed()) { result.success(false); return }
        val sample = ids[name]
        if (sample == null || sample == 0 || sample in failed) {
            result.error("AUDIO_LOAD", "Could not load the bundled effect.", null); return
        }
        if (sample in loaded) { start(name, result); return }
        // One bounded pending request avoids click bursts and the old first-click loading failure.
        if (pending?.let { specs.getValue(it.name).priority > specs.getValue(name).priority } == true) {
            result.success(false); return
        }
        cancelPending()
        val timeout = Runnable {
            pending?.result?.error("AUDIO_TIMEOUT", "Audio is still loading. Try again.", null)
            pending = null
        }
        pending = Pending(name, result, timeout)
        handler.postDelayed(timeout, 2000)
    }

    private fun start(name: String, result: MethodChannel.Result) {
        if (!allowed()) { result.success(false); return }
        val spec = specs.getValue(name)
        val now = SystemClock.uptimeMillis()
        if (now < playingUntil && (spec.priority < priority || (spec.priority == priority && now - startedAt < 150))) {
            result.success(false); return
        }
        if (stream != 0) pool.stop(stream)
        stream = pool.play(ids.getValue(name), spec.gain, spec.gain, spec.priority, 0, 1f)
        if (stream == 0) { result.error("AUDIO_PLAYBACK", "Android could not start sound playback.", null); return }
        priority = spec.priority
        startedAt = now
        playingUntil = now + spec.duration
        result.success(true)
    }

    private fun cancelPending() {
        pending?.let { handler.removeCallbacks(it.timeout); it.result.success(false) }
        pending = null
    }

    fun release() {
        if (released) return
        cancelPending()
        released = true
        handler.removeCallbacksAndMessages(null)
        pool.release()
    }
}
