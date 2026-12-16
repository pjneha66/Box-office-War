package com.pjneha66.boxofficewar

import android.content.Context
import android.content.Intent
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.drawable.Icon
import android.os.Build

/**
 * Long-press launcher shortcuts for the studio desks.
 *
 * Registered dynamically on first launch (API 25+). Each shortcut opens the
 * app with a small desk code; MainActivity hands it to Dart through
 * `takeShortcut`, and the shell jumps to the right tab or specialty desk.
 */
object StudioShortcuts {

    const val EXTRA_SHORTCUT = "bow_shortcut"
    const val HOME = "home"
    const val STUDIO = "studio"
    const val CREATE = "create"
    const val MARKET = "market"
    const val TREASURY = "treasury"
    const val SETTINGS = "settings"

    fun sync(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N_MR1) return
        try {
            val manager = context.getSystemService(ShortcutManager::class.java) ?: return
            val max = manager.maxShortcutCountPerActivity
            if (max <= 0) return
            val wanted = buildList(context)
            if (wanted.isEmpty()) return
            val list = ArrayList<ShortcutInfo>()
            val limit = minOf(max, wanted.size)
            for (i in 0 until limit) {
                list.add(wanted[i])
            }
            try {
                manager.setDynamicShortcuts(list)
            } catch (_: Exception) {
                // Some launchers cap shortcuts lower than the published limit.
                manager.removeAllDynamicShortcuts()
                manager.setDynamicShortcuts(list.subList(0, maxOf(1, list.size / 2)))
            }
        } catch (_: Exception) {
            // Shortcuts are an optional convenience.
        }
    }

    fun available(context: Context): Int {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N_MR1) return 0
        return try {
            context.getSystemService(ShortcutManager::class.java)?.dynamicShortcuts?.size ?: 0
        } catch (_: Exception) {
            0
        }
    }

    private fun buildList(context: Context): List<ShortcutInfo> {
        val out = ArrayList<ShortcutInfo>()
        out.add(make(context, "home", "Open studio", "Open Box Office War", R.mipmap.ic_launcher, HOME, 101))
        out.add(make(context, "create", "New picture", "Create: scripts and productions", android.R.drawable.ic_menu_add, CREATE, 102))
        out.add(make(context, "market", "Weekend chart", "Market: chart, collection and rivals", android.R.drawable.ic_menu_sort_by_size, MARKET, 103))
        out.add(make(context, "studio", "The lot", "Studio: talent and assets", android.R.drawable.ic_menu_agenda, STUDIO, 104))
        out.add(make(context, "treasury", "Treasury", "Treasury: cash flow and financing", android.R.drawable.ic_menu_save, TREASURY, 105))
        out.add(make(context, "settings", "Settings", "Settings, saves and field guide", android.R.drawable.ic_menu_preferences, SETTINGS, 106))
        return out
    }

    private fun make(
        context: Context,
        id: String,
        shortLabel: String,
        longLabel: String,
        iconRes: Int,
        code: String,
        rank: Int,
    ): ShortcutInfo {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = Intent.ACTION_MAIN
            addCategory(Intent.CATEGORY_LAUNCHER)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(EXTRA_SHORTCUT, code)
        }
        val icon = Icon.createWithResource(context, iconRes)
        return ShortcutInfo.Builder(context, id)
            .setShortLabel(shortLabel)
            .setLongLabel(longLabel)
            .setIcon(icon)
            .setRank(rank)
            .setIntent(intent)
            .build()
    }
}
