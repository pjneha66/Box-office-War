package com.pjneha66.boxofficewar

import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.min
import kotlin.math.sin
/**
 * A small generative studio score, synthesized on the phone.
 *
 * Four moods follow the app's four themes. Each mood is a slow four-chord
 * progression played by a warm pad, a soft bass, a sparse bell arpeggio, a
 * breath of tape hiss and a short feedback delay for air. Nothing is looped
 * from a file and nothing is downloaded, so the ambience works offline and
 * costs no assets. It obeys the ringer mode and stops whenever the app is
 * closed or the player turns sound off.
 */
object NativeAmbient {
    private const val CHUNK = 2048
    private val executor = ExecutorsHolder.single
    @Volatile private var running: Boolean = false
    @Volatile private var generation: Int = 0
    @Volatile private var trackRef: AudioTrack? = null
    @Volatile private var moodRef: String = "frontpage"
    fun isPlaying(): Boolean = running

    fun isAvailable(context: Context): Boolean {
        return try {
            context.packageManager.hasSystemFeature(PackageManager.FEATURE_AUDIO_OUTPUT)
        } catch (_: Exception) {
            false
        }
    }

    private fun audible(context: Context): Boolean {
        return try {
            val audio = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return false
            audio.ringerMode == AudioManager.RINGER_MODE_NORMAL
        } catch (_: Exception) {
            true
        }
    }

    /** Start (or switch) the score. Safe to call repeatedly. */
    fun start(context: Context, mood: String) {
        val key = moodKey(mood)
        if (!audible(context) || !isAvailable(context)) {
            stop()
            return
        }
        if (running && key == moodRef) return
        val myGeneration = ++generation
        moodRef = key
        running = true
        val app = context.applicationContext
        pendingContext = app
        app.getSharedPreferences("bow_native", Context.MODE_PRIVATE).edit()
            .putBoolean("ambientOn", true).putString("ambientMood", key).apply()
        executor.execute {
            playLoop(app, key, myGeneration)
        }
    }

    fun stop() {
        running = false
        generation++
        pendingContext?.getSharedPreferences("bow_native", Context.MODE_PRIVATE)?.edit()
            ?.putBoolean("ambientOn", false)?.apply()
        val t = trackRef
        trackRef = null
        if (t != null) {
            try {
                t.pause()
            } catch (_: Exception) {
            }
            try {
                t.stop()
            } catch (_: Exception) {
            }
            try {
                t.release()
            } catch (_: Exception) {
            }
        }
    }

    @Volatile private var pendingContext: Context? = null

    /** Called when the activity goes to the background: silence without changing the setting. */
    fun pauseForBackground() {
        running = false
        generation++
        val t = trackRef
        trackRef = null
        if (t != null) {
            try { t.pause() } catch (_: Exception) { }
            try { t.stop() } catch (_: Exception) { }
            try { t.release() } catch (_: Exception) { }
        }
    }

    /** Called when the activity returns to the foreground. */
    fun resumeFromBackground(context: Context) {
        val prefs = context.applicationContext.getSharedPreferences("bow_native", Context.MODE_PRIVATE)
        if (!prefs.getBoolean("ambientOn", false)) return
        if (running) return
        start(context, prefs.getString("ambientMood", "frontpage") ?: "frontpage")
    }

    fun moodKey(mood: String): String {
        return when (mood.lowercase()) {
            "midnight" -> "midnight"
            "noir" -> "noir"
            "emerald" -> "emerald"
            else -> "frontpage"
        }
    }

    private fun playLoop(context: Context, mood: String, myGeneration: Int) {
        if (myGeneration != generation) return
        val synth = AmbientSynth(mood)
        var track: AudioTrack? = null
        try {
            // Stop any previous score voice still winding down.
            trackRef?.let { old -> try { old.stop() } catch (_: Exception) { }; try { old.release() } catch (_: Exception) { } }
            if (myGeneration != generation) return
            track = createTrack()
            trackRef = track
            val pcm = ShortArray(CHUNK)
            track.play()
            while (running && myGeneration == generation) {
                synth.render(pcm)
                val written = track.write(pcm, 0, pcm.size)
                if (written <= 0) break
            }
        } catch (_: Exception) {
            // Ambience is optional; game audio cues still work without it.
        } finally {
            if (track != null) {
                try {
                    if (track.playState == AudioTrack.PLAYSTATE_PLAYING) track.stop()
                } catch (_: Exception) {
                }
                try {
                    track.release()
                } catch (_: Exception) {
                }
                if (trackRef === track) trackRef = null
            }
            if (myGeneration == generation) running = false
        }
    }

    private fun createTrack(): AudioTrack {
        val minBytes = AudioTrack.getMinBufferSize(
            AmbientSynth.RATE,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
        ).coerceAtLeast(4096)
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()
        val format = AudioFormat.Builder()
            .setSampleRate(AmbientSynth.RATE)
            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
            .build()
        val buffer = maxOf(minBytes, CHUNK * 2 * 4)
        return AudioTrack.Builder()
            .setAudioAttributes(attributes)
            .setAudioFormat(format)
            .setBufferSizeInBytes(buffer)
            .setTransferMode(AudioTrack.MODE_STREAM)
            .build()
    }

    private object ExecutorsHolder {
        val single: java.util.concurrent.ExecutorService = java.util.concurrent.Executors.newSingleThreadExecutor { r ->
            Thread(r, "bow-ambient").apply { isDaemon = true }
        }
    }
}

/**
 * Per-mood chord table and streaming synthesis state. Every sample is built
 * from a pad, bass, bell, tape noise and a circular delay line.
 */
private class AmbientSynth(mood: String) {

    companion object {
        const val RATE = 22050
        private const val CHORD_SECONDS = 2.4f
        private const val ARP_STEP = 0.6f
        private const val DELAY_SECONDS = 0.42f
        private const val TAU = 6.2831855f
    }

    // chords[i] = [root, third, fifth, colour, bass]
    private val chords: Array<FloatArray> = tableFor(mood)
    private val padPhase = FloatArray(4)
    private var bassPhase = 0f
    private var bellPhase = 0f
    private var bellEnv = 0f
    private var bellFreq = 440f

    private val delay = FloatArray((RATE * DELAY_SECONDS).toInt().coerceAtLeast(256))
    private var delayIndex = 0
    private var smoothed = 0f
    private var noiseState = 0x13579BDF
    private var elapsed = 0f
    private var lastArpStep = -1

    fun render(out: ShortArray) {
        val frames = out.size
        var i = 0
        while (i < frames) {
            val block = min(32, frames - i)
            renderBlock(out, i, block)
            i += block
        }
    }

    private fun renderBlock(out: ShortArray, offset: Int, count: Int) {
        val cycle = elapsed / CHORD_SECONDS
        val chordIdx = cycle.toInt() % 4
        val chordT = elapsed - (cycle.toInt() * CHORD_SECONDS)
        val next = chords[(chordIdx + 1) % 4]
        val cur = chords[chordIdx]

        // Pad envelope: slow swell in and out so chord retunes are inaudible.
        val fadeIn = smoothStep(min(1f, chordT / 0.70f))
        val fadeOut = smoothStep(min(1f, (CHORD_SECONDS - chordT) / 0.65f))
        val padEnv = fadeIn * fadeOut
        val bassEnv = smoothStep(min(1f, chordT / 0.35f)) * smoothStep(min(1f, (CHORD_SECONDS - chordT) / 0.55f))

        // Bell arpeggio steps on a slow grid; some steps rest.
        val step = (elapsed / ARP_STEP).toInt()
        if (step != lastArpStep) {
            lastArpStep = step
            val h = hashInt(step * 7349 + 17)
            if ((h and 0xFF) > 104) {
                val note = when ((h ushr 8) % 4) {
                    0 -> cur[0] * 4f
                    1 -> cur[1] * 4f
                    2 -> cur[2] * 4f
                    else -> cur[3] * 4f
                }
                bellFreq = note.coerceIn(220f, 1320f)
                bellPhase = 0f
                bellEnv = 0.55f + 0.35f * ((h ushr 16 and 0xFF) / 255f)
            }
        }

        val padDt = 1f / RATE.toFloat()
        val master = 0.46f * smoothStep(min(1f, elapsed / 1.4f))

        for (k in 0 until count) {
            val t = elapsed

            // Four-voice pad: detuned pairs give a gentle chorus.
            var pad = 0f
            for (v in 0 until 4) {
                val baseFreq = cur[v]
                val detune = 1f + 0.0022f * sin(TAU * (0.11f + v * 0.07f) * t + v * 1.7f)
                padPhase[v] += (baseFreq * detune) * padDt
                if (padPhase[v] > 1f) padPhase[v] -= 1f
                val swell = 0.72f + 0.28f * sin(TAU * (0.07f + v * 0.013f) * t + v * 2.1f)
                val ph = TAU * padPhase[v]
                // Soft triangle-ish shape from two sines for warmth.
                val voice = sin(ph) * 0.70f + sin(ph * 2f) * 0.14f + sin(ph * 3f) * 0.05f
                val weight = if (v == 0) 0.34f else if (v == 3) 0.16f else 0.24f
                pad += voice * swell * weight
            }
            pad *= padEnv * 0.62f

            // Soft bass following the chord root.
            val bassFreq = cur[4]
            bassPhase += bassFreq * padDt
            if (bassPhase > 1f) bassPhase -= 1f
            val bass = (sin(TAU * bassPhase) * 0.82f + sin(TAU * 2f * bassPhase) * 0.12f) * bassEnv * 0.48f

            // Bell: a bright decaying partial.
            if (bellEnv > 0.0005f) {
                bellPhase += bellFreq * padDt
                if (bellPhase > 1f) bellPhase -= 1f
                bellEnv *= 0.99962f
            }
            val bell = if (bellEnv > 0.0005f) {
                val p = TAU * bellPhase
                (sin(p) + 0.35f * sin(p * 2.01f) + 0.14f * sin(p * 3.02f)) * bellEnv * 0.16f
            } else 0f

            // Tape hiss and an occasional soft crackle grain.
            noiseState = noiseState * 1664525 + 1013904223
            val white = ((noiseState ushr 8) and 0xFFFF) / 32767.5f - 1f
            smoothed += (white - smoothed) * 0.08f
            val grainGate = if (((noiseState ushr 20) and 0x3FF) == 0) 0.035f else 0f
            val noise = smoothed * 0.010f + white * grainGate

            // Slight movement from the next chord's root ghosted in the pad tail.
            val ghost = sin(TAU * next[4] * t) * 0.020f * fadeOut * (1f - fadeIn)

            val dry = (pad + bass + bell + noise + ghost) * master
            val wet = delay[delayIndex]
            delay[delayIndex] = dry * 0.72f + wet * 0.34f
            delayIndex++
            if (delayIndex >= delay.size) delayIndex = 0
            val mix = dry * 0.78f + wet * 0.32f

            val sample = (mix * 31000f).toInt().coerceIn(-32767, 32767).toShort()
            out[offset + k] = sample
            elapsed += padDt
        }
    }

    private fun smoothStep(x: Float): Float {
        val c = x.coerceIn(0f, 1f)
        return c * c * (3f - 2f * c)
    }

    private fun hashInt(v: Int): Int {
        var x = v
        x = (x xor (x ushr 16)) * -2048144789
        x = (x xor (x ushr 13)) * -1028477387
        x = x xor (x ushr 16)
        return x and 0x7FFFFFFF
    }

    private fun tableFor(mood: String): Array<FloatArray> {
        return when (mood) {
            "midnight" -> arrayOf(
                floatArrayOf(110.00f, 130.81f, 164.81f, 220.00f, 55.00f),
                floatArrayOf(87.31f, 110.00f, 130.81f, 174.61f, 43.65f),
                floatArrayOf(130.81f, 164.81f, 196.00f, 261.63f, 65.41f),
                floatArrayOf(98.00f, 123.47f, 146.83f, 196.00f, 49.00f),
            )
            "noir" -> arrayOf(
                floatArrayOf(146.83f, 174.61f, 220.00f, 261.63f, 73.42f),
                floatArrayOf(98.00f, 116.54f, 146.83f, 196.00f, 49.00f),
                floatArrayOf(110.00f, 138.59f, 164.81f, 196.00f, 55.00f),
                floatArrayOf(146.83f, 164.81f, 220.00f, 329.63f, 73.42f),
            )
            "emerald" -> arrayOf(
                floatArrayOf(98.00f, 123.47f, 146.83f, 196.00f, 49.00f),
                floatArrayOf(82.41f, 98.00f, 123.47f, 164.81f, 41.20f),
                floatArrayOf(130.81f, 164.81f, 196.00f, 261.63f, 65.41f),
                floatArrayOf(146.83f, 185.00f, 220.00f, 293.66f, 73.42f),
            )
            else -> arrayOf(
                floatArrayOf(146.83f, 185.00f, 220.00f, 293.66f, 73.42f),
                floatArrayOf(123.47f, 146.83f, 185.00f, 246.94f, 61.74f),
                floatArrayOf(98.00f, 123.47f, 146.83f, 196.00f, 49.00f),
                floatArrayOf(110.00f, 138.59f, 164.81f, 220.00f, 55.00f),
            )
        }
    }
}
