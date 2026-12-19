package com.pjneha66.boxofficewar

import android.content.Context
import java.io.File
import java.security.MessageDigest
import java.util.Locale

/**
 * Native save vault.
 *
 * Dart owns the save format; this object owns the safety net. Every save Dart
 * writes is mirrored into `saves/backup/` together with a SHA-256 sidecar.
 * If the live autosave is ever truncated or corrupted (a kill mid-write, a
 * full disk, a bad manual edit), the Dart controller asks for `restoreSave`
 * and the verified copy is put back atomically.
 *
 * Nothing here touches the network: the vault lives in the app's private
 * files directory and is removed when the user uninstalls the game.
 */
object NativeVault {
    private const val MAX_BYTES = 8 * 1024 * 1024
    private const val MIN_BYTES = 12
    private val SAFE_NAME = Regex("^[A-Za-z0-9][A-Za-z0-9_.-]{0,63}$")
    private fun savesDir(context: Context): File {
        val dir = File(context.applicationContext.filesDir, "saves")
        if (!dir.exists()) dir.mkdirs()
        return dir
    }

    private fun backupDir(context: Context): File {
        val dir = File(savesDir(context), "backup")
        if (!dir.exists()) dir.mkdirs()
        return dir
    }

    private fun safeName(name: String): Boolean {
        if (!SAFE_NAME.matches(name)) return false
        if (name.contains("..")) return false
        return name.endsWith(".json")
    }

    /**
     * Mirror one live save into the vault. Returns true only when the copy was
     * written and its checksum sidecar matches the bytes that were stored.
     */
    fun backup(context: Context, name: String): Boolean {
        return try {
            if (!safeName(name)) return false
            val src = File(savesDir(context), name)
            if (!src.exists() || !src.isFile) return false
            val length = src.length()
            if (length < MIN_BYTES || length > MAX_BYTES) return false
            val bytes = src.readBytes()
            if (!looksLikeSave(bytes)) return false
            val dir = backupDir(context)
            val dest = File(dir, name)
            val sidecar = File(dir, "$name.sha256")
            if (!writeAtomic(dest, bytes)) return false
            val digest = sha256(bytes)
            val sideText = digest.toByteArray(Charsets.UTF_8)
            if (!writeAtomic(sidecar, sideText)) return false
            val check = File(dir, name).readBytes()
            checksum(check) == digest
        } catch (_: Exception) {
            false
        }
    }

    /**
     * Restore the backup copy over the live save. The copy must match its
     * checksum sidecar; a missing sidecar is rejected so a half-written backup
     * can never overwrite a good file.
     */
    fun restore(context: Context, name: String): Boolean {
        return try {
            if (!safeName(name)) return false
            val dir = backupDir(context)
            val backup = File(dir, name)
            val sidecar = File(dir, "$name.sha256")
            if (!backup.exists() || !backup.isFile || !sidecar.exists() || !sidecar.isFile) return false
            val length = backup.length()
            if (length < MIN_BYTES || length > MAX_BYTES) return false
            val bytes = backup.readBytes()
            if (!looksLikeSave(bytes)) return false
            val expected = sidecar.readText(Charsets.UTF_8).trim().lowercase(Locale.US)
            if (expected.length != 64) return false
            if (checksum(bytes) != expected) return false
            writeAtomic(File(savesDir(context), name), bytes)
        } catch (_: Exception) {
            false
        }
    }

    /** True when the live file exists and matches its mirrored checksum. */
    fun verify(context: Context, name: String): Boolean {
        return try {
            if (!safeName(name)) return false
            val live = File(savesDir(context), name)
            val sidecar = File(backupDir(context), "$name.sha256")
            if (!live.exists() || !sidecar.exists()) return false
            val expected = sidecar.readText(Charsets.UTF_8).trim().lowercase(Locale.US)
            checksum(live.readBytes()) == expected
        } catch (_: Exception) {
            false
        }
    }

    /**
     * Summary for the Settings device card and for the widget refresh tile:
     * how many live saves and verified backups exist, how many bytes they use,
     * and whether any live file failed its checksum.
     */
    fun health(context: Context): Map<String, Any> {
        val out = HashMap<String, Any>()
        var saves = 0
        var backups = 0
        var corrupt = 0
        var liveBytes = 0L
        var backupBytes = 0L
        val names = ArrayList<String>()
        try {
            val liveDir = savesDir(context)
            val files = liveDir.listFiles { file ->
                file.isFile && file.name.endsWith(".json") && !file.name.startsWith("backup_")
            } ?: emptyArray()
            for (file in files) {
                saves++
                liveBytes += file.length()
                names.add(file.name)
                val ok = file.length() >= MIN_BYTES && looksLikeSave(file.readBytes())
                if (!ok) corrupt++
                else if (!verify(context, file.name)) corrupt++
            }
            val vault = backupDir(context)
            val mirrorFiles = vault.listFiles { file -> file.isFile && file.name.endsWith(".json") } ?: emptyArray()
            for (file in mirrorFiles) {
                backups++
                backupBytes += file.length()
                val sidecar = File(vault, "${file.name}.sha256")
                if (!sidecar.exists() || checksum(file.readBytes()) != sidecar.readText(Charsets.UTF_8).trim().lowercase(Locale.US)) {
                    corrupt++
                }
            }
        } catch (_: Exception) {
            out["error"] = "scan failed"
        }
        out["saves"] = saves
        out["backups"] = backups
        out["corrupt"] = corrupt
        out["liveBytes"] = liveBytes
        out["backupBytes"] = backupBytes
        out["slots"] = names.sorted().joinToString(",")
        return out
    }

    // -----------------------------------------------------------------------
    // Internals
    // -----------------------------------------------------------------------

    private fun looksLikeSave(bytes: ByteArray): Boolean {
        if (bytes.size < MIN_BYTES) return false
        var first = 0
        while (first < bytes.size && isSpace(bytes[first])) first++
        var last = bytes.size - 1
        while (last > first && isSpace(bytes[last])) last--
        if (bytes[first] != '{'.code.toByte() || bytes[last] != '}'.code.toByte()) return false
        // The save envelope always starts with a version key.
        val head = String(bytes, 0, minOf(bytes.size, 24), Charsets.UTF_8)
        return head.contains("\"v\"")
    }

    private fun isSpace(b: Byte): Boolean {
        return b == 0x20.toByte() || b == 0x0A.toByte() || b == 0x0D.toByte() || b == 0x09.toByte()
    }

    private fun writeAtomic(dest: File, bytes: ByteArray): Boolean {
        return try {
            val parent = dest.parentFile ?: return false
            if (!parent.exists()) parent.mkdirs()
            val tmp = File(parent, "${dest.name}.tmp")
            tmp.writeBytes(bytes)
            if (dest.exists()) dest.delete()
            if (tmp.renameTo(dest)) return dest.exists() && dest.length() == bytes.size.toLong()
            // Some file systems refuse rename over an open file; fall back to a direct copy.
            dest.writeBytes(bytes)
            tmp.delete()
            dest.exists() && dest.length() == bytes.size.toLong()
        } catch (_: Exception) {
            false
        }
    }

    private fun checksum(bytes: ByteArray): String = sha256(bytes)

    private fun sha256(bytes: ByteArray): String {
        return try {
            val md = MessageDigest.getInstance("SHA-256")
            val hash = md.digest(bytes)
            val sb = StringBuilder(hash.size * 2)
            for (b in hash) {
                sb.append(String.format(Locale.US, "%02x", b.toInt() and 0xFF))
            }
            sb.toString()
        } catch (_: Exception) {
            ""
        }
    }
}
