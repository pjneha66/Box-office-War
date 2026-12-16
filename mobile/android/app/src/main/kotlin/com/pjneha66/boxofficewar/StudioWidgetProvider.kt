package com.pjneha66.boxofficewar

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Home-screen studio card.
 *
 * Dart pushes a small snapshot over the method channel after every save.
 * The provider stores it in private SharedPreferences and paints each widget
 * instance. Tapping the card opens the app; the refresh glyph re-reads the
 * snapshot without launching the activity (useful right after a week ticks
 * while the app is backgrounded by the launcher).
 */
class StudioWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) {
            push(context, appWidgetManager, id)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_REFRESH) {
            refreshAll(context)
            return
        }
        super.onReceive(context, intent)
    }

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        refreshAll(context)
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        // Keep the snapshot: re-adding the widget restores the latest studio.
    }

    companion object {
        const val ACTION_REFRESH = "com.pjneha66.boxofficewar.WIDGET_REFRESH"
        private const val PREFS = "bow_widget"
        private const val KEY_STUDIO = "studio"
        private const val KEY_WEEK = "weekLabel"
        private const val KEY_CASH = "cashLabel"
        private const val KEY_REP = "rep"
        private const val KEY_RUNNING = "running"
        private const val KEY_NEXT = "next"
        private const val KEY_SAVED_AT = "savedAt"
        private const val KEY_HAS_DATA = "hasData"

        /** Called from MainActivity when Dart sends `updateWidget`. */
        fun update(context: Context, payload: Any?) {
            val map = payload as? Map<*, *> ?: return
            val prefs = prefs(context)
            val editor = prefs.edit()
            editor.putBoolean(KEY_HAS_DATA, true)
            editor.putString(KEY_STUDIO, map["studio"]?.toString() ?: "My Studio")
            editor.putString(KEY_WEEK, map["weekLabel"]?.toString() ?: weekFallback(map["week"]))
            editor.putString(KEY_CASH, map["cashLabel"]?.toString() ?: "$0.0M")
            editor.putString(KEY_REP, (map["rep"] ?: 0).toString())
            editor.putString(KEY_RUNNING, (map["running"] ?: 0).toString())
            editor.putString(KEY_NEXT, map["next"]?.toString() ?: "Open a new picture")
            editor.putLong(KEY_SAVED_AT, System.currentTimeMillis())
            editor.apply()
            refreshAll(context)
        }

        /** True when at least one widget is placed on a launcher. */
        fun isRegistered(context: Context): Boolean {
            return try {
                val manager = AppWidgetManager.getInstance(context)
                val ids = manager.getAppWidgetIds(ComponentName(context, StudioWidgetProvider::class.java))
                ids != null && ids.isNotEmpty()
            } catch (_: Exception) {
                false
            }
        }

        fun refreshAll(context: Context) {
            try {
                val manager = AppWidgetManager.getInstance(context)
                val ids = manager.getAppWidgetIds(ComponentName(context, StudioWidgetProvider::class.java))
                for (id in ids) {
                    push(context, manager, id)
                }
            } catch (_: Exception) {
                // Launcher may be unavailable (direct boot, work profile).
            }
        }

        private fun push(context: Context, manager: AppWidgetManager, widgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.studio_widget)
            val prefs = prefs(context)
            val hasData = prefs.getBoolean(KEY_HAS_DATA, false)
            val studio = prefs.getString(KEY_STUDIO, "") ?: ""

            if (hasData && studio.isNotBlank()) {
                views.setTextViewText(R.id.widget_stamp, firstLetter(studio))
                views.setTextViewText(R.id.widget_studio, studio)
                views.setTextViewText(R.id.widget_week, (prefs.getString(KEY_WEEK, "Year 1 · Week 1") ?: "Year 1 · Week 1").uppercase(Locale.US))
                views.setTextViewText(R.id.widget_cash, prefs.getString(KEY_CASH, "$0.0M"))
                views.setTextViewText(R.id.widget_rep, prefs.getString(KEY_REP, "0"))
                views.setTextViewText(R.id.widget_running, prefs.getString(KEY_RUNNING, "0"))
                views.setTextViewText(R.id.widget_next, "NEXT UP · ${prefs.getString(KEY_NEXT, "Open a new picture")}")
                views.setTextViewText(R.id.widget_saved, savedLabel(prefs.getLong(KEY_SAVED_AT, 0L)))
            } else {
                views.setTextViewText(R.id.widget_stamp, "B")
                views.setTextViewText(R.id.widget_studio, "Box Office War")
                views.setTextViewText(R.id.widget_week, "NO STUDIO YET")
                views.setTextViewText(R.id.widget_cash, "—")
                views.setTextViewText(R.id.widget_rep, "—")
                views.setTextViewText(R.id.widget_running, "—")
                views.setTextViewText(R.id.widget_next, "TAP TO OPEN YOUR FIRST STUDIO")
                views.setTextViewText(R.id.widget_saved, "NATIVE EDITION")
            }

            views.setOnClickPendingIntent(R.id.widget_root, openIntent(context, 100))
            views.setOnClickPendingIntent(R.id.widget_open, openIntent(context, 101))
            views.setOnClickPendingIntent(R.id.widget_refresh, refreshIntent(context, 102))
            manager.updateAppWidget(widgetId, views)
        }

        private fun prefs(context: Context): SharedPreferences {
            return context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        }

        private fun openIntent(context: Context, requestCode: Int): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                action = Intent.ACTION_MAIN
                addCategory(Intent.CATEGORY_LAUNCHER)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            return PendingIntent.getActivity(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        private fun refreshIntent(context: Context, requestCode: Int): PendingIntent {
            val intent = Intent(context, StudioWidgetProvider::class.java).apply {
                action = ACTION_REFRESH
                setPackage(context.packageName)
            }
            return PendingIntent.getBroadcast(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        private fun firstLetter(name: String): String {
            val trimmed = name.trim()
            return if (trimmed.isEmpty()) "B" else trimmed.substring(0, 1).uppercase(Locale.US)
        }

        private fun weekFallback(week: Any?): String {
            val w = (week as? Number)?.toInt() ?: 1
            return "Year 1 · Week $w"
        }

        private fun savedLabel(millis: Long): String {
            if (millis <= 0L) return "NATIVE EDITION"
            return try {
                val fmt = SimpleDateFormat("HH:mm", Locale.US)
                "SAVED ${fmt.format(Date(millis))}"
            } catch (_: Exception) {
                "SAVED"
            }
        }
    }
}
