package com.pjneha66.boxofficewar

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.content.pm.PackageManager
import java.util.concurrent.Executors
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin

/**
 * A tiny native sound kit, synthesized at runtime with no audio assets.
 *
 * Every cue is built from short voices (oscillators, noise and envelopes)
 * rendered to 16-bit mono PCM and played through a static AudioTrack. This
 * keeps the APK tiny, gives the game an offline sound identity and respects
 * the phone's silent / vibrate ringer modes.
 */
object NativeTones {

    private const val RATE = 22050
    private const val MAX_SECONDS = 0.95f
    private const val TAU = 2.0 * PI

    private const val SINE = 0
    private const val TRIANGLE = 1
    private const val SQUARE = 2
    private const val SAW = 3
    private const val NOISE = 4
    private const val BELL = 5

    private val executor = Executors.newSingleThreadExecutor()
    @Volatile private var current: AudioTrack? = null
    @Volatile private var generation: Int = 0

    fun isAvailable(context: Context): Boolean {
        return try {
            context.packageManager.hasSystemFeature(PackageManager.FEATURE_AUDIO_OUTPUT)
        } catch (_: Exception) {
            false
        }
    }

    /** True when the ringer allows media/sonification sound. */
    private fun audible(context: Context): Boolean {
        return try {
            val audio = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return false
            audio.ringerMode == AudioManager.RINGER_MODE_NORMAL
        } catch (_: Exception) {
            true
        }
    }

    fun play(context: Context, kind: String) {
        if (!isAvailable(context) || !audible(context)) return
        val myGeneration = ++generation
        val key = kind.lowercase()
        executor.execute {
            try {
                if (myGeneration != generation) return@execute
                val pcm = render(key)
                if (myGeneration != generation) return@execute
                val track = createTrack(pcm)
                current = track
                track.write(pcm, 0, pcm.size)
                track.play()
                val ms = (pcm.size * 1000L) / RATE + 70L
                Thread.sleep(ms)
                if (current === track) {
                    release(track)
                    current = null
                }
            } catch (_: Exception) {
                // Sound is a nicety; never let it disturb gameplay.
            }
        }
    }

    fun stop() {
        generation++
        executor.execute {
            current?.let { release(it) }
            current = null
        }
    }

    private fun createTrack(pcm: ShortArray): AudioTrack {
        val bytes = (pcm.size * 2).coerceAtLeast(2)
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val format = AudioFormat.Builder()
            .setSampleRate(RATE)
            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
            .build()
        return AudioTrack.Builder()
            .setAudioAttributes(attributes)
            .setAudioFormat(format)
            .setBufferSizeInBytes(bytes)
            .setTransferMode(AudioTrack.MODE_STATIC)
            .build()
    }

    private fun release(track: AudioTrack) {
        try {
            if (track.playState == AudioTrack.PLAYSTATE_PLAYING) track.stop()
        } catch (_: Exception) {
        }
        try {
            track.release()
        } catch (_: Exception) {
        }
    }

    // -----------------------------------------------------------------------
    // Voice description
    // -----------------------------------------------------------------------

    private data class Voice(
        val start: Float,
        val dur: Float,
        val f0: Float,
        val f1: Float,
        val amp: Float,
        val wave: Int,
        val attack: Float,
        val release: Float,
        val vibrato: Float,
        val noise: Float,
        val bend: Float,
    )

    private fun v(
        start: Float,
        dur: Float,
        f0: Float,
        f1: Float,
        amp: Float,
        wave: Int,
        attack: Float = 0.004f,
        release: Float = 0.04f,
        vibrato: Float = 0f,
        noise: Float = 0f,
        bend: Float = 0f,
    ): Voice = Voice(start, dur, f0, f1, amp, wave, attack, release, vibrato, noise, bend)

    // -----------------------------------------------------------------------
    // Cue library
    // -----------------------------------------------------------------------

    private fun voicesFor(kind: String): List<Voice> {
        return when (kind) {
            "tick" -> listOf(
                v(0f, 0.030f, 1500f, 1100f, 0.35f, SINE, release = 0.025f),
                v(0f, 0.012f, 0f, 0f, 0.20f, NOISE, release = 0.010f),
            )
            "tap", "select" -> listOf(
                v(0f, 0.045f, 820f, 440f, 0.45f, TRIANGLE, release = 0.036f),
                v(0f, 0.018f, 0f, 0f, 0.28f, NOISE, release = 0.015f),
                v(0.010f, 0.070f, 220f, 180f, 0.22f, SINE, attack = 0.002f, release = 0.06f),
            )
            "flip" -> listOf(
                v(0f, 0.060f, 0f, 0f, 0.24f, NOISE, attack = 0.020f, release = 0.040f),
                v(0.050f, 0.040f, 640f, 380f, 0.30f, SINE, release = 0.032f),
            )
            "advance" -> listOf(
                // Projector claw: two metallic clicks over a soft low thunk.
                v(0.000f, 0.028f, 1700f, 900f, 0.38f, SQUARE, release = 0.022f),
                v(0.000f, 0.020f, 0f, 0f, 0.30f, NOISE, release = 0.016f),
                v(0.000f, 0.130f, 118f, 70f, 0.32f, SINE, attack = 0.002f, release = 0.10f),
                v(0.075f, 0.024f, 1400f, 760f, 0.26f, SQUARE, release = 0.020f),
                v(0.075f, 0.018f, 0f, 0f, 0.20f, NOISE, release = 0.014f),
            )
            "stamp", "greenlight" -> listOf(
                // Rubber stamp and paper slap.
                v(0f, 0.200f, 98f, 42f, 0.70f, SINE, attack = 0.002f, release = 0.16f, bend = 0.3f),
                v(0f, 0.040f, 0f, 0f, 0.34f, NOISE, release = 0.026f),
                v(0.065f, 0.055f, 0f, 0f, 0.22f, NOISE, attack = 0.006f, release = 0.040f),
                v(0.040f, 0.130f, 560f, 420f, 0.18f, TRIANGLE, release = 0.10f),
            )
            "coin", "cash" -> listOf(
                v(0.00f, 0.24f, 1568f, 1568f, 0.30f, BELL, attack = 0.002f, release = 0.21f),
                v(0.05f, 0.30f, 2093f, 2093f, 0.26f, BELL, attack = 0.002f, release = 0.26f),
                v(0.10f, 0.36f, 2637f, 2637f, 0.20f, BELL, attack = 0.002f, release = 0.30f),
                v(0.00f, 0.050f, 0f, 0f, 0.16f, NOISE, release = 0.036f),
            )
            "success", "hit", "award" -> listOf(
                v(0.00f, 0.16f, 523.25f, 523.25f, 0.34f, BELL, release = 0.13f),
                v(0.09f, 0.16f, 659.25f, 659.25f, 0.32f, BELL, release = 0.13f),
                v(0.18f, 0.16f, 783.99f, 783.99f, 0.32f, BELL, release = 0.13f),
                v(0.27f, 0.40f, 1046.50f, 1046.50f, 0.36f, BELL, release = 0.34f),
                v(0.27f, 0.40f, 523.25f, 523.25f, 0.16f, SINE, attack = 0.02f, release = 0.32f),
            )
            "release" -> listOf(
                // A whoosh into a bright major chord.
                v(0.00f, 0.120f, 0f, 0f, 0.20f, NOISE, attack = 0.10f, release = 0.03f),
                v(0.12f, 0.42f, 392.00f, 392.00f, 0.24f, BELL, release = 0.36f),
                v(0.12f, 0.42f, 493.88f, 493.88f, 0.20f, BELL, release = 0.36f),
                v(0.12f, 0.42f, 587.33f, 587.33f, 0.20f, BELL, release = 0.36f),
                v(0.16f, 0.36f, 146.83f, 130.81f, 0.28f, TRIANGLE, attack = 0.01f, release = 0.28f),
            )
            "error", "flop", "refused" -> listOf(
                v(0.00f, 0.13f, 196f, 150f, 0.38f, SAW, attack = 0.004f, release = 0.05f),
                v(0.15f, 0.17f, 174f, 120f, 0.34f, SAW, attack = 0.004f, release = 0.08f),
                v(0.00f, 0.05f, 0f, 0f, 0.14f, NOISE, release = 0.035f),
            )
            "crisis", "warning" -> listOf(
                v(0.00f, 0.22f, 220f, 196f, 0.40f, SQUARE, attack = 0.008f, release = 0.08f, vibrato = 5f),
                v(0.00f, 0.22f, 110f, 98f, 0.30f, TRIANGLE, attack = 0.01f, release = 0.08f),
                v(0.26f, 0.26f, 233f, 185f, 0.36f, SQUARE, attack = 0.008f, release = 0.10f, vibrato = 5f),
                v(0.26f, 0.26f, 116f, 92f, 0.28f, TRIANGLE, attack = 0.01f, release = 0.10f),
                v(0.00f, 0.05f, 0f, 0f, 0.12f, NOISE, release = 0.04f),
            )
            "award" -> listOf(
                v(0.00f, 0.20f, 392.00f, 392.00f, 0.28f, BELL, release = 0.16f),
                v(0.13f, 0.20f, 523.25f, 523.25f, 0.28f, BELL, release = 0.16f),
                v(0.26f, 0.20f, 659.25f, 659.25f, 0.30f, BELL, release = 0.16f),
                v(0.39f, 0.44f, 783.99f, 783.99f, 0.36f, BELL, release = 0.38f),
                v(0.39f, 0.44f, 392.00f, 392.00f, 0.16f, SINE, attack = 0.03f, release = 0.36f),
                v(0.00f, 0.08f, 0f, 0f, 0.10f, NOISE, attack = 0.04f, release = 0.03f),
            )
            "deal" -> listOf(
                v(0.00f, 0.18f, 293.66f, 293.66f, 0.28f, BELL, release = 0.14f),
                v(0.10f, 0.24f, 440.00f, 440.00f, 0.30f, BELL, release = 0.20f),
                v(0.20f, 0.32f, 587.33f, 587.33f, 0.30f, BELL, release = 0.28f),
            )
            "open" -> listOf(
                v(0.00f, 0.10f, 392.00f, 523.25f, 0.26f, TRIANGLE, release = 0.08f),
                v(0.09f, 0.26f, 783.99f, 783.99f, 0.22f, BELL, release = 0.22f),
                v(0.00f, 0.04f, 0f, 0f, 0.12f, NOISE, release = 0.03f),
            )
            "back" -> listOf(
                v(0.00f, 0.07f, 440f, 330f, 0.24f, SINE, release = 0.055f),
                v(0.045f, 0.06f, 330f, 262f, 0.18f, SINE, release = 0.05f),
            )
            "lever" -> listOf(
                v(0.00f, 0.030f, 1200f, 700f, 0.32f, SQUARE, release = 0.022f),
                v(0.05f, 0.050f, 720f, 980f, 0.26f, TRIANGLE, release = 0.040f),
                v(0.05f, 0.09f, 196f, 240f, 0.22f, SINE, attack = 0.004f, release = 0.07f),
            )
            "loan" -> listOf(
                v(0.00f, 0.22f, 130.81f, 130.81f, 0.34f, TRIANGLE, release = 0.18f),
                v(0.04f, 0.22f, 196.00f, 196.00f, 0.24f, TRIANGLE, release = 0.18f),
                v(0.00f, 0.06f, 0f, 0f, 0.14f, NOISE, release = 0.045f),
                v(0.12f, 0.26f, 523.25f, 523.25f, 0.20f, BELL, release = 0.22f),
            )
            "ipo" -> listOf(
                v(0.00f, 0.16f, 392.00f, 392.00f, 0.26f, BELL, release = 0.13f),
                v(0.11f, 0.16f, 493.88f, 493.88f, 0.26f, BELL, release = 0.13f),
                v(0.22f, 0.16f, 587.33f, 587.33f, 0.28f, BELL, release = 0.13f),
                v(0.33f, 0.46f, 783.99f, 783.99f, 0.34f, BELL, release = 0.40f),
                v(0.33f, 0.46f, 392.00f, 392.00f, 0.16f, SINE, attack = 0.03f, release = 0.38f),
                v(0.00f, 0.35f, 261.63f, 261.63f, 0.16f, TRIANGLE, attack = 0.08f, release = 0.20f),
                v(0.00f, 0.16f, 0f, 0f, 0.12f, NOISE, attack = 0.10f, release = 0.04f),
            )
            "festival" -> listOf(
                v(0.00f, 0.20f, 440.00f, 440.00f, 0.24f, BELL, release = 0.16f),
                v(0.10f, 0.20f, 554.37f, 554.37f, 0.24f, BELL, release = 0.16f),
                v(0.20f, 0.20f, 659.25f, 659.25f, 0.26f, BELL, release = 0.16f),
                v(0.30f, 0.42f, 880.00f, 880.00f, 0.30f, BELL, release = 0.36f),
                v(0.30f, 0.42f, 440.00f, 440.00f, 0.14f, SINE, attack = 0.02f, release = 0.34f),
            )
            "sequel" -> listOf(
                v(0.00f, 0.20f, 220.00f, 220.00f, 0.34f, TRIANGLE, attack = 0.006f, release = 0.15f),
                v(0.00f, 0.20f, 329.63f, 329.63f, 0.24f, TRIANGLE, release = 0.15f),
                v(0.12f, 0.36f, 440.00f, 440.00f, 0.30f, BELL, release = 0.30f),
                v(0.16f, 0.36f, 659.25f, 659.25f, 0.22f, BELL, release = 0.30f),
                v(0.00f, 0.07f, 0f, 0f, 0.12f, NOISE, release = 0.05f),
            )
            "bankrupt" -> listOf(
                v(0.00f, 0.42f, 196.00f, 98.00f, 0.40f, SAW, attack = 0.006f, release = 0.14f),
                v(0.00f, 0.42f, 98.00f, 55.00f, 0.34f, TRIANGLE, attack = 0.008f, release = 0.18f),
                v(0.28f, 0.50f, 146.83f, 73.42f, 0.36f, SAW, attack = 0.008f, release = 0.22f),
                v(0.60f, 0.30f, 73.42f, 55.00f, 0.30f, SINE, attack = 0.02f, release = 0.24f),
                v(0.00f, 0.40f, 0f, 0f, 0.12f, NOISE, attack = 0.02f, release = 0.20f),
            )
            "start" -> listOf(
                v(0.00f, 0.08f, 0f, 0f, 0.22f, NOISE, attack = 0.04f, release = 0.035f),
                v(0.04f, 0.18f, 261.63f, 261.63f, 0.28f, BELL, release = 0.15f),
                v(0.14f, 0.18f, 392.00f, 392.00f, 0.28f, BELL, release = 0.15f),
                v(0.24f, 0.36f, 523.25f, 523.25f, 0.30f, BELL, release = 0.32f),
                v(0.24f, 0.36f, 261.63f, 261.63f, 0.14f, SINE, attack = 0.03f, release = 0.30f),
            )
            "weekend" -> listOf(
                v(0.00f, 0.18f, 220.00f, 220.00f, 0.26f, TRIANGLE, release = 0.14f),
                v(0.00f, 0.04f, 0f, 0f, 0.12f, NOISE, release = 0.03f),
                v(0.08f, 0.24f, 523.25f, 523.25f, 0.24f, BELL, release = 0.20f),
            )
            "rerelease" -> listOf(
                v(0.00f, 0.08f, 0f, 0f, 0.20f, NOISE, attack = 0.05f, release = 0.025f),
                v(0.05f, 0.24f, 329.63f, 329.63f, 0.26f, BELL, release = 0.20f),
                v(0.15f, 0.24f, 440.00f, 440.00f, 0.26f, BELL, release = 0.20f),
                v(0.25f, 0.36f, 659.25f, 659.25f, 0.28f, BELL, release = 0.32f),
            )
            "insight" -> listOf(
                v(0.00f, 0.05f, 880f, 1320f, 0.22f, SINE, release = 0.04f),
                v(0.06f, 0.06f, 1320f, 1760f, 0.20f, SINE, release = 0.05f),
                v(0.13f, 0.30f, 1760f, 1760f, 0.22f, BELL, release = 0.26f),
            )
            "refuse" -> listOf(
                v(0.00f, 0.07f, 233.08f, 196.00f, 0.30f, SQUARE, release = 0.05f),
                v(0.10f, 0.09f, 196.00f, 155.56f, 0.26f, SQUARE, release = 0.07f),
            )
            else -> listOf(
                v(0f, 0.045f, 700f, 400f, 0.40f, TRIANGLE, release = 0.036f),
                v(0f, 0.016f, 0f, 0f, 0.22f, NOISE, release = 0.012f),
            )
        }
    }

    // -----------------------------------------------------------------------
    // Rendering
    // -----------------------------------------------------------------------

    private fun render(kind: String): ShortArray {
        val voices = voicesFor(kind)
        var seconds = 0.06f
        for (voice in voices) {
            seconds = maxOf(seconds, voice.start + voice.dur + 0.03f)
        }
        val frames = min((seconds * RATE).toInt(), (MAX_SECONDS * RATE).toInt()).coerceAtLeast(64)
        val mix = FloatArray(frames)
        var seed = (kind.hashCode().toLong() and 0x7fffffffL) + 17L
        for (voice in voices) {
            seed = mixVoice(mix, voice, seed)
        }
        // Gentle bus saturation, then a short click-free fade at the very end.
        val fadeFrames = min(frames / 6, (RATE * 0.008f).toInt()).coerceAtLeast(1)
        val out = ShortArray(frames)
        for (i in 0 until frames) {
            var sample = mix[i]
            sample = sample / (1f + abs(sample) * 0.55f)
            if (i >= frames - fadeFrames) {
                val f = (frames - i).toFloat() / fadeFrames.toFloat()
                sample *= f * f * (3f - 2f * f)
            }
            out[i] = (sample * 31000f).toInt().coerceIn(-32767, 32767).toShort()
        }
        return out
    }

    private fun mixVoice(mix: FloatArray, voice: Voice, seedIn: Long): Long {
        val start = (voice.start * RATE).toInt().coerceAtLeast(0)
        val count = (voice.dur * RATE).toInt().coerceAtLeast(8)
        val end = min(start + count, mix.size)
        if (start >= mix.size) return seedIn
        var phase = 0f
        var noiseState = seedIn xor (start.toLong() * 2654435761L) xor voice.wave.toLong()
        val dur = voice.dur.coerceAtLeast(0.001f)
        for (i in 0 until (end - start)) {
            val t = i.toFloat() / RATE.toFloat()
            val u = i.toFloat() / count.toFloat()
            // Frequency glide plus optional vibrato.
            var freq = voice.f0 + (voice.f1 - voice.f0) * (1f - (1f - u) * (1f - u))
            if (voice.bend != 0f) {
                freq *= 1f + voice.bend * (1f - u) * (1f - u)
            }
            if (voice.vibrato > 0f && freq > 0f) {
                freq *= 1f + 0.035f * sin(TAU * voice.vibrato * t).toFloat()
            }
            phase += freq / RATE.toFloat()
            if (phase >= 1f) phase -= phase.toInt().toFloat()
            if (phase < 0f) phase += 1f

            var s = 0f
            when (voice.wave) {
                SINE -> s = sin(TAU * phase).toFloat()
                TRIANGLE -> s = 1f - 4f * abs(phase - 0.5f)
                SQUARE -> {
                    s = if (phase < 0.5f) 1f else -1f
                    // Soften the square so it reads as a clack, not a buzz.
                    s = s * 0.72f + sin(TAU * phase).toFloat() * 0.28f
                }
                SAW -> s = (phase * 2f - 1f) * 0.8f
                BELL -> {
                    s = sin(TAU * phase).toFloat()
                    s += 0.42f * sin(TAU * 2f * phase).toFloat()
                    s += 0.22f * sin(TAU * 3.01f * phase).toFloat()
                    s += 0.10f * sin(TAU * 4.03f * phase).toFloat()
                    s *= 0.58f
                }
                NOISE -> {
                    noiseState = noiseState xor (noiseState shl 13)
                    noiseState = noiseState xor (noiseState ushr 7)
                    noiseState = noiseState xor (noiseState shl 17)
                    val r = ((noiseState and 0xffffL).toFloat() / 32767.5f) - 1f
                    s = r
                }
                else -> s = sin(TAU * phase).toFloat()
            }

            if (voice.noise > 0f) {
                noiseState = noiseState xor (noiseState shl 13)
                noiseState = noiseState xor (noiseState ushr 7)
                noiseState = noiseState xor (noiseState shl 17)
                val r = ((noiseState and 0xffffL).toFloat() / 32767.5f) - 1f
                s = s * (1f - voice.noise) + r * voice.noise
            }

            val attack = if (voice.attack > 0f) smoothStep(min(1f, t / voice.attack)) else 1f
            val remaining = dur - t
            val release = if (voice.release > 0f) smoothStep(min(1f, remaining / voice.release).coerceAtLeast(0f)) else 1f
            // Bells and plucks decay continuously even inside the release window.
            val decay = if (voice.wave == BELL) {
                0.35f + 0.65f * (0.5f + 0.5f * sin(PI * (0.5f - u * 0.5f))).toFloat().pow(1f)
            } else 1f
            mix[start + i] += s * voice.amp * attack * release * decay
        }
        return noiseState
    }

    private fun smoothStep(x: Float): Float {
        val c = x.coerceIn(0f, 1f)
        return c * c * (3f - 2f * c)
    }
}
