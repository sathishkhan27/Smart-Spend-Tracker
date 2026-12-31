package com.smartspend.smart_spend_tracker

import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

// The SMS bridge is the local `smart_spend_sms` plugin (packages/smart_spend_sms),
// registered automatically in this engine and in background-sync engines.
// FragmentActivity is required by local_auth (fingerprint / screen-lock prompt).
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Development builds: make sure `flutter run` can always start the
        // app (it launches MainActivity by name), even if an earlier build
        // turned that entry off for a festival icon.
        AppIcon.keepMainEntryInDebug(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "smart_spend/app_icon").setMethodCallHandler { call, result ->
            when (call.method) {
                "set" -> result.success(AppIcon.set(applicationContext, call.argument<String>("icon")))
                else -> result.notImplemented()
            }
        }
        // Report downloads: save into the public Downloads folder, open a saved file.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "smart_spend/files").setMethodCallHandler { call, result ->
            when (call.method) {
                "saveToDownloads" -> {
                    val path = call.argument<String>("path")
                    val name = call.argument<String>("name")
                    val mime = call.argument<String>("mime")
                    if (path == null || name == null || mime == null) {
                        result.success(null)
                    } else {
                        // File copy off the main thread; answer back on it.
                        Thread {
                            val uri = try {
                                ReportFiles.saveToDownloads(applicationContext, path, name, mime)
                            } catch (e: Exception) {
                                null
                            }
                            Handler(Looper.getMainLooper()).post { result.success(uri) }
                        }.start()
                    }
                }
                "open" -> result.success(ReportFiles.open(this, call.argument<String>("uri"), call.argument<String>("mime")))
                else -> result.notImplemented()
            }
        }
    }
}

/** Saving exported reports where the user can find them, and opening them. */
object ReportFiles {
    /**
     * Copies the file at [path] to Downloads/SmartSpend as [name] and returns
     * its content:// address. Android 10+ only (no storage permission needed
     * there); returns null on older versions, where the app shares instead.
     */
    fun saveToDownloads(context: Context, path: String, name: String, mime: String): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
        val resolver = context.contentResolver
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, name)
            put(MediaStore.Downloads.MIME_TYPE, mime)
            put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/SmartSpend")
            put(MediaStore.Downloads.IS_PENDING, 1)
        }
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values) ?: return null
        try {
            resolver.openOutputStream(uri)?.use { out -> File(path).inputStream().use { it.copyTo(out) } }
                ?: throw IllegalStateException("no output stream")
            values.clear()
            values.put(MediaStore.Downloads.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
            return uri.toString()
        } catch (e: Exception) {
            resolver.delete(uri, null, null)
            throw e
        }
    }

    /** Opens a saved file in an app that can show it. False if there is none. */
    fun open(context: Context, uri: String?, mime: String?): Boolean {
        if (uri == null) return false
        return try {
            val view = Intent(Intent.ACTION_VIEW)
                .setDataAndType(Uri.parse(uri), mime ?: "*/*")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(view)
            true
        } catch (e: ActivityNotFoundException) {
            false
        } catch (e: Exception) {
            false
        }
    }
}

/**
 * Home-screen icon switching for festivals.
 *
 * The usual icon is MainActivity's own launcher entry. Each festival icon is
 * an <activity-alias> in the manifest, off by default. Showing a festival
 * icon = that alias on + MainActivity's launcher entry off; going back =
 * everything returned to its manifest default.
 */
object AppIcon {
    private val aliases = mapOf(
        "pongal" to "IconPongal",
        "tamil_new_year" to "IconTamilNewYear",
        "deepavali" to "IconDeepavali",
        "eid" to "IconEid",
        "christmas" to "IconChristmas",
        "new_year" to "IconNewYear",
    )

    private fun component(context: Context, simpleName: String) =
        ComponentName(context.packageName, "${MainActivity::class.java.`package`!!.name}.$simpleName")

    private fun setState(context: Context, simpleName: String, state: Int) =
        context.packageManager.setComponentEnabledSetting(component(context, simpleName), state, PackageManager.DONT_KILL_APP)

    private fun isDebugBuild(context: Context) =
        (context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0

    /** In a development build, turns MainActivity's own entry back on. */
    fun keepMainEntryInDebug(context: Context) {
        if (!isDebugBuild(context)) return
        runCatching { setState(context, "MainActivity", PackageManager.COMPONENT_ENABLED_STATE_DEFAULT) }
    }

    /** Restores the manifest defaults: the usual icon only. */
    private fun reset(context: Context) {
        setState(context, "MainActivity", PackageManager.COMPONENT_ENABLED_STATE_DEFAULT)
        aliases.values.forEach { setState(context, it, PackageManager.COMPONENT_ENABLED_STATE_DEFAULT) }
    }

    /**
     * Shows [icon] (null / unknown = the usual icon). Returns true when the
     * requested icon is in place. If anything goes wrong, or the app would
     * be left without a launcher entry, the usual icon is restored.
     */
    fun set(context: Context, icon: String?): Boolean {
        val alias = aliases[icon]
        return try {
            if (alias == null) {
                reset(context)
                icon == null
            } else {
                // Turn the new icon on before turning the others off, so the
                // app always has a launcher entry.
                setState(context, alias, PackageManager.COMPONENT_ENABLED_STATE_ENABLED)
                aliases.values.filter { it != alias }.forEach { setState(context, it, PackageManager.COMPONENT_ENABLED_STATE_DEFAULT) }
                // Release builds show only the festival icon. Development
                // builds keep the usual entry too (so two icons show), because
                // `flutter run` starts the app through MainActivity.
                if (!isDebugBuild(context)) setState(context, "MainActivity", PackageManager.COMPONENT_ENABLED_STATE_DISABLED)
                if (context.packageManager.getLaunchIntentForPackage(context.packageName) == null) {
                    reset(context)
                    false
                } else {
                    true
                }
            }
        } catch (e: Exception) {
            runCatching { reset(context) }
            false
        }
    }
}
