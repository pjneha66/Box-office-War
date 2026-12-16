package com.pjneha66.boxofficewar

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Refreshes every studio card after a reboot, an app update or a locale
 * change. Widget providers do not always receive APPWIDGET_UPDATE after the
 * launcher restarts, so the stored snapshot is re-applied explicitly.
 */
class BootReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            action == Intent.ACTION_LOCALE_CHANGED ||
            action == ACTION_REFRESH_WIDGETS
        ) {
            StudioWidgetProvider.refreshAll(context.applicationContext)
        }
    }

    companion object {
        const val ACTION_REFRESH_WIDGETS = "com.pjneha66.boxofficewar.REFRESH_WIDGETS"
    }
}
