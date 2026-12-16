package com.pjneha66.boxofficewar

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

/**
 * Small haptic vocabulary for the studio sim.
 *
 * Every cue is short enough to feel like a physical control rather than a
 * notification. Kinds map to the same names Dart sends over the channel:
 *
 *   tick, tap, select  — light touch on pills and list rows
 *   advance            — stamping the Next Week ticket
 *   stamp              — heavy greenlight / release confirmation
 *   success            — a hit, a win, a signed deal
 *   error              — refused action or a flop
 *   crisis             — urgent double pulse
 *   coin               — money received
 *
 * Amplitudes are only used on devices that support amplitude control
 * (Android 8+). Older devices get a plain timed pattern.
 */
object NativeHaptics {

    private const val DEFAULT_AMPLITUDE = 128

    fun hasVibrator(context: Context): Boolean {
        val vibrator = systemVibrator(context) ?: return false
        return try {
            vibrator.hasVibrator()
        } catch (_: Exception) {
            false
        }
    }

    fun play(context: Context, kind: String): Boolean {
        val vibrator = systemVibrator(context) ?: return false
        val cue: Cue = when (kind.lowercase()) {
            "tick" -> oneShot(6L, 40)
            "tap", "select" -> oneShot(10L, 72)
            "advance", "flip" -> wave(longArrayOf(0L, 12L, 34L, 16L), intArrayOf(0, 68, 0, 52))
            "stamp", "greenlight" -> wave(longArrayOf(0L, 22L, 42L, 30L), intArrayOf(0, 150, 0, 110))
            "coin", "cash" -> wave(longArrayOf(0L, 9L, 28L, 9L, 40L, 14L), intArrayOf(0, 58, 0, 76, 0, 96))
            "success", "hit", "award" -> wave(
                longArrayOf(0L, 14L, 34L, 18L, 34L, 26L),
                intArrayOf(0, 64, 0, 92, 0, 140),
            )
            "error", "flop", "refused" -> wave(longArrayOf(0L, 28L, 48L, 46L), intArrayOf(0, 120, 0, 150))
            "crisis", "warning" -> wave(
                longArrayOf(0L, 34L, 60L, 34L, 60L, 56L),
                intArrayOf(0, 170, 0, 170, 0, 190),
            )
            "heavy" -> oneShot(30L, 180)
            else -> oneShot(10L, 70)
        }
        return emit(vibrator, cue)
    }

    private data class Cue(val timings: LongArray, val amplitudes: IntArray)

    private fun oneShot(ms: Long, amp: Int): Cue = Cue(longArrayOf(0L, ms), intArrayOf(0, amp))

    private fun wave(t: LongArray, a: IntArray): Cue = Cue(t, a)

    private fun emit(vibrator: Vibrator, cue: Cue): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect: VibrationEffect = if (cue.amplitudes.size <= 2) {
                    val amp = cue.amplitudes.lastOrNull()?.coerceIn(1, 255) ?: DEFAULT_AMPLITUDE
                    val ms = cue.timings.lastOrNull()?.coerceAtLeast(1L) ?: 10L
                    if (vibrator.hasAmplitudeControl()) {
                        VibrationEffect.createOneShot(ms, amp)
                    } else {
                        VibrationEffect.createOneShot(ms, VibrationEffect.DEFAULT_AMPLITUDE)
                    }
                } else {
                    if (vibrator.hasAmplitudeControl()) {
                        VibrationEffect.createWaveform(cue.timings, cue.amplitudes, -1)
                    } else {
                        VibrationEffect.createWaveform(cue.timings, -1)
                    }
                }
                vibrator.vibrate(effect)
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(cue.timings, -1)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun systemVibrator(context: Context): Vibrator? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val manager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                manager?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
        } catch (_: Exception) {
            null
        }
    }
}
