package com.pjneha66.boxofficewar

import android.app.PendingIntent
import android.content.Intent
import android.graphics.drawable.Icon
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

/**
 * Quick Settings tile for the studio.
 *
 * One pull of the notification shade and one tap opens the game on the
 * current studio card. The tile subtitle follows the latest snapshot pushed
 * by Dart, so the player can see the week before launching the app.
 */
class StudioTileService : TileService() {
    override fun onStartListening() {
        super.onStartListening()
        refreshTile()
    }
    override fun onClick() {
        super.onClick()
        refreshTile()
        val launch = Intent(this, MainActivity::class.java).apply {
            action = Intent.ACTION_MAIN
            addCategory(Intent.CATEGORY_LAUNCHER)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val pending = PendingIntent.getActivity(
                this,
                701,
                launch,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            startActivityAndCollapse(pending)
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(launch)
        }
    }
    private fun refreshTile() {
        val tile: Tile = qsTile ?: return
        val prefs = getSharedPreferences("bow_widget", MODE_PRIVATE)
        val hasData = prefs.getBoolean("hasData", false)
        val studio = prefs.getString("studio", "") ?: ""
        val week = prefs.getString("weekLabel", "") ?: ""
        val cash = prefs.getString("cashLabel", "") ?: ""
        val next = prefs.getString("next", "") ?: ""

        tile.label = "Box Office War"
        tile.state = if (hasData && studio.isNotBlank()) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.subtitle = when {
                !hasData || studio.isBlank() -> "Open a new studio"
                week.isNotBlank() && cash.isNotBlank() -> "$week · $cash"
                next.isNotBlank() -> next
                else -> studio
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                tile.icon = Icon.createWithResource(this, R.mipmap.ic_launcher)
            } catch (_: Exception) {
                // Keep the launcher icon assigned by the system.
            }
        }
        tile.updateTile()
    }
}
