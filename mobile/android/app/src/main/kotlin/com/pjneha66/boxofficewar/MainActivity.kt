package com.pjneha66.boxofficewar

import android.content.Context
import android.os.Build
import android.os.Bundle
import android.view.View
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * The single Flutter activity for Box Office War.
 *
 * All game economy, rules and UI live in Dart. This activity owns the native
 * edge: the method channel used by GameIO, haptics, the small synthesized
 * sound kit, sharing, immersive mode and the home-screen widget bridge.
 */
class MainActivity : FlutterActivity() {

    private var channel: MethodChannel? = null
    private var immersive: Boolean = false
    private var pendingShortcut: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        pendingShortcut = intent?.getStringExtra(StudioShortcuts.EXTRA_SHORTCUT)
        super.onCreate(savedInstanceState)
        StudioShortcuts.sync(applicationContext)
        // Keep the studio masthead readable over any wallpaper-style launch.
        window.addFlags(WindowManager.LayoutParams.FLAG_DRAWS_SYSTEM_BAR_BACKGROUNDS)
        window.statusBarColor = 0x00000000
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        channel = methodChannel
        methodChannel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "getFilesDir" -> result.success(applicationContext.filesDir.absolutePath)
                    "haptic" -> result.success(NativeHaptics.play(applicationContext, call.arguments as? String ?: "tap"))
                    "tone" -> {
                        NativeTones.play(applicationContext, call.arguments as? String ?: "tap")
                        result.success(null)
                    }
                    "ambient" -> {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any?>()
                        val on = args["on"] as? Boolean ?: false
                        if (on) {
                            NativeAmbient.start(applicationContext, args["mood"] as? String ?: "frontpage")
                        } else {
                            NativeAmbient.stop()
                        }
                        result.success(NativeAmbient.isPlaying())
                    }
                    "backupSave" -> result.success(NativeVault.backup(applicationContext, call.arguments as? String ?: ""))
                    "restoreSave" -> result.success(NativeVault.restore(applicationContext, call.arguments as? String ?: ""))
                    "vaultHealth" -> result.success(NativeVault.health(applicationContext))
                    "refreshWidget" -> {
                        StudioWidgetProvider.refreshAll(applicationContext)
                        result.success(true)
                    }
                    "takeShortcut" -> {
                        val code = pendingShortcut
                        pendingShortcut = null
                        result.success(code)
                    }
                    "remainingShortcuts" -> result.success(StudioShortcuts.available(applicationContext))
                    "performance" -> result.success(NativePerformance.detect(applicationContext))
                    "updateWidget" -> {
                        StudioWidgetProvider.update(applicationContext, call.arguments)
                        result.success(null)
                    }
                    "deviceInfo" -> result.success(deviceInfo())
                    "immersive" -> {
                        applyImmersiveSetting(call.arguments as? Boolean ?: false)
                        result.success(null)
                    }
                    "shareText" -> {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any?>()
                        val text = args["text"] as? String ?: ""
                        val subject = args["subject"] as? String ?: "Box Office War"
                        NativeActions.shareText(this, subject, text)
                        result.success(null)
                    }
                    "rateApp" -> {
                        NativeActions.openStoreListing(this)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Exception) {
                result.error("NATIVE_ERROR", error.message ?: "Native call failed", null)
            }
        }
    }

    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val code = intent.getStringExtra(StudioShortcuts.EXTRA_SHORTCUT)
        if (code != null) pendingShortcut = code
    }

    override fun onStart() {
        super.onStart()
        NativeAmbient.resumeFromBackground(applicationContext)
        StudioShortcuts.sync(applicationContext)
    }

    override fun onResume() {
        super.onResume()
        applyImmersive()
        // The widget can be stale after the user closed or resumed the app.
        StudioWidgetProvider.refreshAll(applicationContext)
    }

    override fun onStop() {
        NativeAmbient.pauseForBackground()
        super.onStop()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus && immersive) applyImmersive()
    }

    override fun onDestroy() {
        channel?.setMethodCallHandler(null)
        channel = null
        NativeTones.stop()
        NativeAmbient.stop()
        super.onDestroy()
    }

    private fun applyImmersiveSetting(on: Boolean) {
        immersive = on
        applyImmersive()
    }

    @Suppress("DEPRECATION")
    private fun applyImmersive() {
        if (!immersive) {
            window.decorView.systemUiVisibility = View.SYSTEM_UI_FLAG_VISIBLE
            return
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.JELLY_BEAN) {
            View.SYSTEM_UI_FLAG_LAYOUT_STABLE or
                View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION or
                View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or
                View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or
                View.SYSTEM_UI_FLAG_FULLSCREEN or
                View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
        } else {
            View.SYSTEM_UI_FLAG_LOW_PROFILE
        }
        window.decorView.systemUiVisibility = flags
    }

    private fun deviceInfo(): Map<String, Any?> {
        val info = HashMap<String, Any?>()
        info["platform"] = "android"
        info["native"] = true
        info["nativeVersion"] = NATIVE_VERSION
        info["sdk"] = Build.VERSION.SDK_INT
        info["release"] = Build.VERSION.RELEASE ?: ""
        info["model"] = Build.MODEL ?: ""
        info["manufacturer"] = Build.MANUFACTURER ?: ""
        info["device"] = Build.DEVICE ?: ""
        info["filesDir"] = applicationContext.filesDir.absolutePath
        info["haptics"] = NativeHaptics.hasVibrator(applicationContext)
        info["tones"] = NativeTones.isAvailable(applicationContext)
        info["widget"] = StudioWidgetProvider.isRegistered(applicationContext)
        info["ambient"] = NativeAmbient.isPlaying()
        val vault = NativeVault.health(applicationContext)
        info["backups"] = vault["backups"] ?: 0
        info["corrupt"] = vault["corrupt"] ?: 0
        info["package"] = applicationContext.packageName
        info["shortcuts"] = StudioShortcuts.available(applicationContext)
        val perf = NativePerformance.detect(applicationContext)
        info["tier"] = perf["tier"] ?: "mid"
        info["cores"] = perf["cores"] ?: 0
        info["refreshHz"] = perf["refreshHz"] ?: 60f
        return info
    }

    companion object {
        const val CHANNEL = "com.pjneha66.boxofficewar/native"
        const val NATIVE_VERSION = "1.0.0"
    }
}
