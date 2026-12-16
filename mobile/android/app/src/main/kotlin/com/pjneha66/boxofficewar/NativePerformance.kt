package com.pjneha66.boxofficewar

import android.app.ActivityManager
import android.content.Context
import android.hardware.display.DisplayManager
import android.os.Build
import android.view.Display

/**
 * Lightweight device tier for the animated GLSL backdrops.
 *
 * The shaders are written to run on mid-range phones; this helper gives the
 * UI honest numbers (cores, RAM, display refresh rate, density) and a simple
 * tier label so future quality switches can scale particle work without
 * guessing from the model name.
 */
object NativePerformance {
    fun detect(context: Context): Map<String, Any> {
        val out = HashMap<String, Any>()
        val cores = Runtime.getRuntime().availableProcessors()
        var totalMb = 0L
        var availMb = 0L
        var lowRam = false
        try {
            val manager = context.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
            if (manager != null) {
                val info = ActivityManager.MemoryInfo()
                manager.getMemoryInfo(info)
                totalMb = info.totalMem / (1024L * 1024L)
                availMb = info.availMem / (1024L * 1024L)
                lowRam = manager.isLowRamDevice
            }
        } catch (_: Exception) {
        }
        val metrics = context.resources.displayMetrics
        val refresh = refreshRate(context)
        val tier = when {
            lowRam || (totalMb in 1..2999L) -> "lite"
            cores >= 8 && totalMb >= 6000L -> "ultra"
            cores >= 6 || totalMb >= 4000L -> "high"
            else -> "mid"
        }
        val shaderScale = when (tier) {
            "lite" -> 0.65f
            "mid" -> 0.85f
            "high" -> 1.0f
            else -> 1.15f
        }
        out["tier"] = tier
        out["cores"] = cores
        out["totalRamMb"] = totalMb
        out["availRamMb"] = availMb
        out["lowRam"] = lowRam
        out["refreshHz"] = refresh
        out["densityDpi"] = metrics.densityDpi
        out["widthDp"] = (metrics.widthPixels / metrics.density).toInt()
        out["heightDp"] = (metrics.heightPixels / metrics.density).toInt()
        out["shaderScale"] = shaderScale
        out["sdk"] = Build.VERSION.SDK_INT
        return out
    }
    private fun refreshRate(context: Context): Float {
        return try {
            val manager = context.getSystemService(Context.DISPLAY_SERVICE) as? DisplayManager
            val display: Display? = manager?.getDisplay(Display.DEFAULT_DISPLAY)
            if (display != null && display.refreshRate > 1f) display.refreshRate else 60f
        } catch (_: Exception) {
            60f
        }
    }
}